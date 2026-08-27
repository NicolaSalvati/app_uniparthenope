import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/studentService/check_appello_data.dart';
import 'package:appuniparthenope/model/studentService/reservation_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/provider/check_exam_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/utilityFunctions/date_parsing.dart';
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

  const ListaAppelliPage(
      {super.key, this.filtroIniziale = FiltroAppelli.disponibili});

  @override
  State<ListaAppelliPage> createState() => _ListaAppelliPageState();
}

/// Mesi abbreviati (3 lettere maiuscole) per i badge data: non puo' essere
/// una `const` perche' la traduzione richiede il [BuildContext].
List<String> _mesiAbbreviati(BuildContext context) {
  final loc = AppLocalizations.of(context);
  return [
    loc.translate('month_abbr_jan'),
    loc.translate('month_abbr_feb'),
    loc.translate('month_abbr_mar'),
    loc.translate('month_abbr_apr'),
    loc.translate('month_abbr_may'),
    loc.translate('month_abbr_jun'),
    loc.translate('month_abbr_jul'),
    loc.translate('month_abbr_aug'),
    loc.translate('month_abbr_sep'),
    loc.translate('month_abbr_oct'),
    loc.translate('month_abbr_nov'),
    loc.translate('month_abbr_dec'),
  ];
}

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

  /// Porta a video appelli e prenotazioni.
  ///
  /// Se il precarico eseguito all'ingresso nell'app ha gia' riempito i due
  /// elenchi non parte alcuna richiesta: la schermata si disegna e basta. Il
  /// ricarico vero avviene solo su richiesta esplicita ([forceRefresh], dal
  /// trascinamento verso il basso) o dopo una prenotazione.
  Future<void> _load({bool forceRefresh = false}) async {
    final prenotazioniPronte =
        context.read<ExamDataProvider>().allReservationInfo != null;
    if (!forceRefresh &&
        prenotazioniPronte &&
        context.read<CheckDateExamProvider>().appelliPronti) {
      return;
    }

    final auth = context.read<AuthProvider>().authenticatedUser?.user;
    // Prenotazioni: servono per "Prenotati"/"Scaduti" e per non far comparire
    // fra i "Disponibili" un appello gia' prenotato. Prima partivano senza
    // await: nei primi frame l'elenco era incoerente.
    final prenotazioni = auth != null
        ? StudentUtils.allReservationStudent(context, auth)
        : Future<void>.value();
    final session =
        await CheckExamUtils.resolveStudentExamSessionContext(context);
    if (session == null || !mounted) {
      await prenotazioni;
      return;
    }
    // Una sola richiesta al gateway, che filtra e ordina gli appelli.
    await context.read<CheckDateExamProvider>().fetchAllAppelliStudent(
          userId: session.user.userId!,
          password: session.password,
          cdsId: session.cdsId,
          courseList: session.courseList,
          forceRefresh: forceRefresh,
        );
    await prenotazioni;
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
      showStudentToast(context,
          AppLocalizations.of(context).translate('reservation_not_cancellable_now'),
          icon: Icons.error_outline_rounded, warning: true);
      return;
    }

    final loc = AppLocalizations.of(context);
    final conferma = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(loc.translate('delete_reservation_title')),
        content: Text(
            '${loc.translate('delete_reservation_confirm_prefix')} ${r.nomeAppello ?? loc.translate('exam_fallback')}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(loc.translate('annulla_button'))),
          FilledButton(
              style:
                  FilledButton.styleFrom(backgroundColor: AppColors.errorColor),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(loc.translate('delete_button'))),
        ],
      ),
    );
    if (conferma != true || !mounted) return;

    final esito =
        await context.read<CheckDateExamProvider>().cancelExamReservation(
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
    if (esito.isSuccess) {
      showStudentToast(context,
          AppLocalizations.of(context).translate('reservation_deleted_toast'),
          icon: Icons.check_circle_rounded);
      await StudentUtils.allReservationStudent(context, session.user);
    } else {
      await StudentErrorDialog.show(
        context,
        title: AppLocalizations.of(context).translate('deletion_failed_title'),
        message: esito.errorMessage ??
            AppLocalizations.of(context).translate('deletion_failed_message'),
        onPrimary: () => _cancella(r),
      );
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
    final loc = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(loc.translate('confirm_reservation_title')),
        content: Text(
            '${loc.translate('confirm_booking_prefix')} ${appello.esame ?? loc.translate('exam_fallback')}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(loc.translate('annulla_button'))),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(loc.translate('exam_book_button'))),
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
    if (result.isSuccess) {
      showStudentToast(context,
          AppLocalizations.of(context).translate('reservation_completed_toast'),
          icon: Icons.check_circle_rounded);
      // Senza questo ricarico l'appello restava fra i "Disponibili" e non
      // compariva fra i "Prenotati" fino a un riavvio della pagina.
      if (mounted) {
        await StudentUtils.allReservationStudent(context, session.user);
      }
    } else {
      await StudentErrorDialog.show(
        context,
        title: AppLocalizations.of(context).translate('booking_failed_title'),
        message: result.errorMessage ??
            AppLocalizations.of(context).translate('booking_failed_message'),
        onPrimary: () => _book(appello),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final provider = context.watch<CheckDateExamProvider>();

    final q = _query.trim().toLowerCase();
    // La ricerca guarda anche il testo davvero mostrato in riga
    // (`descrizione`), non solo `esame`: prima, cercando la dicitura vista a
    // schermo, non si trovava nulla.
    final tutti = provider.allAppelliStudent.where((a) {
      if (q.isEmpty) return true;
      final testo =
          '${a.esame ?? ''} ${a.descrizione ?? ''} ${a.note ?? ''}'
              .toLowerCase();
      return testo.contains(q);
    }).toList();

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
        .where((r) => (r.nomeAppello ?? '').toLowerCase().contains(q))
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
      // Header, dock dei contatori e barra di ricerca fissi: solo l'elenco
      // sotto scorre (stesso schema di Home/Libretto/Tasse).
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentHero(
            eyebrow: loc.translate('student_area_eyebrow'),
            title: loc.translate('exam_board_title'),
            bottomSpace: 30,
            // Stesso blu piatto della home, non il gradiente di default.
            background: kStudentBlue,
          ),
          StudentDock(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                _counter('${disponibili.length}', loc.translate('available_label'),
                    FiltroAppelli.disponibili),
                _counter('${prenotati.length}', loc.translate('booked_status'),
                    FiltroAppelli.prenotati),
                _counter('${scaduti.length}', loc.translate('overdue'),
                    FiltroAppelli.scaduti),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    decoration: BoxDecoration(
                      color: AppColors.canvasColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.lineColor),
                      boxShadow: studentShadowSm,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded,
                            size: 17, color: AppColors.inkFaint),
                        const SizedBox(width: 9),
                        Expanded(
                          child: TextField(
                            onChanged: (v) => setState(() => _query = v),
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.inkColor),
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: loc.translate('search_exam_hint'),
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
                    color: AppColors.canvasColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.lineColor),
                    boxShadow: studentShadowSm,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: AppColors.greenColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _etichettaFiltro,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            // Trascinamento verso il basso: forza il ricarico anche quando
            // la copia in memoria e' ancora valida.
            child: RefreshIndicator(
              onRefresh: () => _load(forceRefresh: true),
              child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (provider.isLoading &&
                        !provider.appelliPronti &&
                        _filtro == FiltroAppelli.disponibili)
                      const SizedBox(height: 280, child: StudentLoading())
                    else if (vuota)
                      StudentEmpty(_filtro == FiltroAppelli.prenotati
                          ? loc.translate('no_booked_exams')
                          : _filtro == FiltroAppelli.scaduti
                              ? loc.translate('no_expired_exams')
                              : loc.translate('no_available_exams'))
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
            ),
            ),
          ),
        ],
      ),
    );
  }

  /// Testo del filtro mostrato accanto alla ricerca.
  String get _etichettaFiltro => _filtro == FiltroAppelli.prenotati
      ? AppLocalizations.of(context).translate('booked_status')
      : _filtro == FiltroAppelli.scaduti
          ? AppLocalizations.of(context).translate('overdue')
          : AppLocalizations.of(context).translate('open_label');

  /// Tipo di prova (scritto / orale) ricavato dai campi testuali delle API.
  String _tipoProva(String? descrizione, String? note, String? altro) {
    final testo =
        '${descrizione ?? ''} ${note ?? ''} ${altro ?? ''}'.toLowerCase();
    final scritto = testo.contains('scritt');
    final orale = testo.contains('oral');
    final loc = AppLocalizations.of(context);
    if (scritto && orale) return loc.translate('written_and_oral_exam');
    if (scritto) return loc.translate('written_exam');
    if (orale) return loc.translate('oral_exam');
    return loc.translate('generic_exam_test');
  }

  /// Vero se il tipo di prova ricavato e' orale (per lo stile del badge):
  /// confronta sul valore GIA' tradotto restituito da [_tipoProva], non su
  /// un letterale italiano fisso (altrimenti il confronto fallirebbe con
  /// l'app in inglese).
  bool _eOrale(String? descrizione, String? note, String? altro) =>
      _tipoProva(descrizione, note, altro) ==
      AppLocalizations.of(context).translate('oral_exam');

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

  /// Vero se l'appello e' ormai passato.
  ///
  /// Si guarda la DATA D'ESAME, non `dataFine` (che e' la chiusura delle
  /// iscrizioni). Con la vecchia logica un appello con le iscrizioni gia'
  /// chiuse spariva da tutte e tre le schede pur non essendosi ancora
  /// svolto, mentre su Esse3 resta perfettamente visibile. E se la data non
  /// e' interpretabile non si nasconde niente: meglio un appello in piu' che
  /// un appello perso.
  bool _scaduto(CheckAppello a) {
    final data = parseStudentDate(a.dataEsame) ?? parseStudentDate(a.dataFine);
    if (data == null) return false;
    return data.isBefore(oggiAMezzanotte());
  }

  /// Vero se lo studente puo' prenotare ORA questo appello.
  ///
  /// Prima la UI considerava prenotabile soltanto la PRIMA riga di ogni
  /// insegnamento (`i == 0`): tutti gli altri appelli dello stesso esame
  /// erano visibili ma non prenotabili, anche quando su Esse3 le iscrizioni
  /// erano aperte. Ora conta lo stato Esse3 e la finestra di iscrizione.
  bool _prenotabile(CheckAppello a) {
    // Il gateway v3 lo dice esplicitamente: ci si fida di quello.
    if (a.bookable != null) return a.bookable!;

    final stato = (a.stato ?? '').trim().toUpperCase();
    if (stato.isNotEmpty && stato != 'P') return false;

    final ora = DateTime.now();
    final apertura = parseStudentDate(a.dataInizio);
    if (apertura != null &&
        ora.isBefore(DateTime(apertura.year, apertura.month, apertura.day))) {
      return false; // iscrizioni non ancora aperte
    }
    final chiusura = parseStudentDate(a.dataFine);
    if (chiusura != null &&
        ora.isAfter(DateTime(
            chiusura.year, chiusura.month, chiusura.day, 23, 59, 59))) {
      return false; // iscrizioni chiuse
    }
    return true;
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
    final loc = AppLocalizations.of(context);
    // Fix: le date di Esse3 arrivano come dd/MM/yyyy, non ISO — con
    // DateTime.tryParse il riquadro data restava sempre vuoto.
    final parsed = parseStudentDate(r.dataEsa);
    var giorno = '--';
    var mese = '';
    if (parsed != null) {
      giorno = parsed.day.toString();
      mese = _mesiAbbreviati(context)[parsed.month - 1];
    }

    final aula = (r.aulaDes ?? '').trim();
    final edificio = r.edificioDes == EdificioDes.centroDirezionale
        ? 'Centro Direzionale'
        : r.edificioDes == EdificioDes.tramiteMicrosoftTeams
            ? 'Microsoft Teams'
            : '';
    final luogo = [aula, edificio].where((e) => e.isNotEmpty).join(' \u00b7 ');
    final docente = '${r.nomePres ?? ''} ${r.cognomePres ?? ''}'.trim();

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _showReservationDetail(r, scaduta: scaduta),
      child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.canvasColor,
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
                  color: scaduta ? AppColors.lineColor : AppColors.greenPale,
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
                        color:
                            scaduta ? AppColors.inkSoft : AppColors.greenColor,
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
                      r.nomeAppello ?? loc.translate('exam_fallback'),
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
                      style: TextStyle(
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
                scaduta
                    ? loc.translate('expired_exam_status')
                    : loc.translate('active_reservation_status'),
                green: !scaduta,
                // Neutro (default blu tenue), non rosso: e' un appello
                // passato, non un errore.
              ),
              const Spacer(),
              // Un appello scaduto non e' piu' eliminabile (non c'e' nulla
              // da annullare): il bottone compare solo sulle prenotazioni
              // attive.
              if (!scaduta)
                GestureDetector(
                  onTap: () => _cancella(r),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.canvasColor,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: AppColors.errorColor),
                    ),
                    child: Text(
                      loc.translate('delete_button'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.errorColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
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
    final loc = AppLocalizations.of(context);
    final first = appelli.first;
    final teacher =
        first.docenteCompleto ?? first.docente ?? loc.translate('teacher_label');
    final espanso = _espansi.contains(name);
    final oltreIlLimite = appelli.length > _maxAppelliVisibili;
    final visibili = espanso || !oltreIlLimite
        ? appelli
        : appelli.take(_maxAppelliVisibili).toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.canvasColor,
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
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  AppColors.primaryPaleColor,
                  AppColors.primaryPaleColor.withValues(alpha: 0),
                ],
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
                          style: TextStyle(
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
              Divider(
                  height: 1, thickness: 1, color: AppColors.lineColor),
            _appelloRow(visibili[i], _prenotabile(visibili[i])),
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
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.lineColor)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      espanso
                          ? loc.translate('show_less')
                          : '${loc.translate('show_more_prefix')} ${appelli.length - _maxAppelliVisibili}',
                      style: TextStyle(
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

  /// Tile del dettaglio: sfondo sfumato bianco→azzurro pallido, icona
  /// colorata — coerente col linguaggio "ricco" scelto per l'app (gradienti
  /// + ombre), non le tile piatte del primo giro.
  Widget _detailTile(IconData icon, String label, String value) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.canvasColor, AppColors.primaryPaleColor],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.lineColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 13, color: AppColors.primaryDarkColor),
                  const SizedBox(width: 4),
                  Text(label,
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkSoft)),
                ],
              ),
              const SizedBox(height: 4),
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkColor)),
            ],
          ),
        ),
      );

  String _fmtData(DateTime? d) => d == null
      ? '—'
      : '${d.day.toString().padLeft(2, '0')}/'
          '${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// Guscio comune dei due bottom sheet di dettaglio (appello disponibile /
  /// prenotazione): stesso impianto — titolo + badge di stato sfumato,
  /// griglia di tile, nota opzionale, CTA sfumata coerente con lo stato.
  Future<void> _showDetailSheet({
    required String title,
    String? docente,
    required String statusLabel,
    required Color statusBase,
    required Color statusDark,
    required List<Widget> tileRows,
    String? note,
    required String ctaLabel,
    bool ctaEnabled = true,
    Color? ctaBase,
    Color? ctaDark,
    VoidCallback? onCta,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          decoration: BoxDecoration(
            color: AppColors.canvasColor,
            borderRadius: BorderRadius.circular(26),
            boxShadow: studentShadow,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                        color: AppColors.lineColor,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkColor),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        gradient:
                            LinearGradient(colors: [statusBase, statusDark]),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                              color: statusDark.withValues(alpha: .32),
                              blurRadius: 8,
                              offset: const Offset(0, 3)),
                        ],
                      ),
                      child: Text(
                        statusLabel,
                        style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white),
                      ),
                    ),
                  ],
                ),
                if ((docente ?? '').isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                      '${AppLocalizations.of(context).translate('professor_prefix')} $docente',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft)),
                ],
                const SizedBox(height: 18),
                for (var i = 0; i < tileRows.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  tileRows[i],
                ],
                if ((note ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryPaleColor.withValues(alpha: .6),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.lineColor),
                    ),
                    child: Text(note!.trim(),
                        style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: AppColors.inkSoft)),
                  ),
                ],
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: ctaEnabled
                        ? LinearGradient(colors: [
                            ctaBase ?? AppColors.primaryColor,
                            ctaDark ?? AppColors.primaryDarkColor,
                          ])
                        : null,
                    color: ctaEnabled ? null : AppColors.lineColor,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: ctaEnabled
                        ? [
                            BoxShadow(
                                color: (ctaDark ?? AppColors.primaryDarkColor)
                                    .withValues(alpha: .35),
                                blurRadius: 14,
                                offset: const Offset(0, 6)),
                          ]
                        : null,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: ctaEnabled
                          ? () {
                              Navigator.of(sheetContext).pop();
                              onCta?.call();
                            }
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Center(
                          child: Text(
                            ctaLabel,
                            style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: ctaEnabled
                                    ? Colors.white
                                    : AppColors.inkSoft),
                          ),
                        ),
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
  }

  /// Bottom sheet di dettaglio di un appello disponibile: tutti i campi che
  /// l'elenco compatto tronca (finestra di iscrizione, numero iscritti,
  /// note) più l'azione coerente con lo stato dell'appello.
  Future<void> _showAppelloDetail(CheckAppello a, bool next) async {
    final loc = AppLocalizations.of(context);
    final dataEsame = parseStudentDate(a.dataEsame);
    final iscrEntro = parseStudentDate(a.dataFine);
    final iscrDa = parseStudentDate(a.dataInizio);
    final orario = _orarioDaTesto('${a.note ?? ''} ${a.dataEsame ?? ''}');
    final docente = (a.docenteCompleto ?? a.docente ?? '').trim();

    await _showDetailSheet(
      title: _arabo(a.descrizione ?? a.esame ?? loc.translate('exam_fallback')),
      docente: docente,
      statusLabel: a.statoDes ??
          (next
              ? loc.translate('registration_open_status')
              : loc.translate('not_open_status')),
      statusBase: next ? AppColors.greenColor : AppColors.primaryColor,
      statusDark: next ? const Color(0xFF2E5C46) : AppColors.primaryDarkColor,
      tileRows: [
        Row(children: [
          _detailTile(Icons.calendar_month_rounded, loc.translate('date_and_time_label'),
              orario.isEmpty ? _fmtData(dataEsame) : '${_fmtData(dataEsame)}, $orario'),
          const SizedBox(width: 10),
          _detailTile(Icons.forum_rounded, loc.translate('exam_type_label'),
              _tipoProva(a.descrizione, a.note, a.statoDes)),
        ]),
        Row(children: [
          _detailTile(Icons.schedule_rounded,
              loc.translate('registration_deadline_label'), _fmtData(iscrEntro)),
          const SizedBox(width: 10),
          _detailTile(Icons.groups_rounded, loc.translate('enrolled_count'),
              '${a.numIscritti ?? 0}'),
        ]),
        if (iscrDa != null)
          Row(children: [
            _detailTile(Icons.event_available_rounded,
                loc.translate('registration_open_from_label'), _fmtData(iscrDa)),
          ]),
      ],
      note: a.note,
      ctaLabel: next
          ? loc.translate('book_this_exam_action')
          : loc.translate('registration_not_open_yet'),
      ctaEnabled: next,
      onCta: () => _book(a),
    );
  }

  /// Bottom sheet di dettaglio di una prenotazione (tab "Prenotati" e
  /// "Scaduti"): stesso guscio dell'appello disponibile, dati e CTA diversi.
  Future<void> _showReservationDetail(ReservationInfo r,
      {required bool scaduta}) async {
    final loc = AppLocalizations.of(context);
    final dataEsame = parseStudentDate(r.dataEsa);
    final aula = (r.aulaDes ?? '').trim();
    final edificio = r.edificioDes == EdificioDes.centroDirezionale
        ? 'Centro Direzionale'
        : r.edificioDes == EdificioDes.tramiteMicrosoftTeams
            ? 'Microsoft Teams'
            : '';
    final luogo = [aula, edificio].where((e) => e.isNotEmpty).join(' · ');
    final docente = '${r.nomePres ?? ''} ${r.cognomePres ?? ''}'.trim();

    await _showDetailSheet(
      title: r.nomeAppello ?? loc.translate('exam_fallback'),
      docente: docente,
      statusLabel: scaduta
          ? loc.translate('expired_exam_status')
          : loc.translate('active_reservation_status'),
      statusBase: scaduta ? AppColors.inkFaint : AppColors.greenColor,
      statusDark: scaduta ? AppColors.inkSoft : const Color(0xFF2E5C46),
      tileRows: [
        Row(children: [
          _detailTile(Icons.calendar_month_rounded,
              loc.translate('exam_date_label'), _fmtData(dataEsame)),
          const SizedBox(width: 10),
          _detailTile(Icons.groups_rounded, loc.translate('enrolled_count'),
              '${r.numIscritti ?? 0}'),
        ]),
        if (luogo.isNotEmpty)
          Row(children: [
            _detailTile(Icons.location_on_rounded, loc.translate('location_label'), luogo),
          ]),
      ],
      note: r.note,
      ctaLabel: scaduta
          ? loc.translate('exam_concluded_label')
          : loc.translate('delete_reservation_title'),
      ctaEnabled: !scaduta,
      ctaBase: const Color(0xFFE07A6C),
      ctaDark: AppColors.errorColor,
      onCta: () => _cancella(r),
    );
  }

  Widget _appelloRow(CheckAppello a, bool next) {
    final loc = AppLocalizations.of(context);
    final raw = (a.dataEsame ?? '').toString();
    var day = '--';
    var month = '';
    // Fix: stesso parser usato per prenotati/scaduti, così "19 LUG" invece
    // di un mese numerico grezzo quando la data non è ISO.
    final parsed = parseStudentDate(raw);
    if (parsed != null) {
      day = parsed.day.toString();
      month = _mesiAbbreviati(context)[parsed.month - 1];
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _showAppelloDetail(a, next),
      child: Padding(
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
                    color: next
                        ? AppColors.greenColor
                        : AppColors.primaryDarkColor,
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
                  _arabo(a.descrizione ?? a.esame ?? loc.translate('exam_fallback')),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkColor),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    StudentPill(
                      _tipoProva(a.descrizione, a.note, a.statoDes),
                      green: _eOrale(a.descrizione, a.note, a.statoDes),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        [
                          if (_orarioDaTesto(
                                  '${a.note ?? ''} ${a.dataEsame ?? ''} $raw')
                              .isNotEmpty)
                            '${loc.translate('hour_prefix')} ${_orarioDaTesto('${a.note ?? ''} ${a.dataEsame ?? ''} $raw')}',
                          if ((a.docenteCompleto ?? a.docente ?? '')
                              .trim()
                              .isNotEmpty)
                            (a.docenteCompleto ?? a.docente!).trim(),
                        ].join(' \u00b7 '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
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
                color: next ? AppColors.primaryDarkColor : AppColors.canvasColor,
                borderRadius: BorderRadius.circular(13),
                border:
                    next ? null : Border.all(color: AppColors.primaryMidColor),
                boxShadow: next ? studentShadowSm : null,
              ),
              // Prima qui compariva "Avvisami", un bottone che non faceva
              // nulla: ora si dice semplicemente che non e' prenotabile.
              child: Text(next
                  ? loc.translate('exam_book_button')
                  : loc.translate('not_open_status'),
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: next ? Colors.white : AppColors.primaryDarkColor)),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
