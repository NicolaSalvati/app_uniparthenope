import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/model/teacherService/course_professor_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/professor_provider.dart';
import 'package:appuniparthenope/utilityFunctions/professor_utils_function.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// "I miei corsi": dock con i totali (corsi/CFU) ed elenco degli
/// insegnamenti del docente per la sessione corrente.
class CorsiProfessorPage extends StatefulWidget {
  const CorsiProfessorPage({super.key});

  @override
  State<CorsiProfessorPage> createState() => _CorsiProfessorPageState();
}

class _CorsiProfessorPageState extends State<CorsiProfessorPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().authenticatedUser?.user;
      if (user == null) return;
      ProfessorUtils.professorSession(context, user);
      ProfessorUtils.allCourseProfessor(context, user);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfessorDataProvider>();
    final corsi = provider.allCourseProfessor;
    final session = provider.profSession;

    final cfuTotale = (corsi ?? const <CourseProfessorInfo>[])
        .fold<double>(0, (s, c) => s + (double.tryParse(c.cfu ?? '') ?? 0));

    final eyebrow = session == null
        ? 'Sessione corrente'
        : '${session.semDes ?? ''} ${session.aaCurr ?? ''}'.trim();

    return StudentFrame(
      bottomNavigationBar: const ProfessorNavBarComponent(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentHero(
            eyebrow: eyebrow.isEmpty ? 'Sessione corrente' : eyebrow,
            title: 'I miei corsi',
            bottomSpace: 32,
          ),
          StudentDock(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                _cella('${corsi?.length ?? 0}', 'Corsi'),
                _divisore(),
                _cella('${cfuTotale.toInt()}', 'CFU tot.'),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 130),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (corsi == null)
                      const SizedBox(height: 280, child: StudentLoading())
                    else if (corsi.isEmpty)
                      const StudentEmpty('Nessun corso per questa sessione')
                    else
                      for (final c in corsi) _corsoCard(c),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divisore() => Container(
        width: 1,
        height: 30,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        color: AppColors.lineColor,
      );

  Widget _cella(String valore, String etichetta) => Expanded(
        child: Column(
          children: [
            Text(valore,
                style: displayStyle(
                    size: 20,
                    weight: FontWeight.w700,
                    color: AppColors.primaryDarkColor)),
            const SizedBox(height: 3),
            Text(etichetta.toUpperCase(),
                style: const TextStyle(
                    fontSize: 9.5,
                    letterSpacing: .5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkSoft)),
          ],
        ),
      );

  Widget _corsoCard(CourseProfessorInfo c) {
    final cfu = c.cfu ?? '—';
    final meta = <String>[
      if ((c.cdsDes ?? '').isNotEmpty) c.cdsDes!,
      if ((c.semDes ?? '').isNotEmpty) c.semDes!,
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lineColor),
        boxShadow: studentShadowSm,
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryDarkColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(cfu,
                    style: displayStyle(
                        size: 14,
                        weight: FontWeight.w700,
                        color: Colors.white,
                        height: 1)),
                const Text('CFU',
                    style: TextStyle(
                        fontSize: 7,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.adDes ?? 'Insegnamento',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: displayStyle(
                        size: 13.5, weight: FontWeight.w600, height: 1.25)),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(meta.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft)),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              size: 18, color: AppColors.inkFaint),
        ],
      ),
    );
  }
}
