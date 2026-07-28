part of '../student_home_dashboard.dart';

/// Chiave con cui vengono salvate le scorciatoie scelte dallo studente.
const String _chiavePreferenzeAccessoRapido = 'home_accesso_rapido_voci';

/// Scorciatoie disponibili nella sezione "Accesso rapido".
enum _TipoAzione { libretto, appelli, pianoStudi, tasse, badge }

extension _DatiAzione on _TipoAzione {
  IconData get icona => switch (this) {
        _TipoAzione.libretto => Icons.menu_book_outlined,
        _TipoAzione.appelli => Icons.event_available_outlined,
        _TipoAzione.pianoStudi => Icons.checklist,
        _TipoAzione.tasse => Icons.euro,
        _TipoAzione.badge => Icons.qr_code_2,
      };

  String get etichetta => switch (this) {
        _TipoAzione.libretto => 'Libretto',
        _TipoAzione.appelli => 'Appelli',
        _TipoAzione.pianoStudi => 'Piano studi',
        _TipoAzione.tasse => 'Tasse',
        _TipoAzione.badge => 'Badge',
      };

  String get rotta => switch (this) {
        _TipoAzione.libretto => '/carrerStudent',
        _TipoAzione.appelli => '/reservationStudent',
        _TipoAzione.pianoStudi => '/courseStudent',
        _TipoAzione.tasse => '/feesStudent',
        _TipoAzione.badge => '/qrCodePage',
      };
}

/// Sezione "Accesso rapido": una fila di scorciatoie a pillola che lo
/// studente puo' personalizzare (le preferenze restano salvate sul
/// dispositivo tramite SharedPreferences).
class _AzioniRapide extends StatefulWidget {
  const _AzioniRapide();

  @override
  State<_AzioniRapide> createState() => _AzioniRapideState();
}

class _AzioniRapideState extends State<_AzioniRapide> {
  /// Voci attualmente mostrate; di default sono tutte visibili.
  List<_TipoAzione> _visibili = _TipoAzione.values.toList();

  @override
  void initState() {
    super.initState();
    _caricaPreferenze();
  }

  /// Recupera dal dispositivo le scorciatoie scelte in precedenza.
  Future<void> _caricaPreferenze() async {
    final preferenze = await SharedPreferences.getInstance();
    final salvate = preferenze.getStringList(_chiavePreferenzeAccessoRapido);
    if (!mounted || salvate == null) return;
    final voci = <_TipoAzione>[];
    for (final codice in salvate) {
      for (final voce in _TipoAzione.values) {
        if (voce.name == codice) voci.add(voce);
      }
    }
    if (voci.isNotEmpty) {
      setState(() => _visibili = voci);
    }
  }

  /// Salva sul dispositivo le scorciatoie correnti.
  Future<void> _salvaPreferenze() async {
    final preferenze = await SharedPreferences.getInstance();
    await preferenze.setStringList(
      _chiavePreferenzeAccessoRapido,
      _visibili.map((voce) => voce.name).toList(),
    );
  }

  /// Precarica i dati del servizio scelto e apre la pagina corrispondente.
  void _apri(_TipoAzione tipo) {
    final utente = context.read<AuthProvider>().authenticatedUser?.user;
    if (utente != null) {
      switch (tipo) {
        case _TipoAzione.libretto:
          unawaited(StudentUtils.fetchDataAndUpdateStats(context, utente));
          break;
        case _TipoAzione.appelli:
          unawaited(StudentUtils.allReservationStudent(context, utente));
          break;
        case _TipoAzione.pianoStudi:
          unawaited(StudentUtils.allCourseStudent(context, utente));
          break;
        case _TipoAzione.tasse:
          unawaited(StudentUtils.taxesStudent(context, utente));
          break;
        case _TipoAzione.badge:
          // Il badge non richiede caricamenti preliminari.
          break;
      }
    }
    Navigator.pushNamed(context, tipo.rotta);
  }

  /// Apre il pannello con cui scegliere le scorciatoie da mostrare.
  Future<void> _personalizza() async {
    final selezione = Set<_TipoAzione>.from(_visibili);
    final conferma = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (contestoFoglio) => StatefulBuilder(
        builder: (contestoFoglio, aggiorna) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Personalizza accesso rapido',
                  style: TextStyle(
                    color: PaletteHomeStudente.testo,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Scegli le scorciatoie da mostrare nella Home.',
                  style: TextStyle(
                    color: PaletteHomeStudente.secondario,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 10),
                for (final voce in _TipoAzione.values)
                  CheckboxListTile(
                    value: selezione.contains(voce),
                    activeColor: PaletteHomeStudente.blu,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.trailing,
                    onChanged: (attiva) {
                      // Deve restare visibile almeno una scorciatoia.
                      if (attiva != true && selezione.length == 1) return;
                      aggiorna(() {
                        attiva == true
                            ? selezione.add(voce)
                            : selezione.remove(voce);
                      });
                    },
                    title: Row(
                      children: [
                        Icon(
                          voce.icona,
                          size: 18,
                          color: PaletteHomeStudente.blu,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          voce.etichetta,
                          style: const TextStyle(
                            color: PaletteHomeStudente.testo,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(contestoFoglio, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PaletteHomeStudente.blu,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Salva',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (conferma == true && mounted) {
      setState(() {
        // L'ordine di visualizzazione segue quello naturale delle voci.
        _visibili = _TipoAzione.values.where(selezione.contains).toList();
      });
      unawaited(_salvaPreferenze());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _TitoloSezione(
          'Accesso rapido',
          azione: 'Modifica',
          iconaAzione: Icons.edit_outlined,
          onTap: _personalizza,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 38,
          // La fila scorre solo in orizzontale: lo scorrimento verticale
          // della Home resta disattivato.
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              for (final voce in _visibili)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _ChipAccessoRapido(
                    tipo: voce,
                    onTap: () => _apri(voce),
                  ),
                ),
              // La pillola "Aggiungi" compare solo se manca qualche voce.
              if (_visibili.length < _TipoAzione.values.length)
                _ChipAggiungi(onTap: _personalizza),
            ],
          ),
        ),
      ],
    );
  }
}

/// Pillola dell'accesso rapido: icona blu "nuda" (senza riquadro) e testo.
class _ChipAccessoRapido extends StatelessWidget {
  final _TipoAzione tipo;
  final VoidCallback onTap;

  const _ChipAccessoRapido({required this.tipo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const StadiumBorder(
        side: BorderSide(color: PaletteHomeStudente.linea),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(tipo.icona, size: 18, color: PaletteHomeStudente.blu),
              const SizedBox(width: 7),
              Text(
                tipo.etichetta,
                style: const TextStyle(
                  color: PaletteHomeStudente.testo,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pillola con bordo tratteggiato per riaggiungere le scorciatoie nascoste.
class _ChipAggiungi extends StatelessWidget {
  final VoidCallback onTap;

  const _ChipAggiungi({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: CustomPaint(
          painter: const _BordoTratteggiatoPainter(
            colore: Color(0xFFAFC8DE),
          ),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 13),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, size: 16, color: PaletteHomeStudente.blu),
                SizedBox(width: 5),
                Text(
                  'Aggiungi',
                  style: TextStyle(
                    color: PaletteHomeStudente.blu,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Disegna un bordo a pillola tratteggiato (trattini da 4 punti, spazi da 3):
/// Flutter non lo offre di serie, quindi serve un painter dedicato.
class _BordoTratteggiatoPainter extends CustomPainter {
  final Color colore;

  const _BordoTratteggiatoPainter({required this.colore});

  @override
  void paint(Canvas canvas, Size size) {
    final pennello = Paint()
      ..color = colore
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final contorno = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(size.height / 2),
        ),
      );
    // Percorre il contorno e lo disegna a piccoli tratti.
    for (final metrica in contorno.computeMetrics()) {
      var distanza = 0.0;
      while (distanza < metrica.length) {
        var fine = distanza + 4;
        if (fine > metrica.length) fine = metrica.length;
        canvas.drawPath(metrica.extractPath(distanza, fine), pennello);
        distanza = fine + 3;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BordoTratteggiatoPainter vecchio) =>
      vecchio.colore != colore;
}
