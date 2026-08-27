import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/widget/professor_nav_bar.dart';
import 'package:appuniparthenope/widget/professor_shell.dart';
import 'package:appuniparthenope/widget/logout_dialog_confirm.dart';
import 'package:appuniparthenope/widget/settings_panel.dart';
import 'package:appuniparthenope/widget/student_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Pagina "Menu" dell'area docente: stesso identico contenuto del pannello
/// a comparsa che sostituisce (card profilo, voci, logout), servito come
/// schermata vera — stessa struttura di [StudentMenuPage].
class ProfessorMenuPage extends StatelessWidget {
  const ProfessorMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final pageContext = context;
    final loc = AppLocalizations.of(context);
    final auth = context.watch<AuthProvider>();
    final user = auth.authenticatedUser?.user;
    final fullName =
        toCamelCase('${user?.firstName ?? ''} ${user?.lastName ?? ''}'.trim());
    final docenteId = user?.docenteId?.toString() ?? user?.id?.toString() ?? '—';

    return StudentFrame(
      bottomNavigationBar: const ProfessorNavBarComponent(),
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            ProfessorNavBarComponent.barHeight +
                MediaQuery.paddingOf(context).bottom +
                30,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        loc.translate('nav_menu'),
                        style: displayStyle(size: 26, weight: FontWeight.w800),
                      ),
                    ),
                    const SettingsButton(),
                  ],
                ),
              ),
              StudentCard(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppColors.primaryPaleColor, width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primaryPaleColor,
                        backgroundImage:
                            studentProfileProvider(auth.profileImage),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fullName.isEmpty
                                ? loc.translate('professor_fallback')
                                : fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                displayStyle(size: 14, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${loc.translate('profid')} $docenteId',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.inkSoft,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _MenuLabel(loc.translate('menu_professor_section')),
              _MenuGroup(children: [
                _MenuEntry(Icons.person_outline_rounded,
                    loc.translate('menu_personal_profile'), () {
                  Navigator.pushNamedAndRemoveUntil(pageContext,
                      '/profileProfessor', ModalRoute.withName('/homeProfessor'));
                }),
                _MenuEntry(Icons.contact_page_outlined,
                    loc.translate('menu_professor_card'), () {
                  Navigator.pushNamedAndRemoveUntil(pageContext,
                      '/qrCodeProfessor', ModalRoute.withName('/homeProfessor'));
                }),
                _MenuEntry(
                    Icons.meeting_room_outlined, loc.translate('classroom_label'),
                    () {
                  if (apriTabProfessor(pageContext, '/auleProfessor')) return;
                  Navigator.pushNamedAndRemoveUntil(pageContext,
                      '/auleProfessor', ModalRoute.withName('/homeProfessor'));
                }),
                _MenuEntry(Icons.menu_book_outlined,
                    loc.translate('courses_prof_label'), () {
                  if (apriTabProfessor(pageContext, '/corsiProfessor')) return;
                  Navigator.pushNamedAndRemoveUntil(pageContext,
                      '/corsiProfessor', ModalRoute.withName('/homeProfessor'));
                }),
                _MenuEntry(
                    Icons.event_outlined, loc.translate('menu_prof_events'), () {
                  Navigator.pushNamedAndRemoveUntil(pageContext,
                      '/eventiProfessor', ModalRoute.withName('/homeProfessor'));
                }),
              ]),
              const SizedBox(height: 34),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.errorColor,
                    backgroundColor: kCoralPale,
                    side: BorderSide(
                        color: AppColors.errorColor.withValues(alpha: .18)),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => showDialog(
                    context: pageContext,
                    builder: (_) => const LogoutConfirmationDialog(),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 17),
                  label: Text(loc.translate('menu_logout'),
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuLabel extends StatelessWidget {
  final String text;
  const _MenuLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
            color: AppColors.inkFaint,
          ),
        ),
      );
}

class _MenuGroup extends StatelessWidget {
  final List<Widget> children;
  const _MenuGroup({required this.children});

  @override
  Widget build(BuildContext context) => StudentListCard(children: children);
}

class _MenuEntry extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _MenuEntry(this.icon, this.title, this.onTap);

  @override
  Widget build(BuildContext context) => StudentRow(
        onTap: onTap,
        leading: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primaryPaleColor,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 16, color: AppColors.primaryDarkColor),
        ),
        title: title,
        trailing: Icon(Icons.chevron_right_rounded,
            size: 17, color: AppColors.inkFaint),
      );
}
