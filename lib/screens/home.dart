import 'dart:async';

import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/studentService/exam_data.dart';
import 'package:appuniparthenope/model/studentService/reservation_data.dart';
import 'package:appuniparthenope/model/studentService/student_course_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/bottom_nav_bar_provider.dart';
import 'package:appuniparthenope/provider/exam_provider.dart';
import 'package:appuniparthenope/utilityFunctions/auth_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/exam_utils_function.dart';
import 'package:appuniparthenope/utilityFunctions/student_utils_function.dart';
import 'package:appuniparthenope/screens/student/lista_appelli_page.dart';
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
import 'package:appuniparthenope/widget/student_shell.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Home fedele alla schermata "Home" del prototipo HTML:
/// hero con skyline + glow, dock con `.id-strip`, `.qa` a 4 colonne,
/// `.prog` con anello CFU, `.next-card` e grafico `.chart` degli ultimi voti.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    context.read<BottomNavBarProvider>().updateIndex(0);
    final auth = context.read<AuthProvider>().authenticatedUser;
    if (auth == null) return;
    final user = auth.user;
    await StudentUtils.anagrafeUser(context, user);
    if (!mounted) return;
    unawaited(AuthUtilsFunction.userImg(context));
    unawaited(StudentUtils.fetchDataAndUpdateStats(context, user));
    unawaited(StudentUtils.allCourseStudent(context, user));
    unawaited(StudentUtils.allReservationStudent(context, user));
    unawaited(StudentUtils.taxesStudent(context, user));
    // Appelli precaricati subito dopo l'autenticazione: il service li richiede
    // in parallelo a blocchi di 3 insegnamenti.
    unawaited(CheckExamUtils.allAppelliStudent(context, user));
  }

  String _greeting(BuildContext context) {
    final t = AppLocalizations.of(context);
    final hour = DateTime.now().hour;
    if (hour < 13) return t.translate('home_greeting_morning');
    if (hour < 18) return t.translate('home_greeting_afternoon');
    return t.translate('home_greeting_evening');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final exams = context.watch<ExamDataProvider>();
    final user = auth.authenticatedUser?.user;
    if (user == null) return const StudentFrame(child: StudentLoading());

    final career = auth.selectedCareer ?? const <String, dynamic>{};
    final detail = career['dettaglioTratto'] as Map<String, dynamic>?;
    final stats = exams.totalExamStudent;
    final avg = exams.weightedAverageStatsStudent;
    final grades = exams.allExamStudent ?? <ExamData>[];
    final reservations = exams.allReservationInfo ?? <ReservationInfo>[];

    // "Superato" e' l'esito 'S' dell'API, non semplicemente avere un voto:
    // le idoneita' sono superate ma non hanno un voto numerico. Filtrare
    // solo su voto != null le faceva contare come "da sostenere" pur
    // essendo gia' passate (bug segnalato: 11 esami fatti ma "7 superati").
    final tuttiSuperati = grades
        .where((e) => (e.status.esito ?? '').toUpperCase() == 'S')
        .toList();
    final cfu = stats?.cfuPar ??
        tuttiSuperati.fold<double>(0, (sum, e) => sum + (e.cfu ?? 0));
    final totaleGrezzo =
        stats?.cfuTot ?? ((detail?['durataAnni'] == 2) ? 120 : 180);
    // Fix: se i CFU ottenuti superano il totale dichiarato (dati non
    // ancora aggiornati sul lato Esse3), il totale sale ad allinearsi,
    // invece di mostrare una percentuale/frazione senza senso (es. "130 su
    // 108 CFU"). Così funzionava già prima.
    final total = cfu > totaleGrezzo ? cfu : totaleGrezzo;
    final pct = total > 0 ? (cfu / total).clamp(0.0, 1.0).toDouble() : 0.0;
    // Esami realmente superati e realmente mancanti: il totale arriva dal
    // piano di studi (allCourseStudent) e, se assente, dalle statistiche.
    final piano = exams.allCourseStudent ?? const <CourseInfo>[];
    final superati = tuttiSuperati.length;

    // Fix: su una carriera conclusa (laurea già conseguita) il confronto
    // per nome tra piano di studi ed esami superati può risultare
    // incompleto (equipollenze, piani cambiati nel tempo, ecc.) e segnare
    // esami "da sostenere" che in realtà non ci sono più: la carriera non
    // attiva non può avere nulla da sostenere, per definizione.
    final statoCareer = (career['staStuDes'] ?? '').toString().toLowerCase();
    final carrieraAttiva = statoCareer.isEmpty || statoCareer.contains('attiv');

    // Confronto per nome normalizzato tra piano di studi ed esami superati:
    // cosi' "da sostenere" contiene solo gli esami realmente mancanti.
    String chiave(String? valore) =>
        (valore ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final superatiKey = tuttiSuperati.map((e) => chiave(e.nome)).toSet();
    final daSostenere =
        piano.where((c) => !superatiKey.contains(chiave(c.nome))).length;
    final int totaleEsami = piano.isNotEmpty
        ? piano.length
        : (grades.isNotEmpty ? grades.length : superati);
    final mancanti = !carrieraAttiva
        ? 0
        : piano.isNotEmpty
            ? daSostenere
            : ((totaleEsami - superati) < 0 ? 0 : totaleEsami - superati);

    // Solo le prenotazioni future, ordinate dalla piu' vicina.
    final oggi = DateTime.now();
    final prossimi = reservations.where((r) {
      final d = parseStudentDate(r.dataEsa);
      return d == null ||
          !d.isBefore(DateTime(oggi.year, oggi.month, oggi.day));
    }).toList()
      ..sort((a, b) {
        final da = parseStudentDate(a.dataEsa);
        final db = parseStudentDate(b.dataEsa);
        if (da == null || db == null) return 0;
        return da.compareTo(db);
      });

    // L'API restituisce nome/cognome tutti maiuscoli (es. "CARMINE
    // COPPOLA"): toCamelCase li riporta a "Carmine Coppola", gestendo bene
    // anche i cognomi composti ("DE MARTINO" -> "De Martino").
    final name =
        toCamelCase('${user.firstName ?? ''} ${user.lastName ?? ''}'.trim());
    final aa = detail?['aaIscrId']?.toString() ?? '—';
    final anno = detail?['annoCorso']?.toString();

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      // L'header blu resta fisso: solo il resto scorre sotto di lui.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------------- hero ----------------
          StudentHero(
            eyebrow: _greeting(context),
            title: name.isEmpty
                ? AppLocalizations.of(context).translate('home_student_fallback')
                : name,
            back: false,
            height: 168,
            // Il dock bianco sotto (matricola/anno) risale di 24px sopra
            // l'header (StudentDock usa Transform.translate(0,-24)): con
            // meno spazio qui la pillola del corso ci finiva sotto.
            bottomSpace: 32,
            // Saluto, nome e foto risalgono: niente spazio morto in alto.
            titleGap: 0,
            topSpace: 0,
            // La foto non occupa spazio nel flusso: il saluto parte subito
            // sotto la status bar e la foto resta allineata al nome.
            trailing: SizedBox(
              width: 62,
              height: 0,
              child: OverflowBox(
                maxHeight: 200,
                alignment: Alignment.topCenter,
                child: Transform.translate(
                  offset: const Offset(0, 18),
                  child: StudentProfileAvatar(
                    image: auth.profileImage,
                    radius: 30,
                  ),
                ),
              ),
            ),
            // Margine a destra: senza, la pillola (senza larghezza propria)
            // si estende sotto la foto profilo che galleggia lì.
            child: Padding(
              padding: const EdgeInsets.only(right: 74),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  border: Border.all(color: Colors.white.withValues(alpha: .2)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  (career['cdsDes'] ??
                          AppLocalizations.of(context)
                              .translate('home_degree_fallback'))
                      .toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),

          // ---------------- dock: id-strip ----------------
          // Fisso insieme all'header: come la matricola/anno stava prima,
          // non deve scomparire scorrendo (l'utente lo vuole "bloccato").
          StudentDock(
            child: StudentIdStrip(cells: [
              [
                AppLocalizations.of(context).translate('home_id_label'),
                (career['matricola'] ?? '—').toString(),
              ],
              [
                AppLocalizations.of(context)
                    .translate('home_year_enrolled_label'),
                aa,
              ],
              [
                AppLocalizations.of(context).translate('home_year_label'),
                anno == null ? '—' : '$anno°',
              ],
            ]),
          ),

          Expanded(
            // Niente Clip.none qui: lasciava che il contenuto scrollato
            // (es. "Ultimi voti") dipingesse sopra l'header blu fisso
            // quando si scorreva verso l'alto oltre il bordo superiore
            // dello scroll — esattamente la sovrapposizione segnalata.
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 180),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ---------------- quick actions ----------------
                        Row(
                          children: [
                            Expanded(
                              child: StudentQuickAction(
                                icon: Icons.contact_page_outlined,
                                label: AppLocalizations.of(context)
                                    .translate('qa_card'),
                                // Tessera e Appelli sono tab della shell:
                                // si accende la tab, non si apre una copia
                                // della schermata sopra la Home.
                                onTap: () =>
                                    apriTabStudente(context, '/qrCodePage'),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: StudentQuickAction(
                                icon: Icons.calendar_today_outlined,
                                label: AppLocalizations.of(context)
                                    .translate('qa_exams'),
                                onTap: () => apriTabStudente(
                                    context, '/listaAppelliStudent'),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: StudentQuickAction(
                                icon: Icons.attach_money_rounded,
                                label: AppLocalizations.of(context)
                                    .translate('qa_fees'),
                                green: true,
                                onTap: () => Navigator.pushNamed(
                                    context, '/feesStudent'),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: StudentQuickAction(
                                icon: Icons.chat_bubble_outline_rounded,
                                label: AppLocalizations.of(context)
                                    .translate('qa_courses'),
                                onTap: () => Navigator.pushNamed(
                                    context, '/courseStudent'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // ---------------- prossimo appello ----------------
                        StudentSectionTitle(
                          AppLocalizations.of(context)
                              .translate('next_exam_title'),
                          action:
                              AppLocalizations.of(context).translate('action_all'),
                          onAction: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ListaAppelliPage(
                                  filtroIniziale: FiltroAppelli.prenotati),
                            ),
                          ),
                        ),
                        if (prossimi.isEmpty)
                          StudentEmpty(AppLocalizations.of(context)
                              .translate('empty_no_booked_exam'))
                        else
                          _nextCard(prossimi.first),
                        const SizedBox(height: 20),

                        // ---------------- percorso accademico ----------------
                        StudentSectionTitle(
                          AppLocalizations.of(context)
                              .translate('academic_path_title'),
                          action: AppLocalizations.of(context)
                              .translate('action_transcript'),
                          onAction: () =>
                              apriTabStudente(context, '/carrerStudent'),
                        ),
                        StudentCard(
                          padding: const EdgeInsets.all(17),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Row(
                            children: [
                              StudentRing(
                                percent: pct,
                                value: '${(pct * 100).round()}%',
                                label: AppLocalizations.of(context)
                                    .translate('cfu_label'),
                                size: 86,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text.rich(
                                      TextSpan(children: [
                                        TextSpan(
                                          text: '${cfu.toInt()}',
                                          style: displayStyle(
                                              size: 25,
                                              weight: FontWeight.w700),
                                        ),
                                        TextSpan(
                                          text: ' / ${total.toInt()} '
                                              '${AppLocalizations.of(context).translate('cfu_label')}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.inkSoft,
                                          ),
                                        ),
                                      ]),
                                    ),
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: Stack(
                                        children: [
                                          Container(
                                              height: 8,
                                              color:
                                                  AppColors.primaryPaleColor),
                                          FractionallySizedBox(
                                            widthFactor: pct,
                                            child: Container(
                                              height: 8,
                                              decoration: BoxDecoration(
                                                gradient:
                                                    LinearGradient(colors: [
                                                  AppColors.primaryColor,
                                                  AppColors.greenColor,
                                                ]),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 9),
                                    Row(
                                      children: [
                                        _legend(
                                          AppColors.greenColor,
                                          '$superati '
                                          '${AppLocalizations.of(context).translate('passed_suffix')}',
                                        ),
                                        const SizedBox(width: 14),
                                        _legend(
                                          AppColors.primaryPaleColor,
                                          '$mancanti '
                                          '${AppLocalizations.of(context).translate('remaining_suffix')}',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // Media ponderata fusa in questa stessa card
                          // (invece di una sezione "Ultimi voti" a parte):
                          // fanno riferimento allo stesso libretto, tenerle
                          // separate era una duplicazione, non due dati
                          // diversi.
                          if (avg != null) ...[
                            const SizedBox(height: 16),
                            Divider(
                                height: 1,
                                thickness: 1,
                                color: AppColors.lineColor),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _statoMini(
                                    AppLocalizations.of(context)
                                        .translate('weighted_average_label'),
                                    '${_formatMedia(avg.trenta)}/30',
                                  ),
                                ),
                                if (avg.centodieci > 0) ...[
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _statoMini(
                                      AppLocalizations.of(context)
                                          .translate('estimated_grade_label'),
                                      '${avg.centodieci.round()}/110',
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                            ],
                          ),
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
    );
  }

  Widget _legend(Color color, String text) => Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      );

  /// Card del prossimo appello prenotato: interpreta la data restituita dalle
  /// API e mostra tipo di prova, orario, docente e aula.
  Widget _nextCard(ReservationInfo r) {
    final raw = (r.dataEsa ?? '').toString();
    DateTime? data = DateTime.tryParse(raw);
    if (data == null && raw.contains('/')) {
      final parti = raw.split(RegExp(r'[/ :]'));
      if (parti.length >= 3) {
        final giorno = int.tryParse(parti[0]);
        final mese = int.tryParse(parti[1]);
        final anno = int.tryParse(parti[2]);
        if (giorno != null && mese != null && anno != null) {
          data = DateTime(anno < 100 ? 2000 + anno : anno, mese, giorno);
        }
      }
    }

    const mesi = [
      'GEN',
      'FEB',
      'MAR',
      'APR',
      'MAG',
      'GIU',
      'LUG',
      'AGO',
      'SET',
      'OTT',
      'NOV',
      'DIC',
    ];
    final String day = data == null ? '—' : data.day.toString();
    final String month = data == null ? '' : mesi[data.month - 1];

    final bool haOra = data != null && (data.hour != 0 || data.minute != 0);
    final String ora = haOra
        ? '${data.hour.toString().padLeft(2, '0')}:'
            '${data.minute.toString().padLeft(2, '0')}'
        : '';
    final String appelloFallback =
        AppLocalizations.of(context).translate('exam_fallback');
    final String tipo = _arabo(
        (r.desApp ?? '').trim().isEmpty ? appelloFallback : r.desApp!.trim());
    // Se l'orario non arriva nella data, viene cercato nei campi testuali.
    final String oraTesto = ora.isNotEmpty
        ? ora
        : _orarioDaTesto('${r.note ?? ''} ${r.desApp ?? ''} '
            '${r.nomeAppello ?? ''} $raw');
    final String oraLabel = AppLocalizations.of(context).translate('at_time_prefix');
    final String line1 =
        oraTesto.isEmpty ? tipo : '$tipo \u00b7 $oraLabel $oraTesto';

    final String docente = '${r.nomePres ?? ''} ${r.cognomePres ?? ''}'.trim();
    final String aula = (r.aulaDes ?? '').trim();
    final List<String> dettagli = [
      if (docente.isNotEmpty) 'Prof. $docente',
      if (aula.isNotEmpty) aula,
    ];
    const mesiLunghi = [
      'gennaio',
      'febbraio',
      'marzo',
      'aprile',
      'maggio',
      'giugno',
      'luglio',
      'agosto',
      'settembre',
      'ottobre',
      'novembre',
      'dicembre',
    ];
    final String line2 = dettagli.isNotEmpty
        ? dettagli.join(' · ')
        : data == null
            ? ''
            : '${data.day} ${mesiLunghi[data.month - 1]} ${data.year}';

    final loc = AppLocalizations.of(context);
    return StudentNextCard(
      eyebrow: [
        loc.translate('booked_status'),
        if (oraTesto.isNotEmpty) '${loc.translate('at_time_prefix')} $oraTesto',
        if (aula.isNotEmpty) '${loc.translate('room_label')} $aula',
      ].join(' \u00b7 '),
      title: _arabo(r.nomeAppello ?? appelloFallback),
      day: day,
      month: month,
      line1: line1,
      line2: line2,
      action: loc.translate('details_action'),
      // Porta alla bacheca appelli, scheda "Prenotati" — non alla vecchia
      // pagina dedicata alle prenotazioni.
      onAction: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const ListaAppelliPage(filtroIniziale: FiltroAppelli.prenotati),
        ),
      ),
    );
  }

  /// Formatta una media voti senza farla sembrare un prezzo: interi come
  /// "30" invece di "30,00", decimali solo quando servono ("27,5").
  String _formatMedia(double v) {
    final arrotondata = (v * 100).round() / 100;
    if (arrotondata == arrotondata.roundToDouble()) {
      return arrotondata.toInt().toString();
    }
    var testo = arrotondata.toStringAsFixed(2).replaceAll('.', ',');
    if (testo.endsWith('0')) testo = testo.substring(0, testo.length - 1);
    return testo;
  }

  /// Converte i numeri romani (I..V) usati dalle API in cifre arabe.
  String _arabo(String testo) {
    const mappa = {'I': '1', 'II': '2', 'III': '3', 'IV': '4', 'V': '5'};
    return testo.replaceAllMapped(
      RegExp(r'\b(III|II|IV|V|I)\b'),
      (m) => mappa[m.group(0)] ?? m.group(0)!,
    );
  }

  /// Estrae un orario `HH:mm` da un testo libero (note, descrizione, data).
  String _orarioDaTesto(String testo) {
    final match =
        RegExp(r'\b([01]?\d|2[0-3])[:.]([0-5]\d)\b').firstMatch(testo);
    if (match == null) return '';
    final ore = match.group(1)!.padLeft(2, '0');
    return '$ore:${match.group(2)}';
  }

  /// Mini-statistica (etichetta + valore) usata nella card "Percorso
  /// accademico" per la media ponderata / voto stimato.
  Widget _statoMini(String etichetta, String valore) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primaryPaleColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etichetta.toUpperCase(),
                style: TextStyle(
                    fontSize: 9,
                    letterSpacing: .8,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkSoft)),
            const SizedBox(height: 3),
            Text(valore,
                style: displayStyle(size: 15, weight: FontWeight.w700)),
          ],
        ),
      );
}

