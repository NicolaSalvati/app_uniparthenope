import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/studentService/exam_data.dart';
import 'package:appuniparthenope/model/studentService/student_course_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Riga del piano di studi: unisce il corso con il suo stato (voto/superamento)
/// e con il semestre ricavato dalla lista esami.
class VoceCorso {
  final String nome;
  final String codice;
  final double cfu;
  final int anno;
  final int semestre; // 1, 2 oppure 0 = annuale / non definito
  final bool superata;
  final double? voto;
  final bool lode;

  const VoceCorso({
    required this.nome,
    required this.codice,
    required this.cfu,
    required this.anno,
    required this.semestre,
    required this.superata,
    required this.voto,
    required this.lode,
  });
}

/// Schermata "Piano dei corsi": anello CFU, metriche, tab dinamiche per anno
/// (1..N, quindi anche 4 e 5 anno) e card corso divise per semestre.
class CourseStudentPage extends StatefulWidget {
  const CourseStudentPage({super.key});

  @override
  State<CourseStudentPage> createState() => _CourseStudentPageState();
}

class _CourseStudentPageState extends State<CourseStudentPage> {
  int _annoScelto = 1;
  bool _annoInizializzato = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carica();
    });
  }

  /// Scarica piano di studi, esami (per i semestri) e stato dei corsi.
  ///
  /// Il piano di studi e le statistiche esami sono richieste indipendenti
  /// (nessuna delle due usa il risultato dell'altra): partivano in serie,
  /// una dopo l'altra, raddoppiando l'attesa percepita all'apertura della
  /// pagina. Ora partono insieme; solo lo stato dei corsi deve aspettare
  /// il piano di studi, perché gli serve l'elenco appena scaricato.
  Future<void> _carica() async {
    final user = context.read<AuthProvider>().authenticatedUser?.user;
    if (user == null) return;

    final servonoStatistiche =
        context.read<ExamDataProvider>().allExamStudent == null;

    final corsiFuture = StudentUtils.allCourseStudent(context, user);
    final statsFuture = servonoStatistiche
        ? StudentUtils.fetchDataAndUpdateStats(context, user)
        : Future<void>.value();

    await corsiFuture;
    if (!mounted) return;

    final corsi = context.read<ExamDataProvider>().allCourseStudent ?? [];
    final statoFuture = corsi.isEmpty
        ? Future<void>.value()
        : StudentUtils.allStatusCourse(context, user, corsi);

    await Future.wait([statsFuture, statoFuture]);
  }

  String _chiave(String? codice, String? nome) {
    final c = (codice ?? '').trim();
    return c.isNotEmpty ? c.toUpperCase() : (nome ?? '').trim().toLowerCase();
  }

  /// Ricava il semestre da una descrizione testuale ("Primo Semestre", "II").
  int _semestreDa(String? valore) {
    final v = (valore ?? '').toLowerCase().trim();
    if (v.isEmpty) return 0;
    if (v.contains('annual')) return 0;
    if (v.contains('2') || v.contains('second') || v.startsWith('ii')) return 2;
    if (v.contains('1') || v.contains('prim') || v.startsWith('i')) return 1;
    return 0;
  }

  List<VoceCorso> _voci(
    List<CourseInfo> corsi,
    Map<String, StatusCourse> stati,
    List<ExamData> esami,
  ) {
    // I semestri arrivano dalla lista esami: e' l'unica sorgente che li espone.
    final semestri = <String, int>{};
    for (final e in esami) {
      var sem = _semestreDa(e.semestre);
      if (sem == 0) sem = _semestreDa(e.semestreDes);
      if (sem != 0) semestri[_chiave(e.codice, e.nome)] = sem;
    }

    return corsi.map((c) {
      final codice = c.codice.trim();
      final stato = stati[codice.isEmpty ? 'ad:${c.adId}' : codice];
      final superata = stato != null &&
          (stato.voto != null ||
              stato.stato.toLowerCase().contains('super') ||
              stato.tipo.toLowerCase().contains('ido'));
      var semestre = semestri[_chiave(c.codice, c.nome)] ?? 0;
      if (semestre == 0) {
        semestre = _semestreDa(c.semestreDes);
        if (semestre == 0) semestre = _semestreDa(c.semestre);
      }
      return VoceCorso(
        nome: c.nome,
        codice: codice,
        cfu: c.cfu,
        anno: c.annoId <= 0 ? 1 : c.annoId,
        semestre: semestre,
        superata: superata,
        voto: stato?.voto,
        lode: (stato?.lode ?? 0) >= 1,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExamDataProvider>();
    final auth = context.watch<AuthProvider>();
    final career = auth.selectedCareer ?? const <String, dynamic>{};
    final corsi = provider.allCourseStudent;

    final tutte = _voci(
      corsi ?? <CourseInfo>[],
      provider.statusCoursesMap ?? <String, StatusCourse>{},
      provider.allExamStudent ?? <ExamData>[],
    );

    // Anni disponibili: dal piano di studi e dalla durata legale del corso,
    // cosi vengono mostrati anche 4 e 5 anno quando la facolta' li prevede.
    final dettaglio = career['dettaglioTratto'];
    final durata = dettaglio is Map
        ? int.tryParse((dettaglio['durataAnni'] ?? '').toString()) ?? 0
        : 0;
    final anniDati = tutte.map((v) => v.anno).where((a) => a > 0).toSet();
    final annoDaiCorsi =
        anniDati.isEmpty ? 0 : anniDati.reduce((a, b) => a > b ? a : b);
    // La durata legale del corso comanda: su una triennale non compaiono mai
    // il 4° o il 5° anno, anche se il piano contiene insegnamenti fuori anno.
    var annoMassimo = durata > 0
        ? (annoDaiCorsi > 0 && annoDaiCorsi < durata ? annoDaiCorsi : durata)
        : annoDaiCorsi;
    if (annoMassimo <= 0) annoMassimo = 1;
    if (annoMassimo > 6) annoMassimo = 6;
    final anni = [for (var a = 1; a <= annoMassimo; a++) a];

    // Al primo caricamento il tab si posiziona sull'anno di corso corrente.
    if (!_annoInizializzato && tutte.isNotEmpty) {
      final annoCorso = dettaglio is Map
          ? int.tryParse((dettaglio['annoCorso'] ?? '').toString()) ?? 0
          : 0;
      if (annoCorso > 0 && annoCorso <= annoMassimo) _annoScelto = annoCorso;
      _annoInizializzato = true;
    }
    if (_annoScelto > annoMassimo) _annoScelto = annoMassimo;

    // Gli insegnamenti con anno oltre la durata legale confluiscono
    // nell'ultimo anno previsto, invece di generare tab inesistenti.
    final dellAnno = tutte
        .where((v) => _annoScelto == annoMassimo
            ? v.anno >= _annoScelto
            : v.anno == _annoScelto)
        .toList();
    final cfuAnno = dellAnno.fold<double>(0, (s, v) => s + v.cfu);
    final cfuFatti =
        dellAnno.where((v) => v.superata).fold<double>(0, (s, v) => s + v.cfu);
    final superati = dellAnno.where((v) => v.superata).length;
    final inCorso = dellAnno.length - superati;
    final pct = cfuAnno > 0 ? (cfuFatti / cfuAnno).clamp(0.0, 1.0) : 0.0;

    final now = DateTime.now();
    final inizio = now.month >= 9 ? now.year : now.year - 1;
    final aa = dettaglio is Map && dettaglio['aaIscrId'] != null
        ? '${dettaglio['aaIscrId']}/${((int.tryParse(dettaglio['aaIscrId'].toString()) ?? inizio) + 1) % 100}'
        : '$inizio/${((inizio + 1) % 100).toString().padLeft(2, '0')}';

    return StudentFrame(
      // Header fisso e solo il resto scorre sotto: stesso schema di
      // Libretto/Tasse, altrimenti l'header scompare scrollando e il
      // contenuto ci finisce sopra.
      bottomNavigationBar: const BottomNavBarComponent(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentHero(
            eyebrow: AppLocalizations.of(context).translate('academic_path_title'),
            title: AppLocalizations.of(context).translate('menu_course_plan'),
            bottomSpace: 40,
            // La freccia torna alla home (sezione raggiunta direttamente).
          ),

          // ------------- dock: anello CFU + metriche -------------
          StudentDock(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                StudentRing(
                  percent: pct.toDouble(),
                  value: cfuAnno.toInt().toString(),
                  label: AppLocalizations.of(context).translate('cfu_label'),
                  color: AppColors.primaryColor,
                  size: 92,
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$_annoScelto\u00b0 ${AppLocalizations.of(context).translate('academic_year_ordinal_suffix')}',
                        style: displayStyle(
                          size: 17,
                          weight: FontWeight.w700,
                          color: AppColors.primaryDarkColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(career['cdsDes'] ?? AppLocalizations.of(context).translate('home_degree_fallback'))} \u00b7 $aa',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _metrica('${dellAnno.length}',
                              AppLocalizations.of(context).translate('courses')),
                          const SizedBox(width: 16),
                          _metrica(
                              '$superati',
                              AppLocalizations.of(context)
                                  .translate('passed_count_label')),
                          const SizedBox(width: 16),
                          _metrica(
                              '$inCorso',
                              AppLocalizations.of(context)
                                  .translate('exam_pending_state')),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 140),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ------------- tab anno dinamiche 1..N -------------
                    StudentTabs(
                      items: [
                        for (final a in anni)
                          '$a\u00b0 ${AppLocalizations.of(context).translate('year_ordinal_suffix')}'
                      ],
                      selected: (_annoScelto - 1).clamp(0, anni.length - 1),
                      onChanged: (i) => setState(() => _annoScelto = anni[i]),
                    ),
                    const SizedBox(height: 20),

                    if (corsi == null && provider.courseLoadError != null)
                      StudentErrorState(
                        AppLocalizations.of(context)
                            .translate('course_plan_load_error'),
                        onRetry: _carica,
                      )
                    else if (corsi == null)
                      const SizedBox(height: 300, child: StudentLoading())
                    else if (dellAnno.isEmpty)
                      StudentEmpty(AppLocalizations.of(context)
                          .translate('no_courses_this_year'))
                    else
                      ..._sezioni(dellAnno),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Metrica del dock: numero serif + etichetta maiuscola.
  Widget _metrica(String numero, String etichetta) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            numero,
            style: displayStyle(
              size: 18,
              weight: FontWeight.w700,
              color: AppColors.primaryDarkColor,
              height: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            etichetta.toUpperCase(),
            style: TextStyle(
              fontSize: 8.5,
              letterSpacing: .8,
              fontWeight: FontWeight.w800,
              color: AppColors.inkFaint,
            ),
          ),
        ],
      );

  /// Sezioni per semestre (1, 2 e insegnamenti annuali).
  List<Widget> _sezioni(List<VoceCorso> voci) {
    final blocchi = <Widget>[];

    void aggiungi(String titolo, List<VoceCorso> items) {
      if (items.isEmpty) return;
      blocchi.add(_intestazione(titolo));
      for (final v in items) {
        blocchi.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _cardCorso(v),
        ));
      }
      blocchi.add(const SizedBox(height: 10));
    }

    aggiungi(AppLocalizations.of(context).translate('semester_1_label'),
        voci.where((v) => v.semestre == 1).toList());
    aggiungi(AppLocalizations.of(context).translate('semester_2_label'),
        voci.where((v) => v.semestre == 2).toList());

    final altri =
        voci.where((v) => v.semestre != 1 && v.semestre != 2).toList();
    // Se nessun corso ha il semestre, si evita l'intestazione inutile.
    if (altri.length == voci.length) {
      for (final v in altri) {
        blocchi.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _cardCorso(v),
        ));
      }
    } else {
      aggiungi(
          AppLocalizations.of(context).translate('annual_courses_label'),
          altri);
    }

    return blocchi;
  }

  /// Intestazione di sezione: testo maiuscolo grigio + linea orizzontale.
  Widget _intestazione(String titolo) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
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
              child:
                  Divider(height: 1, thickness: 1, color: AppColors.lineColor),
            ),
          ],
        ),
      );

  /// Card corso: quadrato CFU colorato, titolo serif, codice e chip di stato.
  Widget _cardCorso(VoceCorso v) {
    final superata = v.superata;
    final accento = superata ? kLodeGreen : AppColors.primaryColor;
    final chip = superata
        ? (v.voto != null
            ? (v.lode
                ? '30L \u00b7 ${AppLocalizations.of(context).translate('with_honors_short_label')}'
                : '${AppLocalizations.of(context).translate('course_passed_label')} \u00b7 ${v.voto!.toInt()}')
            : AppLocalizations.of(context).translate('course_passed_label'))
        : AppLocalizations.of(context).translate('course_attended_label');

    // Sfondo della card sempre neutro: la striscia laterale + il badge CFU +
    // il chip portano il colore di stato, cosi non "spariscono" fusi con uno
    // sfondo verde identico (come accadeva quando l'intera card diventava
    // verde pallido sugli esami superati).
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.canvasColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.lineColor),
        boxShadow: studentShadowSm,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: accento),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [accento, accento.withValues(alpha: .78)],
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            v.cfu.toInt().toString(),
                            style: displayStyle(
                              size: 18,
                              weight: FontWeight.w700,
                              color: Colors.white,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppLocalizations.of(context)
                                .translate('cfu_label'),
                            style: TextStyle(
                              fontSize: 7.5,
                              letterSpacing: .7,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v.nome,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: displayStyle(
                              size: 14.5,
                              weight: FontWeight.w700,
                              color: AppColors.inkColor,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (v.codice.isNotEmpty) ...[
                                Flexible(
                                  child: Text(
                                    v.codice,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.inkFaint,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: accento.withValues(alpha: .14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  chip,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: accento,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
