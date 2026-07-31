import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/controller/professor_controller.dart';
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
  final _controller = ProfessorController();
  bool _caricamento = true;
  bool _errore = false;

  /// Anno scelto dal docente per sfogliare le sessioni precedenti; null
  /// finché non si conosce l'aaId della sessione corrente (usato come punto
  /// di partenza), poi resta sotto il controllo dell'utente.
  int? _annoScelto;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carica();
    });
  }

  /// Carica corsi e sessione gestendo esplicitamente l'errore: prima, se
  /// l'API falliva, il dato restava `null` per sempre e la UI mostrava lo
  /// spinner all'infinito, indistinguibile da un vero "nessun corso".
  Future<void> _carica() async {
    setState(() {
      _caricamento = true;
      _errore = false;
    });
    final user = context.read<AuthProvider>().authenticatedUser?.user;
    if (user == null) return;
    await ProfessorUtils.professorSession(context, user);
    if (!mounted) return;
    final riuscito = await ProfessorUtils.allCourseProfessor(context, user);
    if (!mounted) return;
    final aaIdCaricato =
        int.tryParse(context.read<ProfessorDataProvider>().coursesAaId ?? '');
    setState(() {
      _caricamento = false;
      _errore = !riuscito;
      _annoScelto ??= aaIdCaricato;
    });
  }

  /// Sfoglia una sessione precedente/successiva a quella mostrata: chiama
  /// l'API direttamente con l'aaId scelto dal docente, senza il tentativo
  /// automatico "-1" pensato solo per il caricamento iniziale.
  Future<void> _cambiaAnno(int delta) async {
    final anno = _annoScelto;
    if (anno == null || _caricamento) return;
    final user = context.read<AuthProvider>().authenticatedUser?.user;
    if (user == null) return;
    final nuovoAnno = anno + delta;

    setState(() {
      _caricamento = true;
      _errore = false;
      _annoScelto = nuovoAnno;
    });
    try {
      final corsi = await _controller.fetchAllCourseProfessor(
          user, '$nuovoAnno', context);
      if (!mounted) return;
      context
          .read<ProfessorDataProvider>()
          .setAllCoursesProfessor(corsi, aaId: '$nuovoAnno');
      setState(() => _caricamento = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _caricamento = false;
        _errore = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfessorDataProvider>();
    final corsi = provider.allCourseProfessor;
    final session = provider.profSession;

    final cfuTotale = (corsi ?? const <CourseProfessorInfo>[])
        .fold<double>(0, (s, c) => s + (double.tryParse(c.cfu ?? '') ?? 0));

    final currentSessionLabel =
        AppLocalizations.of(context).translate('current_session_label');
    final eyebrow = session == null
        ? currentSessionLabel
        : '${session.semDes ?? ''} ${session.aaCurr ?? ''}'.trim();

    return StudentFrame(
      bottomNavigationBar: const ProfessorNavBarComponent(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentHero(
            eyebrow: eyebrow.isEmpty ? currentSessionLabel : eyebrow,
            title: AppLocalizations.of(context).translate('courses_prof_label'),
            bottomSpace: 32,
          ),
          StudentDock(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            child: Column(
              children: [
                if (_annoScelto != null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        _frecciaAnno(Icons.chevron_left_rounded,
                            onTap: () => _cambiaAnno(-1)),
                        Expanded(
                          child: Center(
                            child: Text(
                                '${AppLocalizations.of(context).translate('academic_year_short_prefix')} $_annoScelto/${_annoScelto! + 1}',
                                style: displayStyle(
                                    size: 13, weight: FontWeight.w700)),
                          ),
                        ),
                        _frecciaAnno(Icons.chevron_right_rounded,
                            onTap: () => _cambiaAnno(1)),
                      ],
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: AppColors.lineColor),
                ],
                StudentIdStrip(cells: [
                  [
                    AppLocalizations.of(context).translate('courses'),
                    '${corsi?.length ?? 0}'
                  ],
                  if (cfuTotale > 0)
                    [
                      AppLocalizations.of(context).translate('cfu_total_label'),
                      '${cfuTotale.toInt()}'
                    ],
                ]),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 130),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StudentSectionTitle(AppLocalizations.of(context)
                        .translate('your_courses_title')),
                    if (_caricamento)
                      const SizedBox(height: 280, child: StudentLoading())
                    else if (_errore)
                      StudentErrorState(
                        AppLocalizations.of(context)
                            .translate('error_loading_courses_retry'),
                        onRetry: _carica,
                      )
                    else if (corsi == null || corsi.isEmpty)
                      StudentEmpty(AppLocalizations.of(context)
                          .translate('no_courses_this_session'))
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

  Widget _frecciaAnno(IconData icon, {required VoidCallback onTap}) => InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _caricamento ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon,
              size: 22,
              color: _caricamento
                  ? AppColors.inkFaint
                  : AppColors.primaryDarkColor),
        ),
      );

  Widget _badge(CourseProfessorInfo c) {
    final cfuNumero = double.tryParse(c.cfu ?? '');
    if (cfuNumero != null) {
      return Container(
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
            Text(cfuNumero.toInt().toString(),
                style: displayStyle(
                    size: 14, weight: FontWeight.w700, color: Colors.white, height: 1)),
            Text(AppLocalizations.of(context).translate('cfu_label'),
                style: const TextStyle(
                    fontSize: 7, fontWeight: FontWeight.w700, color: Colors.white)),
          ],
        ),
      );
    }
    // Il CFU non è sempre disponibile dall'upstream ("N/A"): mostrare quella
    // stringa in un badge sembrerebbe un errore, meglio le iniziali del corso.
    final parole = (c.adDes ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final iniziali = parole.take(2).map((w) => w[0].toUpperCase()).join();
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryPaleColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(iniziali.isEmpty ? '—' : iniziali,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDarkColor)),
    );
  }

  Widget _corsoCard(CourseProfessorInfo c) {
    final meta = <String>[
      if ((c.cdsDes ?? '').isNotEmpty) c.cdsDes!,
      if ((c.semDes ?? '').isNotEmpty) c.semDes!,
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: StudentCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _badge(c),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.adDes ??
                          AppLocalizations.of(context)
                              .translate('course_fallback'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: displayStyle(
                          size: 13.5, weight: FontWeight.w600, height: 1.25)),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(meta.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkSoft)),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                size: 18, color: AppColors.inkFaint),
          ],
        ),
      ),
    );
  }
}
