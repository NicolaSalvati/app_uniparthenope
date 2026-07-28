import 'dart:async';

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
import 'package:appuniparthenope/widget/bottom_nav_bar.dart';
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

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 13) return 'Buongiorno,';
    if (hour < 18) return 'Buon pomeriggio,';
    return 'Buonasera,';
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

    final passed = grades.where((e) => e.status.voto != null).toList();
    final cfu = stats?.cfuPar ??
        passed.fold<double>(0, (sum, e) => sum + (e.cfu ?? 0));
    final total = stats?.cfuTot ?? ((detail?['durataAnni'] == 2) ? 120 : 180);
    final pct = total > 0 ? (cfu / total).clamp(0.0, 1.0).toDouble() : 0.0;
    // Esami realmente superati e realmente mancanti: il totale arriva dal
    // piano di studi (allCourseStudent) e, se assente, dalle statistiche.
    final piano = exams.allCourseStudent ?? const <CourseInfo>[];
    final superati = passed.length;

    // Confronto per nome normalizzato tra piano di studi ed esami superati:
    // cosi' "da sostenere" contiene solo gli esami realmente mancanti.
    String chiave(String? valore) => (valore ?? '')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    final superatiKey = passed.map((e) => chiave(e.nome)).toSet();
    final daSostenere =
        piano.where((c) => !superatiKey.contains(chiave(c.nome))).length;
    final int totaleEsami = piano.isNotEmpty
        ? piano.length
        : (grades.isNotEmpty ? grades.length : superati);
    final mancanti = piano.isNotEmpty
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

    final name = '${user.firstName ?? ''} ${user.lastName ?? ''}'.trim();
    final aa = detail?['aaIscrId']?.toString() ?? '—';
    final anno = detail?['annoCorso']?.toString();

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------------- hero ----------------
            StudentHero(
              eyebrow: _greeting,
              title: name.isEmpty ? 'Studente' : name,
              back: false,
              height: 168,
              bottomSpace: 14,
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
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  border: Border.all(color: Colors.white.withValues(alpha: .2)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  (career['cdsDes'] ?? 'Corso di laurea').toString(),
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

            // ---------------- dock: id-strip ----------------
            StudentDock(
              child: StudentIdStrip(cells: [
                ['Matricola', (career['matricola'] ?? '—').toString()],
                ['Anno acc.', aa],
                ['Anno', anno == null ? '—' : '$anno°'],
              ]),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 130),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---------------- quick actions ----------------
                  Row(
                    children: [
                      Expanded(
                        child: StudentQuickAction(
                          icon: Icons.contact_page_outlined,
                          label: 'Tessera',
                          onTap: () =>
                              Navigator.pushNamed(context, '/qrCodePage'),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: StudentQuickAction(
                          icon: Icons.calendar_today_outlined,
                          label: 'Appelli',
                          onTap: () => Navigator.pushNamed(
                              context, '/listaAppelliStudent'),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: StudentQuickAction(
                          icon: Icons.attach_money_rounded,
                          label: 'Tasse',
                          green: true,
                          onTap: () =>
                              Navigator.pushNamed(context, '/feesStudent'),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: StudentQuickAction(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: 'Corsi',
                          onTap: () =>
                              Navigator.pushNamed(context, '/courseStudent'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ---------------- percorso accademico ----------------
                  StudentSectionTitle(
                    'Percorso accademico',
                    action: 'Libretto →',
                    onAction: () =>
                        Navigator.pushNamed(context, '/carrerStudent'),
                  ),
                  StudentCard(
                    padding: const EdgeInsets.all(17),
                    child: Row(
                      children: [
                        StudentRing(
                          percent: pct,
                          value: '${(pct * 100).round()}%',
                          label: 'CFU',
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
                                        size: 25, weight: FontWeight.w700),
                                  ),
                                  TextSpan(
                                    text: ' / ${total.toInt()} CFU',
                                    style: const TextStyle(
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
                                        color: AppColors.primaryPaleColor),
                                    FractionallySizedBox(
                                      widthFactor: pct,
                                      child: Container(
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(colors: [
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
                                  _legend(AppColors.greenColor,
                                      '$superati superati'),
                                  const SizedBox(width: 14),
                                  _legend(
                                    AppColors.primaryPaleColor,
                                    '$mancanti da sostenere',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ---------------- prossimo appello ----------------
                  StudentSectionTitle(
                    'Prossimo appello',
                    action: 'Tutti →',
                    onAction: () =>
                        Navigator.pushNamed(context, '/reservationStudent'),
                  ),
                  if (prossimi.isEmpty)
                    const StudentEmpty('Nessun appello prenotato')
                  else
                    _nextCard(prossimi.first),
                  const SizedBox(height: 20),

                  // ---------------- ultimi voti ----------------
                  StudentSectionTitle(
                    'Ultimi voti',
                    action: avg == null
                        ? null
                        : 'Media ${avg.trenta.toStringAsFixed(2).replaceAll('.', ',')}',
                  ),
                  if (passed.isEmpty)
                    const StudentEmpty('Il libretto verrà mostrato qui')
                  else
                    _ultimiVoti(passed, avg?.trenta),
                ],
              ),
            ),
          ],
        ),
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
            style: const TextStyle(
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
      'GEN', 'FEB', 'MAR', 'APR', 'MAG', 'GIU',
      'LUG', 'AGO', 'SET', 'OTT', 'NOV', 'DIC',
    ];
    final String day = data == null ? '—' : data.day.toString();
    final String month = data == null ? '' : mesi[data.month - 1];

    final bool haOra = data != null && (data.hour != 0 || data.minute != 0);
    final String ora = haOra
        ? '${data.hour.toString().padLeft(2, '0')}:'
            '${data.minute.toString().padLeft(2, '0')}'
        : '';
    final String tipo = _arabo((r.desApp ?? '').trim().isEmpty
        ? 'Appello'
        : r.desApp!.trim());
    // Se l'orario non arriva nella data, viene cercato nei campi testuali.
    final String oraTesto = ora.isNotEmpty
        ? ora
        : _orarioDaTesto('${r.note ?? ''} ${r.desApp ?? ''} '
            '${r.nomeAppello ?? ''} $raw');
    final String line1 =
        oraTesto.isEmpty ? tipo : '$tipo \u00b7 ore $oraTesto';

    final String docente =
        '${r.nomePres ?? ''} ${r.cognomePres ?? ''}'.trim();
    final String aula = (r.aulaDes ?? '').trim();
    final List<String> dettagli = [
      if (docente.isNotEmpty) 'Prof. $docente',
      if (aula.isNotEmpty) aula,
    ];
    const mesiLunghi = [
      'gennaio', 'febbraio', 'marzo', 'aprile', 'maggio', 'giugno',
      'luglio', 'agosto', 'settembre', 'ottobre', 'novembre', 'dicembre',
    ];
    final String line2 = dettagli.isNotEmpty
        ? dettagli.join(' · ')
        : data == null
            ? ''
            : '${data.day} ${mesiLunghi[data.month - 1]} ${data.year}';

    return StudentNextCard(
      eyebrow: [
        'Prenotato',
        if (oraTesto.isNotEmpty) 'ore $oraTesto',
        if (aula.isNotEmpty) 'aula $aula',
      ].join(' \u00b7 '),
      title: _arabo(r.nomeAppello ?? 'Appello'),
      day: day,
      month: month,
      line1: line1,
      line2: line2,
      action: 'Dettagli',
      onAction: () => Navigator.pushNamed(context, '/reservationStudent'),
    );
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
    final match = RegExp(r'\b([01]?\d|2[0-3])[:.]([0-5]\d)\b').firstMatch(testo);
    if (match == null) return '';
    final ore = match.group(1)!.padLeft(2, '0');
    return '$ore:${match.group(2)}';
  }

  /// Card "Ultimi voti": elenco sobrio con voto, insegnamento, data e CFU.
  Widget _ultimiVoti(List<ExamData> passed, double? media) {
    final ordinati = [...passed]..sort((a, b) {
        final da = DateTime.tryParse((a.status.data ?? '').toString());
        final db = DateTime.tryParse((b.status.data ?? '').toString());
        if (da == null || db == null) return 0;
        return db.compareTo(da);
      });
    final ultimi = ordinati.take(4).toList();
    final cfuTotali =
        ultimi.fold<double>(0, (s, e) => s + (e.cfu ?? 0)).toInt();

    return StudentCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      radius: 22,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MEDIA PONDERATA',
                      style: TextStyle(
                        fontSize: 9.5,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkFaint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      media == null
                          ? '\u2014'
                          : media.toStringAsFixed(2).replaceAll('.', ','),
                      style: displayStyle(size: 26, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StudentPill('${ultimi.length} esami recenti', green: true),
                  const SizedBox(height: 6),
                  Text(
                    '$cfuTotali CFU acquisiti',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: AppColors.lineColor),
          for (final e in ultimi) _rigaVoto(e),
        ],
      ),
    );
  }

  /// Riga della card "Ultimi voti".
  Widget _rigaVoto(ExamData e) {
    final lode = (e.status.lode ?? 0) >= 1;
    final voto = e.status.voto;
    final etichetta = lode ? '30L' : (voto?.toInt().toString() ?? 'OK');
    final eccellente = lode || (voto != null && voto >= 28);
    final data = DateTime.tryParse((e.status.data ?? '').toString());
    final dataTesto = data == null
        ? ''
        : '${data.day.toString().padLeft(2, '0')}/'
            '${data.month.toString().padLeft(2, '0')}/${data.year}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color:
                  eccellente ? AppColors.greenPale : AppColors.primaryPaleColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              etichetta,
              style: displayStyle(
                size: 15,
                weight: FontWeight.w700,
                color: eccellente
                    ? AppColors.greenColor
                    : AppColors.primaryDarkColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _arabo(e.nome ?? 'Insegnamento'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if (dataTesto.isNotEmpty) dataTesto,
                    if (e.cfu != null) '${e.cfu!.toInt()} CFU',
                  ].join(' \u00b7 '),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// `.chart` — barre con gradiente azzurro, verdi per i 30 / 30 e lode.
  // ignore: unused_element
  Widget _chart(List<ExamData> grades) => StudentCard(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: grades.map((e) {
            final lode = (e.status.lode ?? 0) >= 1;
            final voto = e.status.voto;
            final label = lode ? '30L' : (voto?.toInt().toString() ?? '—');
            final height = voto == null ? 26.0 : 34.0 + (voto / 30.0) * 46.0;
            final top = lode || (voto != null && voto >= 30);
            return Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: displayStyle(
                      size: 11,
                      weight: FontWeight.w700,
                      color: top ? AppColors.greenColor : AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: height,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: top
                            ? const [AppColors.greenColor, kGreenMid]
                            : const [
                                AppColors.primaryMidColor,
                                AppColors.primaryPaleColor,
                              ],
                      ),
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (e.nome ?? '').split(' ').take(2).join('\n'),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 8.5,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      );
}
