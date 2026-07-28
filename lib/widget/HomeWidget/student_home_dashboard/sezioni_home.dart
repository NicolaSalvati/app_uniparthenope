part of '../student_home_dashboard.dart';

/// Converte gli ordinali romani in cifre nei nomi che arrivano dal backend
/// (es. "ANALISI II" resta leggibile come "Analisi 2").
String _normalizzaNumeriCorso(String testo) {
  var risultato = testo;
  const conversioni = <String, String>{
    'V': '5',
    'IV': '4',
    'III': '3',
    'II': '2',
    'I': '1',
  };
  for (final voce in conversioni.entries) {
    risultato = risultato.replaceAll(
      RegExp('\\b${voce.key}\\b', caseSensitive: false),
      voce.value,
    );
  }
  return risultato;
}

/// Card del percorso accademico: CFU conseguiti con barra di avanzamento
/// e, sotto, le tre metriche principali (media, esami, anno di corso).
class _PercorsoAccademico extends StatelessWidget {
  final TotalExamStudent? totale;
  final AverageInfo? media;
  final String? annoCorso;

  const _PercorsoAccademico({
    required this.totale,
    required this.media,
    required this.annoCorso,
  });

  /// Avvia in background l'aggiornamento delle statistiche e apre il libretto.
  void _apriLibretto(BuildContext context) {
    final utente = context.read<AuthProvider>().authenticatedUser?.user;
    if (utente != null) {
      unawaited(StudentUtils.fetchDataAndUpdateStats(context, utente));
    }
    Navigator.pushNamed(context, '/carrerStudent');
  }

  @override
  Widget build(BuildContext context) {
    final cfu = totale?.cfuPar ?? 0;
    final cfuTotali = (totale?.cfuTot ?? 0) > 0 ? totale!.cfuTot : 180.0;
    final avanzamento = (cfu / cfuTotali).clamp(0.0, 1.0).toDouble();
    final percentuale = (avanzamento * 100).round();
    final caricamento = totale == null && media == null;

    return Column(
      children: [
        _TitoloSezione(
          'Percorso accademico',
          azione: 'Apri libretto',
          onTap: () => _apriLibretto(context),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: PaletteHomeStudente.linea),
          ),
          child: caricamento
              ? const _CaricamentoPercorso()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // CFU maturati in evidenza, totale a seguire.
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${_numero(cfu)} ',
                                  style: const TextStyle(
                                    color: PaletteHomeStudente.testo,
                                    fontSize: 26,
                                    height: 1,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -.5,
                                  ),
                                ),
                                TextSpan(
                                  text: '/ ${_numero(cfuTotali)} CFU',
                                  style: const TextStyle(
                                    color: PaletteHomeStudente.secondario,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: PaletteHomeStudente.bluTenue,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$percentuale%',
                            style: const TextStyle(
                              color: PaletteHomeStudente.blu,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: avanzamento,
                        minHeight: 6,
                        color: PaletteHomeStudente.blu,
                        backgroundColor: const Color(0xFFE7EDF4),
                      ),
                    ),
                    // Riga delle metriche separata da una linea sottile.
                    Container(
                      margin: const EdgeInsets.only(top: 14),
                      padding: const EdgeInsets.only(top: 12),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: PaletteHomeStudente.linea),
                        ),
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _MetricaPercorso(
                                valore: _numero(media?.trenta),
                                etichetta: 'Media',
                              ),
                            ),
                            Container(
                              width: 1,
                              color: PaletteHomeStudente.linea,
                            ),
                            Expanded(
                              child: _MetricaPercorso(
                                valore: '${totale?.numAdSuperate ?? 0}',
                                etichetta: 'Esami',
                              ),
                            ),
                            Container(
                              width: 1,
                              color: PaletteHomeStudente.linea,
                            ),
                            Expanded(
                              child: _MetricaPercorso(
                                valore: _annoRomano(annoCorso),
                                etichetta: 'Anno',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Segnaposto mostrato mentre le statistiche non sono ancora arrivate.
class _CaricamentoPercorso extends StatelessWidget {
  const _CaricamentoPercorso();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 96,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sync_outlined, color: PaletteHomeStudente.blu),
            SizedBox(width: 10),
            Text(
              'Caricamento del percorso accademico…',
              style: TextStyle(
                color: PaletteHomeStudente.secondario,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Metrica sintetica del percorso (valore sopra, etichetta sotto).
class _MetricaPercorso extends StatelessWidget {
  final String valore;
  final String etichetta;

  const _MetricaPercorso({required this.valore, required this.etichetta});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          valore,
          maxLines: 1,
          style: const TextStyle(
            color: PaletteHomeStudente.testo,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          etichetta,
          style: const TextStyle(
            color: PaletteHomeStudente.secondario,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Card del prossimo appello prenotato: seleziona la prenotazione futura
/// piu' vicina e mostra data, aula e conto alla rovescia.
class _ProssimoAppello extends StatelessWidget {
  final List<ReservationInfo>? prenotazioni;
  final bool inCaricamento;

  const _ProssimoAppello({
    required this.prenotazioni,
    required this.inCaricamento,
  });

  /// Prenotazione futura con la data piu' vicina a oggi (se esiste).
  ({ReservationInfo voce, DateTime data})? get _prossimo {
    final ora = DateTime.now();
    final oggi = DateTime(ora.year, ora.month, ora.day);
    final elementi = (prenotazioni ?? const <ReservationInfo>[])
        .map((voce) => (voce: voce, data: _leggiData(voce.dataEsa)))
        .where((elemento) =>
            elemento.data != null && !elemento.data!.isBefore(oggi))
        .map((elemento) => (voce: elemento.voce, data: elemento.data!))
        .toList()
      ..sort((a, b) => a.data.compareTo(b.data));
    return elementi.isEmpty ? null : elementi.first;
  }

  /// Avvia in background l'aggiornamento e apre l'elenco delle prenotazioni.
  void _apriPrenotazioni(BuildContext context) {
    final utente = context.read<AuthProvider>().authenticatedUser?.user;
    if (utente != null) {
      unawaited(StudentUtils.allReservationStudent(context, utente));
    }
    Navigator.pushNamed(context, '/reservationStudent');
  }

  String _titolo(ReservationInfo voce) {
    final nome = voce.nomeAppello?.trim();
    final descrizione = voce.desApp?.trim();
    final valore = nome != null && nome.isNotEmpty
        ? nome
        : descrizione != null && descrizione.isNotEmpty
            ? descrizione
            : 'Appello prenotato';
    return _normalizzaNumeriCorso(_capitalizza(valore));
  }

  /// Testo del conto alla rovescia ("È oggi", "Manca 1 giorno", ...).
  String? _contoAllaRovescia(int? giorni) {
    if (giorni == null) return null;
    if (giorni == 0) return 'È oggi';
    if (giorni == 1) return 'Manca 1 giorno';
    return 'Mancano $giorni giorni';
  }

  @override
  Widget build(BuildContext context) {
    final prossimo = _prossimo;
    final adesso = DateTime.now();
    final giorni = prossimo == null
        ? null
        : DateTime(prossimo.data.year, prossimo.data.month, prossimo.data.day)
            .difference(DateTime(adesso.year, adesso.month, adesso.day))
            .inDays;
    final aula = prossimo?.voce.aulaDes?.trim();

    return Column(
      children: [
        _TitoloSezione(
          'Prossimo appello',
          azione: 'Vedi tutti',
          onTap: () => _apriPrenotazioni(context),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: PaletteHomeStudente.linea),
          ),
          child: inCaricamento && prossimo == null
              ? const _CaricamentoAppello()
              : IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Filo blu sul bordo sinistro, come nel mockup.
                      Container(width: 3, color: PaletteHomeStudente.blu),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: prossimo == null
                                          ? PaletteHomeStudente.attenuato
                                          : PaletteHomeStudente.verde,
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    prossimo == null
                                        ? 'NESSUN APPELLO PRENOTATO'
                                        : 'PRENOTAZIONE CONFERMATA',
                                    style: TextStyle(
                                      color: prossimo == null
                                          ? PaletteHomeStudente.secondario
                                          : PaletteHomeStudente.verde,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: .5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                prossimo == null
                                    ? 'Non hai appelli in programma'
                                    : _titolo(prossimo.voce),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: PaletteHomeStudente.testo,
                                  fontSize: 15,
                                  height: 1.32,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _RigaDettaglioAppello(
                                icona: Icons.event_outlined,
                                testo: prossimo == null
                                    ? 'Prenota un esame dalla sezione appelli'
                                    : '${prossimo.data.day} '
                                        '${_mesi[prossimo.data.month - 1]} '
                                        '${prossimo.data.year}',
                              ),
                              if (aula != null && aula.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                _RigaDettaglioAppello(
                                  icona: Icons.place_outlined,
                                  testo: _capitalizza(aula),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  if (_contoAllaRovescia(giorni) != null)
                                    Text(
                                      _contoAllaRovescia(giorni)!,
                                      style: const TextStyle(
                                        color: PaletteHomeStudente.blu,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  const Spacer(),
                                  _PulsanteDettagli(
                                    testo: prossimo == null
                                        ? 'Vedi appelli'
                                        : 'Dettagli',
                                    onTap: () => _apriPrenotazioni(context),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

/// Riga informativa dell'appello (data oppure aula) con icona.
class _RigaDettaglioAppello extends StatelessWidget {
  final IconData icona;
  final String testo;

  const _RigaDettaglioAppello({required this.icona, required this.testo});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icona, size: 14, color: PaletteHomeStudente.attenuato),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            testo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: PaletteHomeStudente.secondario,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Pulsante secondario della card appello ("Dettagli" / "Vedi appelli").
class _PulsanteDettagli extends StatelessWidget {
  final String testo;
  final VoidCallback onTap;

  const _PulsanteDettagli({required this.testo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: PaletteHomeStudente.bluTenue2),
          ),
          child: Text(
            testo,
            style: const TextStyle(
              color: PaletteHomeStudente.blu,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// Segnaposto mostrato mentre le prenotazioni sono in aggiornamento.
class _CaricamentoAppello extends StatelessWidget {
  const _CaricamentoAppello();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 86,
      child: Center(
        child: Text(
          'Aggiornamento degli appelli…',
          style: TextStyle(
            color: PaletteHomeStudente.secondario,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }
}
