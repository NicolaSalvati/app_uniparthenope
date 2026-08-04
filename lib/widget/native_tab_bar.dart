import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'redesign/liquid_glass_nav_bar.dart';

/// Blu della modalita' scura (#5C97C2): e' l'accento della tab bar su
/// entrambi i temi, cosi' icone ed etichette restano chiare e uguali
/// ovunque.
const Color kNavBarBlue = Color(0xFF5C97C2);

/// Una singola voce di tab. `iconName` e' un simbolo SF (usato dalla tab bar
/// nativa su iOS); `icon` e' la controparte Material (usata dalla barra
/// Flutter su Android e ovunque fuori da iOS).
class NavTabSpec {
  final String iconName;
  final IconData icon;
  final String label;

  const NavTabSpec({
    required this.iconName,
    required this.icon,
    required this.label,
  });
}

/// La tab bar dell'app, scelta per piattaforma:
///
/// - **iOS**: `UiKitView` con una UITabBar nativa — il vero Liquid Glass di
///   sistema (vetro, minimizzazione allo scroll, comportamenti dell'SDK),
///   identica a quella di Musica/Mappe su iOS 26.
/// - **altre piattaforme**: la `LiquidGlassNavBar` Flutter, la replica
///   fedele dello stesso aspetto.
///
/// L'interfaccia pubblica e' la stessa dei vecchi wrapper: `items`,
/// `currentIndex`, `onTap`, `tint`.
class NativeTabBar extends StatefulWidget {
  final List<NavTabSpec> items;

  /// Voce accesa, oppure null su una schermata che non e' una tab.
  final int? currentIndex;
  final ValueChanged<int> onTap;

  /// Colore dell'accento: [kNavBarBlue] se non specificato.
  final Color? tint;

  const NativeTabBar({
    super.key,
    required this.items,
    required this.onTap,
    this.currentIndex,
    this.tint,
  });

  @override
  State<NativeTabBar> createState() => _NativeTabBarState();
}

class _NativeTabBarState extends State<NativeTabBar> {
  static const _channel = MethodChannel('uniparthenope/native_tab_bar');

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Il canale nativo e' condiviso (stesso nome) da OGNI istanza di questo
    // widget nell'app: se una schermata non ancora migrata alla StudentShell
    // monta una propria tab bar sopra quella della shell, il suo handler
    // sovrascrive quello della shell — e quando quella schermata si chiude
    // nessuno lo ripristina, lasciando i tap della shell "morti" (bug
    // segnalato: la barra si blocca / apre la schermata sbagliata). Ogni
    // volta che questa istanza torna a far parte dell'albero attivo (prima
    // build dopo essere ricomparsa da sotto una schermata chiusa), si
    // riprende il possesso dell'handler: e' un'assegnazione innocua anche
    // quando lo possiede gia'.
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  @override
  void didUpdateWidget(covariant NativeTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // La tab bar nativa riceve solo la configurazione che cambia a runtime:
    // i titoli (cambio lingua) e l'accento. La selezione resta sul nativo.
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        (!listEquals(oldWidget.items, widget.items) ||
            oldWidget.tint != widget.tint ||
            oldWidget.currentIndex != widget.currentIndex)) {
      _pushItemsToNative();
    }
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method != 'onTap') return null;
    final index = (call.arguments as Map?)?['index'] as int?;
    if (index == null) return null;
    widget.onTap(index);
    return null;
  }

  void _pushItemsToNative() {
    _channel.invokeMethod<void>('setItems', _payloadNativo());
  }

  /// Configurazione mandata al lato nativo. Include SEMPRE la voce accesa:
  /// e' l'unico modo perche' la tab bar iOS resti coerente con la pagina in
  /// cui ci si trova, anche quando viene ricreata cambiando schermata.
  Map<String, dynamic> _payloadNativo() => {
        'tint': widget.tint == null
            ? null
            : '#${widget.tint!.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
        'selectedIndex': widget.currentIndex,
        'items': [
          for (final item in widget.items)
            {'title': item.label, 'icon': item.iconName},
        ],
      };

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return SizedBox(
        height: 49 + MediaQuery.paddingOf(context).bottom,
        child: UiKitView(
          viewType: 'uniparthenope/native_tab_bar',
          creationParams: _payloadNativo(),
          creationParamsCodec: const StandardMessageCodec(),
        ),
      );
    }
    return LiquidGlassNavBar(
      items: [
        for (final item in widget.items)
          LiquidGlassNavItem(icon: item.icon, label: item.label),
      ],
      currentIndex: widget.currentIndex,
      onTap: widget.onTap,
      tint: widget.tint ?? kNavBarBlue,
    );
  }
}
