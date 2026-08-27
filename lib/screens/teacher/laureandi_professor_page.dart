import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/service/api_professor_theses_service.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Tesi di laurea/dottorato assegnate al docente (relatore, correlatore,
/// tutor), lette da `/v3/professors/me/theses`. Sola lettura: ESSE3 non
/// espone da qui nessuna azione di scrittura sulle tesi.
class LaureandiProfessorPage extends StatefulWidget {
  const LaureandiProfessorPage({super.key});

  @override
  State<LaureandiProfessorPage> createState() => _LaureandiProfessorPageState();
}

class _LaureandiProfessorPageState extends State<LaureandiProfessorPage> {
  final _service = ProfessorThesesService();
  List<Map<String, dynamic>> _tesi = [];
  bool _caricamento = true;
  String? _errore;

  String? get _userId =>
      context.read<AuthProvider>().authenticatedUser?.user.userId;
  String? get _password => context.read<AuthProvider>().password;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carica();
    });
  }

  Future<void> _carica() async {
    final userId = _userId;
    final password = _password;
    if (userId == null || password == null) {
      setState(() {
        _caricamento = false;
        _errore =
            AppLocalizations.of(context).translate('login_again_message');
      });
      return;
    }
    setState(() {
      _caricamento = true;
      _errore = null;
    });
    final result = await _service.list(userId: userId, password: password);
    if (!mounted) return;
    setState(() {
      _caricamento = false;
      if (result.isSuccess) {
        _tesi = result.data!;
      } else {
        _errore = result.errorMessage;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final perCorso = <String, List<Map<String, dynamic>>>{};
    for (final t in _tesi) {
      final corso = (t['corso'] as Map<String, dynamic>?) ?? {};
      final chiave = (corso['des'] as String?) ??
          (corso['cod'] as String?) ??
          AppLocalizations.of(context).translate('course_generic_fallback');
      perCorso.putIfAbsent(chiave, () => []).add(t);
    }
    final approvate = _tesi.where((t) => t['statoTesi'] == 'Approvata').length;

    return StudentFrame(
      bottomNavigationBar: const ProfessorNavBarComponent(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StudentHero(
            eyebrow:
                AppLocalizations.of(context).translate('teacher_services_label'),
            title: AppLocalizations.of(context)
                .translate('assigned_graduates_title'),
            bottomSpace: 32,
          ),
          if (_tesi.isNotEmpty)
            StudentDock(
              child: StudentIdStrip(cells: [
                [
                  AppLocalizations.of(context).translate('theses_label'),
                  '${_tesi.length}'
                ],
                [
                  AppLocalizations.of(context).translate('approved_label'),
                  '$approvate'
                ],
                [
                  AppLocalizations.of(context).translate('courses'),
                  '${perCorso.length}'
                ],
              ]),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _carica,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 140),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_caricamento)
                        const SizedBox(height: 240, child: StudentLoading())
                      else if (_errore != null)
                        StudentErrorState(_errore!, onRetry: _carica)
                      else if (_tesi.isEmpty)
                        StudentEmpty(
                            AppLocalizations.of(context)
                                .translate('no_theses_assigned'),
                            icon: Icons.school_outlined)
                      else
                        for (final entry in perCorso.entries) ...[
                          StudentSectionTitle(entry.key),
                          for (final t in entry.value) _tesiCard(t),
                          const SizedBox(height: 8),
                        ],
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

  Widget _tesiCard(Map<String, dynamic> t) {
    final stato = t['statoTesi'] as String? ??
        AppLocalizations.of(context).translate('unknown_status_fallback');
    final approvata = stato.toLowerCase().contains('approvat');
    final nominativo = t['nominativo'] as String? ?? '';
    final iniziali = nominativo
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: StudentCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primaryPaleColor,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(iniziali.isEmpty ? '—' : iniziali,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDarkColor)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(toCamelCase(nominativo),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: displayStyle(size: 13, weight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 6),
                      StudentPill(stato, green: approvata),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                      '${t['matricola'] ?? ''} · ${t['ruoloDocente'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft)),
                  if (t['sessioneLaurea'] != null) ...[
                    const SizedBox(height: 4),
                    Text('${t['sessioneLaurea']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10.5, color: AppColors.inkFaint)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
