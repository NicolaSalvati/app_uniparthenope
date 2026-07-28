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

  const VoceLibretto({
    required this.nome,
    required this.cfu,
    required this.anno,
    required this.voto,
    required this.lode,
    required this.idoneita,
    required this.data,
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

  /// Chiave usata per riconoscere lo stesso insegnamento nelle due sorgenti.
  String _chiave(String? codice, String? nome) {
    final c = (codice ?? '').trim();
    return c.isNotEmpty ? c.toUpperCase() : (nome ?? '').trim().toLowerCase();
  }

  /// Unisce la lista esami (`/students/myExams`) con il piano di studi e con lo
  /// stato dei singoli corsi (`/students/checkExams`), cosi il libretto mostra
  /// tutti gli insegnamenti gia' sostenuti, anche quelli senza voto numerico.
  List<VoceLibretto> _voci(
    List<ExamData> esami,
    List<CourseInfo> corsi,
    Map<String, StatusCourse> stati,
  ) {
    final voci = <String, VoceLibretto>{};

    for (final e in esami) {
      final esito = (e.status.esito ?? '').toUpperCase();
      voci[_chiave(e.codice, e.nome)] = VoceLibretto(
        nome: e.nome ?? 'Esame',
        cfu: (e.cfu ?? 0).toDouble(),
        anno: e.annoId ?? 1,
        voto: e.status.voto,
        lode: (e.status.lode ?? 0) >= 1,
        idoneita: e.status.voto == null &&
            (esito.contains('ID') || esito.contains('IDO')),
        data: e.status.data ?? '',
      );
    }

    for (final c in corsi) {
      final codice = c.codice.trim();
      final stato = stati[codice.isEmpty ? 'ad:${c.adId}' : codice];
      final superatoDaPiano = stato != null &&
          (stato.voto != null ||
              stato.stato.toLowerCase().contains('super') ||
              stato.tipo.toLowerCase().contains('ido'));
      final chiave = _chiave(c.codice, c.nome);
      final esistente = voci[chiave];

      if (esistente == null) {
        voci[chiave] = VoceLibretto(
          nome: c.nome,
          cfu: c.cfu,
          anno: c.annoId,
          voto: stato?.voto,
          lode: (stato?.lode ?? 0) >= 1,
          idoneita: superatoDaPiano && stato?.voto == null,
          data: stato?.data ?? '',
        );
      } else if (!esistente.sostenuto && superatoDaPiano) {
        voci[chiave] = VoceLibretto(
          nome: esistente.nome,
          cfu: esistente.cfu == 0 ? c.cfu : esistente.cfu,
          anno: esistente.anno,
          voto: stato?.voto,
          lode: (stato?.lode ?? 0) >= 1,
          idoneita: stato?.voto == null,
          data: stato?.data ?? '',
        );
      }
    }

    final lista = voci.values.toList()
      ..sort((a, b) {
        if (a.sostenuto != b.sostenuto) return a.sostenuto ? -1 : 1;
        return a.anno.compareTo(b.anno);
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

    final sostenute = tutte.where((v) => v.sostenuto).length;
    final cfuPar = (stats?.cfuPar ?? 0).toDouble();
    final cfuTot = (stats?.cfuTot ?? 0).toDouble();
    final pct = cfuTot > 0 ? (cfuPar / cfuTot).clamp(0.0, 1.0).toDouble() : 0.0;

    return StudentFrame(
      bottomNavigationBar: const BottomNavBarComponent(),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StudentHero(
              eyebrow: (career['cdsDes'] ?? 'Percorso di studi').toString(),
              title: 'Libretto',
              bottomSpace: 32,
            ),
            StudentDock(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  StudentRing(
                    percent: pct,
                    value: cfuPar.toInt().toString(),
                    label: '/${cfuTot.toInt()} cfu',
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      children: [
                        StudentKv(
                            'Media ponderata',
                            avg == null
                                ? '\u2014'
                                : avg.trenta
                                    .toStringAsFixed(2)
                                    .replaceAll('.', ','),
                            suffix: '/30'),
                        StudentKv(
                            'Voto di laurea stimato',
                            avg == null
                                ? '\u2014'
                                : avg.centodieci.toStringAsFixed(0),
                            suffix: '/110'),
                        StudentKv(
                          'Esami sostenuti',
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 130),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StudentTabs(
                    items: [
                      for (final a in anni) '$a\u00b0 anno',
                      'Tutti',
                    ],
                    selected: _annoScelto == 0 ? anni.length : _annoScelto - 1,
                    onChanged: (i) => setState(
                        () => _annoScelto = i == anni.length ? 0 : i + 1),
                  ),
                  const SizedBox(height: 14),
                  if (esami == null)
                    const SizedBox(height: 280, child: StudentLoading())
                  else if (mostrate.isEmpty)
                    const StudentEmpty('Nessun esame per questo anno')
                  else
                    StudentListCard(
                      children: mostrate.map(_riga).toList(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Riga dell'elenco: badge del voto, insegnamento, data ed esito, CFU.
  Widget _riga(VoceLibretto v) {
    // Tutti gli esami sostenuti sono mostrati: quando l'API non restituisce il
    // voto (idoneita', esiti SU/OK/RI) al posto del numero compare "OK".
    final Widget badge = v.lode
        ? const StudentBadge('30L', background: Color(0xFF22543D), fontSize: 11)
        : v.voto != null
            ? StudentBadge.grade(v.voto)
            : StudentBadge.idoneita();

    final String sottotitolo = v.voto != null
        ? '${v.data} \u00b7 ${v.lode ? 'Con lode' : 'Superato'}'
        : v.idoneita
            ? '${v.data} \u00b7 Idoneita\u0300'
            : v.data.isNotEmpty
                ? '${v.data} \u00b7 Superato'
                : 'Superato \u00b7 senza voto';

    return StudentRow(
      leading: badge,
      title: v.nome,
      subtitle: sottotitolo.trim(),
      trailing: Text(
        '${v.cfu.toInt()} CFU',
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppColors.inkSoft,
        ),
      ),
    );
  }
}
