import 'package:flutter/material.dart';

/// Elementi grafici condivisi della barra di navigazione inferiore.
///
/// Design unico per iOS e Android: barra bianca flottante con bordo netto
/// e ombra leggera, icone vettoriali Material con etichetta sotto.
/// La voce attiva e' nel blu istituzionale #073A73 con icona piena.
///
/// La barra flotta sopra il contenuto della pagina (le schermate estendono
/// il corpo dietro di essa con extendBody), quindi dietro la pillola non
/// c'e' alcuno sfondo. Durante lo scorrimento la barra si restringe con
/// una transizione morbida (piu' bassa e meno larga) e torna alla
/// dimensione piena appena lo scorrimento termina o risale.
///
/// L'evidenziazione NON usa uno stato condiviso: ogni voce dichiara le
/// route che rappresenta e la barra deduce la voce attiva dalla route
/// della pagina visibile. In questo modo la selezione e' sempre coerente
/// con la schermata mostrata, anche tornando indietro o con piu' pagine
/// aperte nello stack di navigazione.

/// Blu istituzionale dell'ateneo (lo stesso di login e splash)
const Color coloreBluNavbar = Color(0xFF073A73);

/// Colore delle voci non selezionate: grigio-blu scuro, ben leggibile
const Color _coloreInattivo = Color(0xFF5D6B80);

/// Bordo netto della barra e delle righe del menu
const Color _coloreBordo = Color(0xFFE2E8F0);

/// Una voce della barra di navigazione
class NavbarVoce {
  final String etichetta;

  /// Icona in versione contorno, mostrata quando la voce non e' attiva
  final IconData iconaInattiva;

  /// Icona in versione piena, mostrata quando la voce e' attiva
  final IconData iconaAttiva;

  final VoidCallback onTap;

  /// Route che rendono attiva questa voce
  final List<String> rotte;

  /// Le voci di tipo "menu" aprono un pannello e non risultano mai attive
  final bool eMenu;

  const NavbarVoce({
    required this.etichetta,
    required this.iconaInattiva,
    required this.iconaAttiva,
    required this.onTap,
    this.rotte = const [],
    this.eMenu = false,
  });
}

/// Contenitore della barra: pillola bianca con bordi precisi,
/// uguale su tutte le schermate e per tutti i ruoli.
/// Osserva le notifiche di scorrimento della pagina tramite il
/// [ScrollNotificationObserver] fornito dallo Scaffold: mentre l'utente
/// scorre, la barra assume una forma compatta (piu' bassa e meno larga);
/// quando lo scorrimento finisce o risale torna alla dimensione piena.
class NavbarShell extends StatefulWidget {
  const NavbarShell({super.key, required this.voci});

  final List<NavbarVoce> voci;

  @override
  State<NavbarShell> createState() => _NavbarShellState();
}

class _NavbarShellState extends State<NavbarShell> {
  ScrollNotificationObserverState? _osservatoreScorrimento;
  bool _compatta = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final osservatore = ScrollNotificationObserver.maybeOf(context);
    if (!identical(osservatore, _osservatoreScorrimento)) {
      _osservatoreScorrimento?.removeListener(_gestisciScorrimento);
      _osservatoreScorrimento = osservatore;
      _osservatoreScorrimento?.addListener(_gestisciScorrimento);
    }
  }

  @override
  void dispose() {
    _osservatoreScorrimento?.removeListener(_gestisciScorrimento);
    _osservatoreScorrimento = null;
    super.dispose();
  }

  /// Rende la barra compatta durante lo scorrimento verso il basso e la
  /// riporta alla dimensione piena quando lo scorrimento termina o torna
  /// verso l'alto. Gli scorrimenti orizzontali (caroselli) sono ignorati.
  void _gestisciScorrimento(ScrollNotification notifica) {
    if (notifica.metrics.axis != Axis.vertical) return;
    if (notifica is ScrollUpdateNotification) {
      final delta = notifica.scrollDelta ?? 0.0;
      final puoScorrere = notifica.metrics.maxScrollExtent > 0;
      if (delta > 2 && puoScorrere && notifica.metrics.pixels > 16) {
        _impostaCompatta(true);
      } else if (delta < -2) {
        _impostaCompatta(false);
      }
    } else if (notifica is ScrollEndNotification) {
      _impostaCompatta(false);
    }
  }

  void _impostaCompatta(bool compatta) {
    if (_compatta == compatta || !mounted) return;
    setState(() => _compatta = compatta);
  }

  @override
  Widget build(BuildContext context) {
    // La voce attiva dipende solo dalla route della pagina corrente
    final rottaCorrente = ModalRoute.of(context)?.settings.name;

    // Barra volutamente bassa: recupera gran parte del margine di sistema,
    // restando appena sopra la linea del gesto home sugli iPhone
    final rientroSistema = MediaQuery.of(context).padding.bottom;
    final distanzaInferiore = rientroSistema > 0 ? rientroSistema - 14 : 2.0;

    // Forma compatta durante lo scorrimento: barra piu' bassa, margini
    // laterali piu' ampi e contenuto appena ridotto; a scorrimento
    // concluso la barra torna alla dimensione piena. La barra resta
    // sempre visibile e reattiva ai tocchi.
    final margineLaterale = _compatta ? 34.0 : 10.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOutCubic,
      margin: EdgeInsets.fromLTRB(
        margineLaterale,
        0,
        margineLaterale,
        distanzaInferiore,
      ),
      height: _compatta ? 60 : 74,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _coloreBordo),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14102A43),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: AnimatedScale(
        scale: _compatta ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOutCubic,
        child: Row(
          children: [
            for (final voce in widget.voci)
              Expanded(
                child: _VoceNavbar(
                  voce: voce,
                  attiva: !voce.eMenu &&
                      rottaCorrente != null &&
                      voce.rotte.contains(rottaCorrente),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Singola voce: icona sopra, etichetta sotto; blu quando attiva.
/// Alla pressione la voce si comprime leggermente con una molla discreta;
/// il cambio tra icona piena e contorno avviene con una dissolvenza breve.
class _VoceNavbar extends StatefulWidget {
  const _VoceNavbar({required this.voce, required this.attiva});

  final NavbarVoce voce;
  final bool attiva;

  @override
  State<_VoceNavbar> createState() => _VoceNavbarState();
}

class _VoceNavbarState extends State<_VoceNavbar> {
  bool _premuta = false;

  void _impostaPremuta(bool premuta) {
    if (_premuta == premuta) return;
    setState(() => _premuta = premuta);
  }

  @override
  Widget build(BuildContext context) {
    final colore = widget.attiva ? coloreBluNavbar : _coloreInattivo;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _impostaPremuta(true),
      onTapCancel: () => _impostaPremuta(false),
      onTapUp: (_) => _impostaPremuta(false),
      onTap: widget.voce.onTap,
      child: AnimatedScale(
        scale: _premuta ? 0.88 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (figlio, animazione) => FadeTransition(
                opacity: animazione,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.9, end: 1.0)
                      .animate(animazione),
                  child: figlio,
                ),
              ),
              child: Icon(
                widget.attiva
                    ? widget.voce.iconaAttiva
                    : widget.voce.iconaInattiva,
                key: ValueKey<bool>(widget.attiva),
                size: 27,
                color: colore,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              style: TextStyle(
                fontSize: 11.5,
                letterSpacing: 0.1,
                fontWeight: widget.attiva ? FontWeight.w700 : FontWeight.w500,
                color: colore,
              ),
              child: Text(
                widget.voce.etichetta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Una voce del pannello menu aperto dalla barra
class MenuVoce {
  final IconData icona;
  final String etichetta;
  final VoidCallback onTap;

  /// La voce di uscita e' evidenziata in rosso e senza freccia
  final bool eUscita;

  const MenuVoce({
    required this.icona,
    required this.etichetta,
    required this.onTap,
    this.eUscita = false,
  });
}

/// Pannello menu: foglio bianco con angoli superiori arrotondati e
/// righe con bordo netto, coerente con lo stile della barra.
/// Alla pressione di una voce il pannello viene chiuso e poi viene
/// eseguita l'azione della voce.
Future<void> mostraMenuNavbar({
  required BuildContext context,
  required List<MenuVoce> voci,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (contestoPannello) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Maniglia di trascinamento
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD6DEE8),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 14),
            for (final voce in voci)
              _RigaMenu(voce: voce, contestoPannello: contestoPannello),
          ],
        ),
      ),
    ),
  );
}

/// Riga del pannello menu: icona in riquadro tinto, etichetta e freccia
class _RigaMenu extends StatelessWidget {
  const _RigaMenu({required this.voce, required this.contestoPannello});

  final MenuVoce voce;
  final BuildContext contestoPannello;

  @override
  Widget build(BuildContext context) {
    final colore = voce.eUscita ? const Color(0xFFB42318) : coloreBluNavbar;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(contestoPannello).pop();
          voce.onTap();
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _coloreBordo),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colore.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(voce.icona, color: colore, size: 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  voce.etichetta,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: voce.eUscita ? colore : const Color(0xFF16202E),
                  ),
                ),
              ),
              if (!voce.eUscita)
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: _coloreInattivo,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
