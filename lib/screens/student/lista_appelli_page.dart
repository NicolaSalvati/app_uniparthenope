import 'dart:async';

import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/studentService/check_appello_data.dart';
import 'package:appuniparthenope/model/studentService/reservation_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/provider/check_exam_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/utilityFunctions/exam_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Voci del dock in alto nella bacheca appelli.
enum FiltroAppelli { disponibili, prenotati, scaduti }

/// Bacheca appelli: contatori, ricerca e appelli raggruppati per insegnamento.
class ListaAppelliPage extends StatefulWidget {
  /// Filtro aperto di default (es. dalla home, "Dettagli" sul prossimo
  /// appello apre direttamente su "Prenotati").
  final FiltroAppelli filtroIniziale;

  const ListaAppelliPage({super.key, this.filtroIniziale = FiltroAppelli.disponibili});

  @override
  State<ListaAppelliPage> createState() => _ListaAppelliPageState();
}

const _mesiAbbreviati = [
  'GEN', 'FEB', 'MAR', 'APR', 'MAG', 'GIU',
  'LUG', 'AGO', 'SET', 'OTT', 'NOV', 'DIC',
];

/// Righe mostrate per insegnamento prima di dover espandere.
const _maxAppelliVisibili = 2;

class _ListaAppelliPageState extends State<ListaAppelliPage> {
  String _query = '';

  /// Voce del dock attualmente selezionata.
  late FiltroAppelli _filtro;

  /// Nomi degli insegnamenti espansi (mostrano tutti gli appelli, non solo
  /// i primi due).
  final Set<String> _espansi = {};

  @override
  void initState() {
    super.initState();
    _filtro = widget.filtroIniziale;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BottomNavBarProvider>().updateIndex(1);
      _load();
    });
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>().authenticatedUser?.user;
    if (auth != null) {
      // Prenotazioni: servono per le schede "Prenotati" e "Scaduti".
      unawaited(StudentUtils.allReservationStudent(context, auth));
    }
    final session =
        await CheckExamUtils.resolveStudentExamSessionContext(context);
    if (session == null || !mounted) return;
    // Il service interroga gli insegnamenti in parallelo, a blocchi di 3.
    await context.read<CheckDateExamProvider>().fetchAllAppelliStudent(
          userId: session.user.userId!,
          password: session.password,
          cdsId: session.cdsId,
          courseList: session.courseList,
        );
  }

  /// Elimina la prenotazione a un appello (usata negli "Scaduti").
  Future<void> _cancella(ReservationInfo r) async {
    final session =
        await CheckExamUtils.resolveStudentExamSessionContext(context);
    if (!mounted) return;
    if (session == null ||
        r.adId == null ||
        r.appId == null ||
        session.stuId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Prenotazione non eliminabile in questo momento')));
      return;
    }

    final conferma = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Elimina prenotazione'),
        content: Text(
            'Vuoi eliminare la prenotazione a ${r.nomeAppello ?? 'questo appello'}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annulla')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.errorColor),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Elimina')),
        ],
      ),
    );
    if (conferma != true || !mounted) return;

    final esito = await context.read<CheckDateExamProvider>().cancelExamReservation(
          userId: session.user.userId!,
          password: session.password,
          cdsId: session.cdsId,
          adId: r.adId!,
          appId: r.appId!,
          stuId: session.stuId!,
          dettaglioTratto: session.dettaglioTratto,
          courseList: session.courseList,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(esito.isSuccess
          ? 'Prenotazione eliminata'
          : esito.errorMessage ?? 'Errore durante l\u2019eliminazione'),
    ));
    if (esito.isSuccess) {
      await StudentUtils.allReservationStudent(context, session.user);
    }
  }

  Future<void> _book(CheckAppello appello) async {
    final session =
        await CheckExamUtils.resolveStudentExamSessionContext(context);
    if (session == null ||
        appello.adId == null ||
        appello.appId == null ||
        !mounted) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Conferma prenotazione'),
        content: Text('Vuoi prenotare ${appello.esame ?? 'questo appello'}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annulla')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Prenota')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final result = await context.read<CheckDateExamProvider>().bookExamAppello(
          userId: session.user.userId!,
          password: session.password,
          cdsId: session.cdsId,
          adId: appello.adId!,
          appId: appello.appId!,
          dettaglioTratto: session.dettaglioTratto,
          courseList: session.courseList,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.isSuccess
            ? 'Prenotazione completata'
            : result.errorMessage ?? 'Errore durante la prenotazione'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CheckDateExamProvider>();

    final tutti = provider.allAppelliStudent
        .where((a) =>
            (a.esame ?? '').toLowerCase().contains(_query.toLowerCase()))
        .toList();

    // Prenotazioni reali dello studente: servono sia per le tab
    // "Prenotati"/"Scaduti" sia per escludere i doppioni dai "Disponibili".
    final tutteLePrenotazioni =
        context.watch<ExamDataProvider>().allReservationInfo ??
            const <ReservationInfo>[];
    final idPrenotati = tutteLePrenotazioni
        .map((r) => '${r.adId ?? ''}-${r.appId ?? ''}')
        .toSet();

    // "Disponibili": tutti gli appelli aperti (scritti e orali) non prenotati.
    final disponibili = tutti
        .where((a) =>
            !idPrenotati.contains('${a.adId ?? ''}-${a.appId ?? ''}') &&
            !_scaduto(a))
        .toList();

    final prenotazioni = tutteLePrenotazioni
        .where((r) =>
            (r.nomeAppello ?? '').toLowerCase().contains(_query.toLowerCase()))
        .toList();
    final prenotati = prenotazioni.where((r) => !_scadutaPren(r)).toList();
    final scaduti = prenotazioni.where(_scadutaPren).toList();

    final groups = <String, List<CheckAppello>>{};
    if (_filtro == FiltroAppelli.disponibili) {
      for (final a in disponibili) {
        groups.putIfAbsent(a.esame ?? 'Esame', () => []).add(a);
      }
    }

    final bool vuota = _filtro == FiltroAppelli.disponibili
        ? disponibili.isEmpty
        : _filtro == FiltroAppelli.prenotati
            ? prenotati.isEmpty
            : scaduti.isEmpty;

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StudentHero(
              eyebrow: 'Area studente',
              title: 'Bacheca appelli',
              bottomSpace: 30,
            ),
            StudentDock(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  _counter('${disponibili.length}', 'Disponibili',
                      FiltroAppelli.disponibili),
                  _counter('${prenotati.length}', 'Prenotati',
                      FiltroAppelli.prenotati),
                  _counter('${scaduti.length}', 'Scaduti',
                      FiltroAppelli.scaduti),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 130),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 13),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.lineColor),
                            boxShadow: studentShadowSm,
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.search_rounded,
                                  size: 17, color: AppColors.inkFaint),
                              const SizedBox(width: 9),
                              Expanded(
                                child: TextField(
                                  onChanged: (v) =>
                                      setState(() => _query = v),
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.inkColor),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    hintText: 'Cerca un esame…',
                                    hintStyle: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.inkFaint),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.lineColor),
                          boxShadow: studentShadowSm,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.greenColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _etichettaFiltro,
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.inkColor),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (provider.isLoading &&
                      _filtro == FiltroAppelli.disponibili)
                    const SizedBox(height: 280, child: StudentLoading())
                  else if (vuota)
                    StudentEmpty(_filtro == FiltroAppelli.prenotati
                        ? 'Nessun appello prenotato'
                        : _filtro == FiltroAppelli.scaduti
                            ? 'Nessun appello scaduto'
                            : 'Nessun appello disponibile')
                  else if (_filtro == FiltroAppelli.disponibili)
                    ...groups.entries.map(
                      (group) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _group(group.key, group.value),
                      ),
                    )
                  else
                    ...(_filtro == FiltroAppelli.prenotati
                            ? prenotati
                            : scaduti)
                        .map(
                      (r) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _prenotazioneCard(
                          r,
                          scaduta: _filtro == FiltroAppelli.scaduti,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Testo del filtro mostrato accanto alla ricerca.
  String get _etichettaFiltro => _filtro == FiltroAppelli.prenotati
      ? 'Prenotati'
      : _filtro == FiltroAppelli.scaduti
          ? 'Scaduti'
          : 'Aperti';

  /// Vero se lo studente ha gia' prenotato l'appello.
  /// Nota: `statoDes` vale spesso "Prenotabile", quindi non puo' essere usato
  /// per capire se la prenotazione e' gia' stata fatta.
  // ignore: unused_element
  bool _prenotato(CheckAppello a) {
    final stato = '${a.stato ?? ''} ${a.statoDes ?? ''}'.toLowerCase();
    return (stato.contains('prenotato') || stato.contains('iscritto')) &&
        !stato.contains('prenotabile');
  }

  /// Tipo di prova (scritto / orale) ricavato dai campi testuali delle API.
  String _tipoProva(String? descrizione, String? note, String? altro) {
    final testo = '${descrizione ?? ''} ${note ?? ''} ${altro ?? ''}'
        .toLowerCase();
    final scritto = testo.contains('scritt');
    final orale = testo.contains('oral');
    if (scritto && orale) return 'Scritto e orale';
    if (scritto) return 'Scritto';
    if (orale) return 'Orale';
    return 'Prova d\'esame';
  }

  /// Converte i numeri romani (I..V) delle API in cifre arabe.
  String _arabo(String testo) {
    const mappa = {'I': '1', 'II': '2', 'III': '3', 'IV': '4', 'V': '5'};
    return testo.replaceAllMapped(
      RegExp(r'\b(III|II|IV|V|I)\b'),
      (m) => mappa[m.group(0)] ?? m.group(0)!,
    );
  }

  /// Estrae un orario `HH:mm` da un testo libero.
  String _orarioDaTesto(String testo) {
    final match =
        RegExp(r'\b([01]?\d|2[0-3])[:.]([0-5]\d)\b').firstMatch(testo);
    if (match == null) return '';
    return '${match.group(1)!.padLeft(2, '0')}:${match.group(2)}';
  }

  /// Vero se l'appello e' passato o chiuso.
  bool _scaduto(CheckAppello a) {
    // Le date Esse3 arrivano come dd/MM/yyyy: serve il parser dedicato.
    final data = parseStudentDate(a.dataFine ?? a.dataEsame);
    if (data == null) {
      return (a.statoDes ?? '').toLowerCase().contains('chius');
    }
    final oggi = DateTime.now();
    return data.isBefore(DateTime(oggi.year, oggi.month, oggi.day));
  }

  /// Vero se la prenotazione riguarda un appello gia' passato.
  bool _scadutaPren(ReservationInfo r) {
    final data = parseStudentDate(r.dataEsa);
    if (data == null) return false;
    final oggi = DateTime.now();
    return data.isBefore(DateTime(oggi.year, oggi.month, oggi.day));
  }

  /// Card di una prenotazione: negli scaduti compare il bottone "Elimina".
  Widget _prenotazioneCard(ReservationInfo r, {required bool scaduta}) {
    // Fix: le date di Esse3 arrivano come dd/MM/yyyy, non ISO — con
    // DateTime.tryParse il riquadro data restava sempre vuoto.
    final parsed = parseStudentDate(r.dataEsa);
    var giorno = '--';
    var mese = '';
    if (parsed != null) {
      giorno = parsed.day.toString();
      mese = _mesiAbbreviati[parsed.month - 1];
    }

    final aula = (r.aulaDes ?? '').trim();
    final edificio = r.edificioDes == EdificioDes.centroDirezionale
        ? 'Centro Direzionale'
        : r.edificioDes == EdificioDes.tramiteMicrosoftTeams
            ? 'Microsoft Teams'
            : '';
    final luogo = [aula, edificio].where((e) => e.isNotEmpty).join(' \u00b7 ');
    final docente =
        '${r.nomePres ?? ''} ${r.cognomePres ?? ''}'.trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.lineColor),
        boxShadow: studentShadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  // "Scaduto" e' uno stato normale (l'appello e' solo
                  // passato), non un errore: niente rosso/corallo, un
                  // grigio neutro come nelle app serie.
                  color: scaduta
                      ? AppColors.lineColor
                      : AppColors.greenPale,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: scaduta ? AppColors.inkFaint : kGreenMid),
                ),
                child: Column(
                  children: [
                    Text(giorno,
                        style: displayStyle(
                          size: 18,
                          weight: FontWeight.w700,
                          color: scaduta
                              ? AppColors.inkSoft
                              : AppColors.greenColor,
                          height: 1,
                        )),
                    const SizedBox(height: 2),
                    Text(
                      mese,
                      style: TextStyle(
                        fontSize: 8,
                        letterSpacing: .6,
                        fontWeight: FontWeight.w800,
                        color: scaduta
                            ? AppColors.inkSoft
                            : AppColors.greenColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.nomeAppello ?? 'Appello',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: displayStyle(
                          size: 14.5, weight: FontWeight.w700, height: 1.25),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (docente.isNotEmpty) docente,
                        if (luogo.isNotEmpty) luogo,
                        if (r.desApp != null && r.desApp!.trim().isNotEmpty)
                          r.desApp!.trim(),
                      ].join(' \u00b7 '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              StudentPill(
                scaduta ? 'Appello scaduto' : 'Prenotazione attiva',
                green: !scaduta,
                // Neutro (default blu tenue), non rosso: e' un appello
                // passato, non un errore.
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _cancella(r),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 15, vertical: 10),
                  decoration: BoxDecoration(
                    color: scaduta ? AppColors.errorColor : Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    border: scaduta
                        ? null
                        : Border.all(color: AppColors.errorColor),
                  ),
                  child: Text(
                    'Elimina',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: scaduta ? Colors.white : AppColors.errorColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Cella del dock con conteggio ed etichetta.
  Widget _counter(String value, String label, FiltroAppelli filtro) {
    final bool attiva = _filtro == filtro;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filtro = filtro),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: attiva ? AppColors.primaryDarkColor : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(value,
                  style: displayStyle(
                    size: 20,
                    weight: FontWeight.w700,
                    color: attiva ? Colors.white : AppColors.inkColor,
                  )),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: attiva ? FontWeight.w800 : FontWeight.w600,
                  color: attiva ? Colors.white : AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// `.group` — intestazione insegnamento + righe appello (max 2, poi si
  /// espande su richiesta).
  Widget _group(String name, List<CheckAppello> appelli) {
    final first = appelli.first;
    final teacher = first.docenteCompleto ?? first.docente ?? 'Docente';
    final espanso = _espansi.contains(name);
    final oltreIlLimite = appelli.length > _maxAppelliVisibili;
    final visibili =
        espanso || !oltreIlLimite ? appelli : appelli.take(_maxAppelliVisibili).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lineColor),
        boxShadow: studentShadowSm,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [AppColors.primaryPaleColor, Color(0x00E3F1FA)],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primaryDarkColor,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.chat_bubble_outline_rounded,
                      size: 17, color: Colors.white),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: displayStyle(
                              size: 14.5,
                              weight: FontWeight.w700,
                              height: 1.25)),
                      const SizedBox(height: 2),
                      Text(teacher,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkSoft)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < visibili.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppColors.lineColor),
            _appelloRow(visibili[i], i == 0),
          ],
          if (oltreIlLimite)
            InkWell(
              onTap: () => setState(() {
                if (espanso) {
                  _espansi.remove(name);
                } else {
                  _espansi.add(name);
                }
              }),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: const BoxDecoration(
                  border: Border(
                      top: BorderSide(color: AppColors.lineColor)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      espanso
                          ? 'Mostra meno'
                          : 'Mostra altri ${appelli.length - _maxAppelliVisibili}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDarkColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      espanso
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: AppColors.primaryDarkColor,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _appelloRow(CheckAppello a, bool next) {
    final raw = (a.dataEsame ?? '').toString();
    var day = '--';
    var month = '';
    // Fix: stesso parser usato per prenotati/scaduti, così "19 LUG" invece
    // di un mese numerico grezzo quando la data non è ISO.
    final parsed = parseStudentDate(raw);
    if (parsed != null) {
      day = parsed.day.toString();
      month = _mesiAbbreviati[parsed.month - 1];
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: next ? AppColors.greenPale : AppColors.primaryPaleColor,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                  color: next ? kGreenMid : AppColors.primaryMidColor),
            ),
            child: Column(
              children: [
                Text(day,
                    style: displayStyle(
                      size: 17,
                      weight: FontWeight.w700,
                      color: next
                          ? AppColors.greenColor
                          : AppColors.primaryDarkColor,
                      height: 1,
                    )),
                const SizedBox(height: 2),
                Text(
                  month,
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: .6,
                    fontWeight: FontWeight.w800,
                    color:
                        next ? AppColors.greenColor : AppColors.primaryDarkColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _arabo(a.descrizione ?? a.esame ?? 'Appello'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkColor),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    StudentPill(
                      _tipoProva(a.descrizione, a.note, a.statoDes),
                      green: _tipoProva(a.descrizione, a.note, a.statoDes) ==
                          'Orale',
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        [
                          if (_orarioDaTesto(
                                  '${a.note ?? ''} ${a.dataEsame ?? ''} $raw')
                              .isNotEmpty)
                            'ore ${_orarioDaTesto('${a.note ?? ''} ${a.dataEsame ?? ''} $raw')}',
                          if ((a.docenteCompleto ?? a.docente ?? '')
                              .trim()
                              .isNotEmpty)
                            (a.docenteCompleto ?? a.docente!).trim(),
                        ].join(' \u00b7 '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkSoft),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: next ? () => _book(a) : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              decoration: BoxDecoration(
                color: next ? AppColors.primaryDarkColor : Colors.white,
                borderRadius: BorderRadius.circular(13),
                border:
                    next ? null : Border.all(color: AppColors.primaryMidColor),
                boxShadow: next ? studentShadowSm : null,
              ),
              child: Text(next ? 'Prenota' : 'Avvisami',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: next ? Colors.white : AppColors.primaryDarkColor)),
            ),
          ),
        ],
      ),
    );
  }
}
