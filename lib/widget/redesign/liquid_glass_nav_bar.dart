import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';

import 'package:appuniparthenope/provider/settings_provider.dart';

/// Barra di navigazione in **Liquid Glass**, resa iOS 26, identica su iOS e
/// Android.
///
/// ## Il codice SwiftUI di partenza, tradotto
///
/// ```swift
/// TabView(selection: $selectedTab) {
///   Tab("Search", systemImage: "magnifyingglass", value: .search) { SearchView() }
///   Tab("Trains", systemImage: "tram.fill", value: .trains) { TrainsView() }
/// }
/// .tint(Color(red: 178/255, green: 0/255, blue: 40/255))
/// .tabBarMinimizeBehavior(.onScrollDown)
/// ```
///
/// | SwiftUI (iOS 26) | qui |
/// |---|---|
/// | `TabView` + `value:` | [currentIndex] / [onTap] |
/// | `Tab(_:systemImage:)` | [LiquidGlassNavItem] |
/// | `.tint(…)` | [tint] |
/// | vetro di sistema | `shaders/liquid_glass.frag` |
/// | `.tabBarMinimizeBehavior(.onScrollDown)` | [controller] + [LiquidGlassScrollMinimizer] |
/// | `Tab(role: .search)` | [LiquidGlassNavItem.detached] |
///
/// ## Cosa cambia rispetto a `.ultraThinMaterial`
///
/// `.ultraThinMaterial` e' un materiale del 2021: sfocatura piu' velo. Il
/// **Liquid Glass** ha spessore, quindi ai bordi *piega* cio' che sta
/// dietro (rifrazione), lo scompone appena nei colori (dispersione) e
/// riflette una luce speculare sul filo; e la selezione non salta, si
/// sposta come una goccia che si allunga e si ricompone.
///
/// Piegare lo sfondo vuol dire spostare pixel, cosa che nessuna
/// combinazione di `BackdropFilter` e gradienti puo' fare: serve uno
/// shader. Ed e' anche la ragione per cui il risultato e' identico sulle
/// due piattaforme, `shaders/liquid_glass.frag` viene compilato da
/// Impeller allo stesso modo su iOS e Android, mentre `.ultraThinMaterial`
/// su Android non esiste affatto.
///
/// ## I cinque tratti della barra iOS 26
///
/// 1. **Capsula flottante staccata** dai bordi: raggio uguale a meta'
///    altezza, mai un rettangolo stondato.
/// 2. **Rifrazione + dispersione** sul filo (shader).
/// 3. **Lente elastica**: la bolla di vetro segue la voce attiva, si
///    allunga nella direzione del moto e si ricompone. E' la parte
///    "liquid".
/// 4. **Minimizzazione allo scroll**: scorrendo verso il basso la barra si
///    ritira in una pillola con la sola voce attiva; risalendo torna
///    intera.
/// 5. **Voce staccata** (ruolo ricerca): una capsula separata a destra,
///    con vetro proprio, come `Tab(role: .search)`.
///
/// Se lo shader non e' disponibile (SDK piu' vecchio, asset non registrato
/// in `pubspec.yaml`, backend Skia) la barra ripiega su sfocatura +
/// saturazione: l'app non si rompe, perde solo la rifrazione.
///
/// Richiede Flutter 3.29 o successivo per `ImageFilter.shader`.
class LiquidGlassNavBar extends StatefulWidget {
  const LiquidGlassNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.tint,
    // Barra staccata dal bordo: 12px di lato e 12px sotto, come la tab bar
    // flottante di iOS 26. Il minimo sotto e' dettato dall'indicatore home
    // dell'iPhone, che il sistema disegna sopra ogni cosa.
    this.margin = const EdgeInsets.fromLTRB(12, 0, 12, 12),
    this.floating = true,
    this.controller,
    this.haptics = true,
  }) : assert(items.length >= 2 && items.length <= 5);

  final List<LiquidGlassNavItem> items;

  /// Voce attiva, o `null` quando la schermata non corrisponde a nessuna
  /// voce: la barra resta usabile senza evidenziare il posto sbagliato.
  final int? currentIndex;

  final ValueChanged<int> onTap;

  /// Equivalente di `.tint(…)` di SwiftUI. Per il rosso dell'esempio Apple:
  /// `tint: const Color(0xFFB20028)`.
  final Color? tint;

  final EdgeInsets margin;

  /// `true`: capsula flottante, come la tab bar di iOS 26.
  /// `false`: barra a tutta larghezza appoggiata al bordo.
  final bool floating;

  /// Comanda la minimizzazione. Va passato anche a
  /// [LiquidGlassScrollMinimizer] per ottenere `.tabBarMinimizeBehavior`.
  final LiquidGlassNavBarController? controller;

  /// Ritorno aptico alla selezione, come il tab switch di iOS.
  final bool haptics;

  @override
  State<LiquidGlassNavBar> createState() => _LiquidGlassNavBarState();
}

/// Stato condiviso della barra: oggi solo "minimizzata o no".
///
/// Serve perche' chi decide la minimizzazione e' la lista che scorre, che
/// nell'albero e' sorella della barra, non sua antenata: le notifiche di
/// scroll non la raggiungerebbero mai da sole.
class LiquidGlassNavBarController extends ChangeNotifier {
  bool _minimized = false;

  bool get minimized => _minimized;

  set minimized(bool value) {
    if (_minimized == value) return;
    _minimized = value;
    notifyListeners();
  }

  void expand() => minimized = false;

  void collapse() => minimized = true;
}

/// Avvolge il contenuto scorrevole e minimizza la barra scorrendo verso il
/// basso, come `.tabBarMinimizeBehavior(.onScrollDown)`.
///
/// ```dart
/// Scaffold(
///   extendBody: true,
///   body: LiquidGlassScrollMinimizer(controller: ctrl, child: lista),
///   bottomNavigationBar: LiquidGlassNavBar(controller: ctrl, …),
/// )
/// ```
class LiquidGlassScrollMinimizer extends StatelessWidget {
  const LiquidGlassScrollMinimizer({
    super.key,
    required this.controller,
    required this.child,
  });

  final LiquidGlassNavBarController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<UserScrollNotification>(
      onNotification: (n) {
        // Solo l'asse verticale e solo la lista in primo piano: una barra
        // orizzontale dentro la pagina non deve far sparire la navigazione.
        if (n.metrics.axis != Axis.vertical) return false;
        if (n.depth != 0) return false;
        // Confronti espliciti invece di uno switch: lo switch su un enum di
        // Flutter obbliga a coprire tutti i casi presenti nella versione
        // dell'SDK in uso, e basta che una release ne aggiunga uno perche'
        // il progetto smetta di compilare.
        final direzione = n.direction;
        if (direzione == ScrollDirection.reverse) {
          controller.collapse();
        } else if (direzione == ScrollDirection.forward) {
          controller.expand();
        }
        // ScrollDirection.idle: nessun cambio di stato.
        return false;
      },
      child: child,
    );
  }
}

/// Lo shader si compila una volta per tutta l'app, non a ogni barra.
class _ShaderCache {
  static ui.FragmentProgram? _program;
  static bool _tentato = false;
  static Future<void>? _inCorso;

  static ui.FragmentProgram? get program => _program;

  static Future<void> carica() {
    if (_tentato) return Future<void>.value();
    return _inCorso ??= _caricaOra();
  }

  static Future<void> _caricaOra() async {
    try {
      _program =
          await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag');
    } catch (_) {
      // Nessun rilancio: senza shader la barra usa il ripiego.
      _program = null;
    } finally {
      _tentato = true;
    }
  }
}

class _LiquidGlassNavBarState extends State<LiquidGlassNavBar>
    with TickerProviderStateMixin {
  late final AnimationController _controller;

  /// Da 0 (barra intera) a 1 (pillola minimizzata).
  late final AnimationController _minimize;

  /// Posizione della lente in "indici": non e' un intero, durante il moto
  /// vale anche 1.37. E' questo che rende il movimento continuo.
  double _partenza = 0;
  double _arrivo = 0;

  /// Molla della lente. Apple usa uno smorzamento appena sotto il critico:
  /// la lente arriva veloce, sfiora l'oltrepasso e si assesta senza
  /// rimbalzare in modo vistoso. `ratio: 0.82` e' quel punto: sopra 1 il
  /// moto diventa piatto, sotto 0.6 sembra gelatina.
  static final SpringDescription _molla = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 190,
    ratio: 0.82,
  );

  /// Altezza del contenuto a barra intera e da minimizzata.
  static const double _hEstesa = 58;
  static const double _hMinima = 44;

  @override
  void initState() {
    super.initState();
    _partenza = _arrivo = (widget.currentIndex ?? 0).toDouble();
    _controller = AnimationController.unbounded(vsync: this, value: 1);
    _minimize = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      reverseDuration: const Duration(milliseconds: 280),
    );
    widget.controller?.addListener(_onMinimizeChanged);
    _ShaderCache.carica().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _onMinimizeChanged() {
    final c = widget.controller;
    if (c == null) return;
    if (c.minimized) {
      _minimize.forward();
    } else {
      _minimize.reverse();
    }
  }

  @override
  void didUpdateWidget(LiquidGlassNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onMinimizeChanged);
      widget.controller?.addListener(_onMinimizeChanged);
      _onMinimizeChanged();
    }
    final nuovo = widget.currentIndex;
    if (nuovo == null || nuovo == oldWidget.currentIndex) return;
    // Si parte dalla posizione ATTUALE, non da quella teorica: cambiando
    // voce a meta' corsa la lente non torna indietro a scatti.
    _partenza = _posizioneLente;
    _arrivo = nuovo.toDouble();
    _controller
      ..stop()
      ..value = 0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    _controller.animateWith(SpringSimulation(_molla, 0, 1, 0));
  }

  double get _posizioneLente =>
      _partenza + (_arrivo - _partenza) * _controller.value.clamp(0.0, 1.4);

  /// Quanto la lente e' "in volo", da 0 a 1: serve alla deformazione, una
  /// goccia si allunga mentre viaggia e torna tonda quando si ferma.
  double get _moto {
    if (!_controller.isAnimating) return 0;
    return math.sin(_controller.value.clamp(0.0, 1.0) * math.pi);
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onMinimizeChanged);
    _controller.dispose();
    _minimize.dispose();
    super.dispose();
  }

  void _handleTap(int index) {
    // Da minimizzata il primo tocco riapre la barra, non cambia pagina:
    // e' il comportamento di iOS 26, altrimenti si naviga per sbaglio
    // toccando una pillola larga un dito.
    if (_minimize.value > 0.5) {
      widget.controller?.expand();
      return;
    }
    // Oltre al flag del widget conta anche l'interruttore "feedback aptico"
    // delle impostazioni: se l'utente lo spegne, la barra non vibra piu'.
    if (widget.haptics &&
        SettingsProvider.hapticsEnabled &&
        index != widget.currentIndex) {
      HapticFeedback.selectionClick();
    }
    widget.onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scuro = theme.brightness == Brightness.dark;
    final glass = LiquidGlassTokens.of(theme.brightness);
    final accent = widget.tint ??
        (scuro ? const Color(0xFF5C97C2) : const Color(0xFF1B4D72));
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    // Le voci si dividono in due gruppi: quelle della barra e le eventuali
    // voci staccate (ruolo ricerca), che iOS 26 mette in una capsula a se'.
    final principali = <int>[];
    final staccate = <int>[];
    for (var i = 0; i < widget.items.length; i++) {
      (widget.items[i].detached ? staccate : principali).add(i);
    }

    final barra = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_controller, _minimize]),
      builder: (context, _) {
        // Curva della minimizzazione: uscita rapida, rientro morbido. E' la
        // stessa asimmetria della barra di sistema.
        final t = Curves.easeOutCubic.transform(_minimize.value);
        final altezza = ui.lerpDouble(_hEstesa, _hMinima, t)!;
        final radius =
            BorderRadius.circular(widget.floating ? altezza / 2 : 0);

        // Indice della lente all'interno del solo gruppo principale.
        final indiceLente = widget.currentIndex == null
            ? null
            : principali.indexOf(widget.currentIndex!);
        final posizioneLente = (indiceLente == null || indiceLente < 0)
            ? null
            : _posizioneLente -
                (widget.currentIndex! - indiceLente).toDouble();

        final lastra = _GlassPlate(
          glass: glass,
          radius: radius,
          lensPosition: posizioneLente,
          lensCount: principali.length,
          moto: _moto,
          dark: scuro,
          accent: accent,
          // Minimizzando la lente si smaterializza: resta solo l'icona.
          lensBlend: 1 - t,
          child: SizedBox(
            height: altezza + (widget.floating ? 0 : safeBottom),
            child: Padding(
              padding: EdgeInsets.only(
                bottom: widget.floating ? 0 : safeBottom,
              ),
              child: _ItemsRow(
                items: widget.items,
                indici: principali,
                currentIndex: widget.currentIndex,
                onTap: _handleTap,
                accent: accent,
                glass: glass,
                minimize: t,
              ),
            ),
          ),
        );

        // Minimizzata la capsula si stringe attorno alla voce attiva e si
        // allinea a sinistra, lasciando il resto della riga allo sfondo.
        final larghezza = ui.lerpDouble(1.0, 0.46, t)!;
        final corpo = Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: larghezza,
            child: lastra,
          ),
        );

        if (staccate.isEmpty) return corpo;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: corpo),
            const SizedBox(width: 10),
            for (final i in staccate)
              _DetachedItem(
                item: widget.items[i],
                active: widget.currentIndex == i,
                accent: accent,
                glass: glass,
                dark: scuro,
                size: altezza,
                onTap: () => _handleTap(i),
              ),
          ],
        );
      },
    );

    if (!widget.floating) return barra;

    return Padding(
      padding: widget.margin
          .copyWith(bottom: widget.margin.bottom + safeBottom * 0.10),
      child: barra,
    );
  }
}

/// La lastra: rifrazione se lo shader c'e', sfocatura se manca.
class _GlassPlate extends StatelessWidget {
  const _GlassPlate({
    required this.glass,
    required this.radius,
    required this.lensPosition,
    required this.lensCount,
    required this.moto,
    required this.dark,
    required this.accent,
    required this.lensBlend,
    required this.child,
  });

  final LiquidGlassTokens glass;
  final BorderRadius radius;
  final double? lensPosition;
  final int lensCount;
  final double moto;
  final bool dark;
  final Color accent;
  final double lensBlend;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // L'ombra sta fuori dal ritaglio, altrimenti verrebbe tagliata. Due
      // ombre invece di una: iOS 26 ha un contatto stretto e scuro subito
      // sotto il vetro e una diffusione larga e tenue piu' in basso.
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: glass.shadow,
            blurRadius: 30,
            spreadRadius: -6,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: glass.contactShadow,
            blurRadius: 6,
            spreadRadius: -2,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: _Backdrop(
                glass: glass,
                radius: radius,
                lensPosition: lensPosition,
                lensCount: lensCount,
                moto: moto,
                dark: dark,
                lensBlend: lensBlend,
              ),
            ),
            // Velo neutro freddo, non bianco: da' corpo al vetro e tiene le
            // etichette sopra 4.5:1 anche quando dietro scorre una foto
            // chiara, senza sbiancare la scena. Sopra, la sottilissima
            // striscia chiara del filo superiore: e' il modo in cui iOS 26
            // dichiara lo spessore anche quando dietro non c'e' contrasto.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [glass.fillTop, glass.fill],
                    ),
                    border: Border.all(color: glass.border, width: 0.6),
                  ),
                ),
              ),
            ),
            // Alone del tint sotto la lente: e' il `.tint(…)` che filtra
            // attraverso il vetro, non un rettangolo colorato.
            if (lensPosition != null && lensBlend > 0.01)
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: lensBlend.clamp(0.0, 1.0),
                    child: _LensGlow(
                      position: lensPosition!,
                      count: lensCount,
                      moto: moto,
                      accent: accent,
                    ),
                  ),
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

/// Applica lo shader (o il ripiego) a cio' che sta dietro la barra.
///
/// Nota: perche' ci sia qualcosa da piegare, il contenuto deve passare
/// DIETRO la barra. Con `Scaffold` significa `extendBody: true`; nello slot
/// `bottomNavigationBar` senza quel flag il corpo viene ridimensionato
/// sopra la barra e il vetro sembra un pannello piatto.
class _Backdrop extends StatelessWidget {
  const _Backdrop({
    required this.glass,
    required this.radius,
    required this.lensPosition,
    required this.lensCount,
    required this.moto,
    required this.dark,
    required this.lensBlend,
  });

  final LiquidGlassTokens glass;
  final BorderRadius radius;
  final double? lensPosition;
  final int lensCount;
  final double moto;
  final bool dark;
  final double lensBlend;

  @override
  Widget build(BuildContext context) {
    final program = _ShaderCache.program;

    if (program == null) {
      // Ripiego: sfocatura + saturazione. La saturazione e' il passaggio
      // che di solito manca alle imitazioni del vetro Apple, ed e' quello
      // che evita l'aria ingrigita.
      return BackdropFilter(
        filter: ui.ImageFilter.compose(
          outer: ui.ImageFilter.blur(
            sigmaX: glass.blurSigma,
            sigmaY: glass.blurSigma,
            tileMode: TileMode.decal,
          ),
          inner: ui.ColorFilter.matrix(_matriceSaturazione(glass.saturation)),
        ),
        child: const SizedBox.expand(),
      );
    }

    return LayoutBuilder(
      builder: (context, vincoli) {
        final w = vincoli.maxWidth;
        final h = vincoli.maxHeight;
        final shader = program.fragmentShader();

        // Cella di una voce e centro della lente. Durante il moto la lente
        // si allunga nella direzione del viaggio e si assottiglia: e' la
        // deformazione della goccia.
        final cella = lensCount > 0 ? w / lensCount : w;
        final centro = lensPosition == null
            ? -1000.0 // fuori dalla lastra: nessuna lente disegnata
            : cella * (lensPosition! + 0.5);
        final lensW = math.min(cella * 0.86 * (1 + moto * 0.45), w);
        final lensH = h * (0.78 - moto * 0.10);

        // L'ordine dei setFloat segue l'ordine delle uniform nel .frag.
        shader
          ..setFloat(0, w)
          ..setFloat(1, h)
          ..setFloat(2, radius.topLeft.x)
          ..setFloat(3, centro)
          ..setFloat(4, lensW)
          ..setFloat(5, lensH)
          ..setFloat(6, glass.refraction)
          ..setFloat(7, glass.saturation)
          ..setFloat(8, dark ? 1.0 : 0.0)
          ..setFloat(9, glass.dispersion)
          ..setFloat(10, glass.highlight)
          ..setFloat(11, lensBlend.clamp(0.0, 1.0));

        return BackdropFilter(
          filter: ui.ImageFilter.compose(
            // Prima si sfoca, poi si piega: sfocare dopo la rifrazione
            // cancellerebbe la deviazione appena calcolata.
            outer: ui.ImageFilter.shader(shader),
            inner: ui.ImageFilter.blur(
              sigmaX: glass.blurSigma,
              sigmaY: glass.blurSigma,
              tileMode: TileMode.decal,
            ),
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }

  /// Matrice 4x5 che alza la saturazione conservando la luminanza.
  static List<double> _matriceSaturazione(double s) {
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;
    return <double>[
      lr + (1 - lr) * s, lg * (1 - s), lb * (1 - s), 0, 0, //
      lr * (1 - s), lg + (1 - lg) * s, lb * (1 - s), 0, 0, //
      lr * (1 - s), lg * (1 - s), lb + (1 - lb) * s, 0, 0, //
      0, 0, 0, 1, 0,
    ];
  }
}

/// Alone morbido del tint sotto la voce attiva. Si muove e si deforma con
/// la stessa molla della lente, cosi' luce e vetro restano solidali.
class _LensGlow extends StatelessWidget {
  const _LensGlow({
    required this.position,
    required this.count,
    required this.moto,
    required this.accent,
  });

  final double position;
  final int count;
  final double moto;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, vincoli) {
        final cella = count > 0 ? vincoli.maxWidth / count : vincoli.maxWidth;
        final larghezza = cella * 0.86 * (1 + moto * 0.45);
        final altezza = vincoli.maxHeight * (0.78 - moto * 0.10);
        final centro = cella * (position + 0.5);

        return Stack(
          children: [
            Positioned(
              left: centro - larghezza / 2,
              top: (vincoli.maxHeight - altezza) / 2,
              width: larghezza,
              height: altezza,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // Capsula piena, non rettangolo stondato: e' la forma
                  // dell'indicatore di iOS 26.
                  borderRadius: BorderRadius.circular(altezza / 2),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      accent.withValues(alpha: 0.20),
                      accent.withValues(alpha: 0.10),
                    ],
                  ),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.16),
                    width: 0.6,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ItemsRow extends StatelessWidget {
  const _ItemsRow({
    required this.items,
    required this.indici,
    required this.currentIndex,
    required this.onTap,
    required this.accent,
    required this.glass,
    required this.minimize,
  });

  final List<LiquidGlassNavItem> items;

  /// Indici (nella lista originale) delle sole voci disegnate qui dentro.
  final List<int> indici;
  final int? currentIndex;
  final ValueChanged<int> onTap;
  final Color accent;
  final LiquidGlassTokens glass;
  final double minimize;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final i in indici)
          Expanded(
            child: _Item(
              item: items[i],
              active: currentIndex == i,
              accent: accent,
              glass: glass,
              minimize: minimize,
              onTap: () => onTap(i),
            ),
          ),
      ],
    );
  }
}

class _Item extends StatefulWidget {
  const _Item({
    required this.item,
    required this.active,
    required this.accent,
    required this.glass,
    required this.minimize,
    required this.onTap,
  });

  final LiquidGlassNavItem item;
  final bool active;
  final Color accent;
  final LiquidGlassTokens glass;
  final double minimize;
  final VoidCallback onTap;

  @override
  State<_Item> createState() => _ItemState();
}

class _ItemState extends State<_Item> {
  bool _premuto = false;

  @override
  Widget build(BuildContext context) {
    // Il colore non e' l'unico segnale di stato: cambiano anche il peso del
    // testo e, se fornita, la variante piena dell'icona. Chi non distingue
    // bene i colori vede comunque quale voce e' attiva.
    final color = widget.active ? widget.accent : widget.glass.idle;
    final t = widget.minimize;

    // Minimizzando resta la sola voce attiva: le altre svaniscono prima
    // che la capsula finisca di stringersi, cosi' non vengono schiacciate.
    final opacita =
        widget.active ? 1.0 : (1 - (t * 1.6)).clamp(0.0, 1.0).toDouble();
    final mostraEtichetta = t < 0.98;

    final contenuto = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.item.imageAsset != null)
          // Il logo si mostra com'e': ricolorarlo lo snaturerebbe.
          Image.asset(widget.item.imageAsset!, width: 24, height: 24)
        else
          Icon(
            widget.active
                ? (widget.item.activeIcon ?? widget.item.icon!)
                : widget.item.icon!,
            // 25px: la misura dei glifi SF nella tab bar di iOS 26.
            size: 25,
            color: color,
          ),
        // L'etichetta non viene tolta di colpo, si ritira: altezza e
        // opacita' scendono insieme mentre la barra si minimizza.
        ClipRect(
          child: Align(
            heightFactor: (1 - t).clamp(0.0, 1.0),
            child: Opacity(
              opacity: (1 - t * 1.4).clamp(0.0, 1.0),
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  widget.item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    // 11px e' il minimo leggibile per un'etichetta: sotto,
                    // si legge solo se si sa gia' cosa c'e' scritto.
                    fontSize: 11,
                    height: 1.1,
                    letterSpacing: -0.1,
                    fontWeight:
                        widget.active ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      selected: widget.active,
      label: widget.item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _premuto = true),
        onTapCancel: () => setState(() => _premuto = false),
        onTapUp: (_) => setState(() => _premuto = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          // La pressione affonda appena il glifo, come su iOS. Niente
          // splash di Material: qui il linguaggio e' quello Apple.
          scale: _premuto ? 0.90 : 1.0,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOut,
          child: Opacity(
            opacity: opacita,
            child: ConstrainedBox(
              // 48px: bersaglio minimo raccomandato per il dito.
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                child: mostraEtichetta
                    ? contenuto
                    : FittedBox(fit: BoxFit.scaleDown, child: contenuto),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Voce staccata: capsula tonda con vetro proprio, accanto alla barra.
/// E' l'equivalente di `Tab(role: .search)` di iOS 26, che il sistema tira
/// fuori dalla barra e mette in un bottone a se'.
class _DetachedItem extends StatelessWidget {
  const _DetachedItem({
    required this.item,
    required this.active,
    required this.accent,
    required this.glass,
    required this.dark,
    required this.size,
    required this.onTap,
  });

  final LiquidGlassNavItem item;
  final bool active;
  final Color accent;
  final LiquidGlassTokens glass;
  final bool dark;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size / 2);
    return SizedBox(
      width: size,
      height: size,
      child: Semantics(
        button: true,
        selected: active,
        label: item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: _GlassPlate(
            glass: glass,
            radius: radius,
            lensPosition: active ? 0 : null,
            lensCount: 1,
            moto: 0,
            dark: dark,
            accent: accent,
            lensBlend: active ? 1 : 0,
            child: Center(
              child: Icon(
                active ? (item.activeIcon ?? item.icon!) : item.icon!,
                size: 23,
                color: active ? accent : glass.idle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Una voce della barra, equivalente di `Tab(_:systemImage:value:)`.
@immutable
class LiquidGlassNavItem {
  const LiquidGlassNavItem({
    this.icon,
    this.label = '',
    this.activeIcon,
    this.imageAsset,
    this.detached = false,
  }) : assert(icon != null || imageAsset != null,
            'Serve almeno un simbolo o un logo da mostrare.');

  /// Simbolo di sistema. Alternativo a [imageAsset].
  final IconData? icon;

  /// Variante piena mostrata quando la voce e' attiva, come
  /// `tram` / `tram.fill` nei simboli Apple. Opzionale.
  final IconData? activeIcon;

  /// Logo dell'app da usare al posto del simbolo, es.
  /// `'assets/icon/menubarIcon.png'`.
  final String? imageAsset;

  final String label;

  /// `true` per la voce con ruolo ricerca: iOS 26 la stacca dalla barra e
  /// la mette in una capsula tonda accanto.
  final bool detached;
}

/// I valori del materiale, uno per tema.
///
/// Nessuno dei due usa bianco puro. In chiaro il velo e' un grigio freddo
/// appena azzurrato: lascia passare il colore sottostante invece di
/// sbiancarlo. In scuro il velo e' scuro e il filo bianco tenue, perche' su
/// fondo nero il bordo e' l'unica cosa che dichiara lo spessore.
@immutable
class LiquidGlassTokens {
  const LiquidGlassTokens({
    required this.fill,
    required this.fillTop,
    required this.border,
    required this.shadow,
    required this.contactShadow,
    required this.idle,
    required this.blurSigma,
    required this.saturation,
    required this.refraction,
    required this.dispersion,
    required this.highlight,
  });

  final Color fill;

  /// Velo del filo superiore: appena piu' chiaro del resto. E' la luce che
  /// entra dall'alto nello spessore del vetro.
  final Color fillTop;

  final Color border;
  final Color shadow;

  /// Ombra di contatto, stretta e appena sotto la capsula.
  final Color contactShadow;

  /// Colore di icone ed etichette non attive.
  final Color idle;

  final double blurSigma;

  /// Quanto il vetro ravviva i colori dello sfondo. Sotto 1 il vetro
  /// ingrigisce l'aria, ed e' l'errore piu' comune.
  final double saturation;

  /// Quanti pixel il bordo devia al massimo. Sopra ~14 il vetro sembra una
  /// lente da orologiaio.
  final double refraction;

  /// Scomposizione cromatica sul filo, in pixel. Oltre ~2 si vede la
  /// frangia colorata e sembra un difetto di stampa.
  final double dispersion;

  /// Moltiplicatore della luce speculare.
  final double highlight;

  static LiquidGlassTokens of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  static const light = LiquidGlassTokens(
    fill: Color(0x8FE7ECF2),
    fillTop: Color(0x66F7FAFD),
    border: Color(0x2116283D),
    shadow: Color(0x2B0F2438),
    contactShadow: Color(0x14000000),
    idle: Color(0xFF5A6A80),
    blurSigma: 18,
    saturation: 1.7,
    refraction: 9,
    dispersion: 1.1,
    highlight: 1.0,
  );

  static const dark = LiquidGlassTokens(
    fill: Color(0x991A2129),
    fillTop: Color(0x1FFFFFFF),
    border: Color(0x24FFFFFF),
    shadow: Color(0x66000000),
    contactShadow: Color(0x40000000),
    idle: Color(0xFF9FB0C4),
    // Al buio si sfoca e si satura un po' meno: una sfocatura larga
    // impasta le forme invece di suggerirle.
    blurSigma: 16,
    saturation: 1.35,
    refraction: 8,
    dispersion: 0.8,
    highlight: 0.9,
  );
}
