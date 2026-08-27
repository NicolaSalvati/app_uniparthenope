import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/studentService/exam_data.dart';
import 'package:appuniparthenope/model/studentService/student_course_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

enum CareerState { loading, empty, populated }

/// Stato del libretto in base ai dati ricevuti.
CareerState checkCareerState({
  required dynamic totalExamStats,
  required dynamic aritmeticAverageStats,
  required dynamic weightedAverageStats,
  required dynamic allExamInfo,
}) {
  if (allExamInfo == null) return CareerState.loading;
  if (allExamInfo.isEmpty) return CareerState.empty;
  return CareerState.populated;
}

/// Riga del libretto ottenuta unendo la lista esami e il piano di studi.
class VoceLibretto {
  final String nome;
  final double cfu;
  final int anno;
  final double? voto;
  final bool lode;
  final bool idoneita;
  final String data;

  /// Vero se l'esame e' stato tentato ma non risulta ancora superato
  /// (esito diverso da 'S' su Esse3): come nella versione precedente, va
  /// comunque mostrato nel libretto, non nascosto.
  final bool inCorso;

  const VoceLibretto({
    required this.nome,
    required this.cfu,
    required this.anno,
    required this.voto,
    required this.lode,
    required this.idoneita,
    required this.data,
    this.inCorso = false,
  });

  /// Vero se l'esame risulta superato oppure riconosciuto come idoneita'.
  bool get sostenuto => voto != null || idoneita;
}

/// Schermata Libretto: medie, filtro per anno di corso ed elenco degli esami.
class StudentCarrerPage extends StatefulWidget {
  const StudentCarrerPage({super.key});

  @override
  State<StudentCarrerPage> createState() => _StudentCarrerPageState();
}

class _StudentCarrerPageState extends State<StudentCarrerPage> {
  /// Anno di corso selezionato nei filtri; 0 significa "Tutti".
  int _annoScelto = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BottomNavBarProvider>().updateIndex(2);
      _carica();
    });
  }

  /// Carica esami, piano di studi e stato dei singoli corsi.
  Future<void> _carica() async {
    final user = context.read<AuthProvider>().authenticatedUser?.user;
    if (user == null) return;

    await StudentUtils.fetchDataAndUpdateStats(context, user);
    if (!mounted) return;

    await StudentUtils.allCourseStudent(context, user);
    if (!mounted) return;

    final corsi = context.read<ExamDataProvider>().allCourseStudent ?? [];
    if (corsi.isEmpty) return;
    await StudentUtils.allStatusCourse(context, user, corsi);
  }

  /// Solo la data (dd/MM/yyyy), senza l'orario che l'API restituisce sempre
  /// a 00:00:00 e che non ha senso mostrare per un esame.
  String _soloData(String raw) {
    if (raw.trim().isEmpty) return '';
    final data = DateTime.tryParse(raw);
    if (data == null) return raw.split(' ').first;
    return '${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/${data.year}';
  }

  /// Chiave usata per riconoscere lo stesso insegnamento nelle due sorgenti.
  String _chiave(String? codice, String? nome) {
    final c = (codice ?? '').trim();
    return c.isNotEmpty ? c.toUpperCase() : (nome ?? '').trim().toLowerCase();
  }

  /// Costruisce il libretto direttamente dalla lista esami
  /// (`/students/myExams`), come nella versione precedente: OGNI esame
  /// restituito dall'API viene mostrato, anche quelli non ancora superati
  /// (esito diverso da 'S', mostrati come "In corso"). Il merge con il
  /// piano di studi era stato provato per arricchire i dati ma finiva per
  /// nascondere esami veri: rimosso.
  List<VoceLibretto> _voci(
    List<ExamData> esami,
    List<CourseInfo> corsi,
    Map<String, StatusCourse> stati,
  ) {
    final voci = <String, VoceLibretto>{};

    for (final e in esami) {
      final esito = (e.status.esito ?? '').toUpperCase();
      final superato = esito == 'S';
      final chiave = _chiave(e.codice, e.nome);

      // L'API restituisce piu' tentativi per lo stesso insegnamento (appelli
      // falliti/ritirati prima di quello superato): se un tentativo gia'
      // superato viene seguito da uno non superato, non va sovrascritto,
      // altrimenti l'esame sparisce da "superati" e finisce in "da
      // sostenere" pur essendo gia' stato dato (bug segnalato: 11 esami
      // fatti ma solo 7 risultavano superati).
      final esistente = voci[chiave];
      if (esistente != null && esistente.sostenuto && !superato) continue;

      voci[chiave] = VoceLibretto(
        nome: e.nome ?? AppLocalizations.of(context).translate('exam_fallback'),
        cfu: (e.cfu ?? 0).toDouble(),
        anno: e.annoId ?? 1,
        voto: superato ? e.status.voto : null,
        lode: superato && (e.status.lode ?? 0) >= 1,
        idoneita: superato && e.status.voto == null,
        data: e.status.data ?? '',
        inCorso: !superato,
      );
    }

    // Ordine: sostenuti prima di quelli in corso; a parita' di stato, data
    // crescente (il primo esame dato in cima, come si legge un libretto vero
    // via via che si va avanti negli anni). Chi non ha una data valida
    // (rara, dato mancante dall'API) scivola in fondo al proprio gruppo
    // invece di alterare l'ordine di chi ce l'ha.
    final lista = voci.values.toList()
      ..sort((a, b) {
        if (a.sostenuto != b.sostenuto) return a.sostenuto ? -1 : 1;
        final dataA = parseStudentDate(a.data);
        final dataB = parseStudentDate(b.data);
        if (dataA == null && dataB == null) {
          return a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
        }
        if (dataA == null) return 1;
        if (dataB == null) return -1;
        return dataA.compareTo(dataB);
      });
    return lista;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExamDataProvider>();
    final auth = context.watch<AuthProvider>();
    final esami = provider.allExamStudent;
    final stats = provider.totalExamStudent;
    final avg = provider.weightedAverageStatsStudent;
    final career = auth.selectedCareer ?? const <String, dynamic>{};

    final tutte = _voci(
      esami ?? <ExamData>[],
      provider.allCourseStudent ?? <CourseInfo>[],
      provider.statusCoursesMap ?? <String, StatusCourse>{},
    );

    // Gli anni dei filtri nascono dai dati e, se le API indicano una durata
    // maggiore, la sequenza viene completata (1, 2, 3, 4, 5).
    final dettaglio = career['dettaglioTratto'];
    final durata = dettaglio is Map
        ? int.tryParse((dettaglio['durataAnni'] ?? '').toString()) ?? 0
        : 0;
    final anniDati = tutte.map((v) => v.anno).where((a) => a > 0).toSet();
    final annoMassimo = [
      anniDati.isEmpty ? 0 : anniDati.reduce((a, b) => a > b ? a : b),
      durata,
    ].reduce((a, b) => a > b ? a : b);
    final anni = [for (var a = 1; a <= annoMassimo; a++) a];

    final mostrate = _annoScelto == 0
        ? tutte
        : tutte.where((v) => v.anno == _annoScelto).toList();
    // Le idoneita' (convalide/riconoscimenti, badge "OK") sono una sezione
    // a parte: non sono esami con un voto, mescolarle confondeva la lista.
    final mostrateEsami = mostrate.where((v) => !v.idoneita).toList();
    final mostrateConvalide = mostrate.where((v) => v.idoneita).toList();

    final sostenute = tutte.where((v) => v.sostenuto).length;
    final cfuPar = (stats?.cfuPar ?? 0).toDouble();
    // Fix: se i CFU ottenuti superano il totale dichiarato (dati Esse3 non
    // ancora aggiornati), il totale sale ad allinearsi — stessa correzione
    // della home, altrimenti si vede una frazione senza senso.
    final cfuTotGrezzo = (stats?.cfuTot ?? 0).toDouble();
    final cfuTot = cfuPar > cfuTotGrezzo ? cfuPar : cfuTotGrezzo;
    final pct = cfuTot > 0 ? (cfuPar / cfuTot).clamp(0.0, 1.0).toDouble() : 0.0;

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      // Header fisso e solo il resto scorre sotto: stesso schema della Home,
      // altrimenti l'header scompare scrollando e il contenuto ci finisce
      // sopra.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentHero(
            eyebrow: (career['cdsDes'] ??
                    AppLocalizations.of(context)
                        .translate('academic_path_title'))
                .toString(),
            title: AppLocalizations.of(context).translate('nav_transcript'),
            bottomSpace: 32,
            // Stesso blu piatto della home (kStudentBlue), non il gradiente
            // di default: le altre schermate studente devono avere lo
            // stesso azzurro, non uno leggermente diverso a testa.
            background: kStudentBlue,
          ),
          // Fisso insieme all'header, come il dock della Home.
          StudentDock(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                StudentRing(
                  percent: pct,
                  value: cfuPar.toInt().toString(),
                  suffix: '/${cfuTot.toInt()}',
                  label: AppLocalizations.of(context).translate('cfu_label'),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    children: [
                      StudentKv(
                          AppLocalizations.of(context)
                              .translate('weighted_average_label'),
                          avg == null
                              ? '\u2014'
                              : avg.trenta
                                  .toStringAsFixed(2)
                                  .replaceAll('.', ','),
                          suffix: '/30'),
                      StudentKv(
                          AppLocalizations.of(context)
                              .translate('estimated_grade_label'),
                          avg == null
                              ? '\u2014'
                              : avg.centodieci.toStringAsFixed(0),
                          suffix: '/110'),
                      StudentKv(
                        AppLocalizations.of(context)
                            .translate('exams_taken_label'),
                        '$sostenute',
                        suffix: '/${tutte.length}',
                        divider: false,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Tab anno fissi insieme al dock: solo l'elenco sotto scorre.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: StudentTabs(
              items: [
                for (final a in anni)
                  '$a${AppLocalizations.of(context).translate('year_ordinal_suffix')}',
                AppLocalizations.of(context).translate('all_years_label'),
              ],
              selected: _annoScelto == 0 ? anni.length : _annoScelto - 1,
              onChanged: (i) =>
                  setState(() => _annoScelto = i == anni.length ? 0 : i + 1),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 130),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (esami == null)
                          const SizedBox(height: 280, child: StudentLoading())
                        else if (mostrate.isEmpty)
                          StudentEmpty(AppLocalizations.of(context)
                              .translate('no_exams_this_year'))
                        else ...[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: mostrateEsami.map(_rigaCard).toList(),
                          ),
                          // Le idoneita' (voto "OK") sono convalide, non
                          // esami veri e propri: stanno a parte, sotto la
                          // propria intestazione, invece di mescolarsi nella
                          // stessa lista.
                          if (mostrateConvalide.isNotEmpty) ...[
                            SizedBox(height: mostrateEsami.isEmpty ? 0 : 22),
                            _intestazioneSezione(AppLocalizations.of(context)
                                .translate('convalide_section_label',
                                    fallback: 'Convalide')),
                            const SizedBox(height: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children:
                                  mostrateConvalide.map(_rigaCard).toList(),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Intestazione di sezione: testo maiuscolo grigio + linea orizzontale.
  Widget _intestazioneSezione(String titolo) => Row(
        children: [
          Text(
            titolo.toUpperCase(),
            style: TextStyle(
              fontSize: 10.5,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w800,
              color: AppColors.inkFaint,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Divider(height: 1, thickness: 1, color: AppColors.lineColor),
          ),
        ],
      );

  /// Card dell'esame: badge del voto, insegnamento, data ed esito, CFU.
  ///
  /// Ogni esame e' una card isolata (bordo + raggio + margine), non piu' una
  /// riga separata da un divisorio dentro un'unica lista: cosi' l'esame con
  /// lode puo' distinguersi con un trattamento cromatico dedicato invece di
  /// perdersi identico agli altri.
  Widget _rigaCard(VoceLibretto v) {
    // Tutti gli esami sono mostrati, sostenuti o no: quando l'API non
    // restituisce il voto (idoneita') compare "\u2013", quando l'esame non
    // e' ancora superato compare il badge "In corso".
    // Come nella versione precedente: le idoneita' mostrano "OK" nella
    // casella del voto, non un trattino generico.
    final Widget badge = v.inCorso
        ? StudentBadge('\u2013',
            background: AppColors.primaryPaleColor,
            foreground: AppColors.primaryDarkColor,
            dashed: true,
            fontSize: 15)
        : v.lode
            // "30L" con un verde più scuro di quello dei "30" semplici: la
            // lode si distingue solo qui, non con un trattamento diverso
            // dell'intera card (tutte le card restano uguali tra loro).
            ? StudentBadge('${(v.voto ?? 30).toInt()}L',
                background: kLodeGreen, fontSize: 11)
            : v.voto != null
                ? StudentBadge.grade(v.voto)
                : StudentBadge(AppLocalizations.of(context).translate('ok'),
                    background: AppColors.primaryPaleColor,
                    foreground: AppColors.primaryDarkColor,
                    fontSize: 12);

    final String data = _soloData(v.data);
    final String esito = v.voto != null
        ? (v.lode
            ? AppLocalizations.of(context)
                .translate('with_honors_label', fallback: 'Con lode')
            : AppLocalizations.of(context).translate('exam_passed_state'))
        : v.idoneita
            ? AppLocalizations.of(context)
                .translate('suitability_label', fallback: 'Idoneit\u00e0')
            : AppLocalizations.of(context).translate('exam_passed_state');
    final String sottotitolo = v.inCorso
        ? AppLocalizations.of(context).translate('exam_pending_state')
        : (data.isEmpty ? esito : '$data \u00b7 $esito');

    // Tutte le card sono uguali tra loro: la lode si legge solo dal badge
    // (verde più scuro + "L"), non da un bordo/sfondo diverso della card.
    final Color testoSecondario = AppColors.inkSoft;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.canvasColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lineColor),
        boxShadow: studentShadowSm,
      ),
      child: Row(
        children: [
          badge,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  v.nome,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkColor,
                  ),
                ),
                if (sottotitolo.trim().isNotEmpty)
                  Text(
                    sottotitolo.trim(),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: testoSecondario,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${v.cfu.toInt()} ${AppLocalizations.of(context).translate('cfu_label')}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: testoSecondario,
            ),
          ),
        ],
      ),
    );
  }
}
