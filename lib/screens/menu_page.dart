import 'package:flutter/material.dart';

import '../app_localizations.dart';
import '../app_routes.dart';
import '../theme/redesign_colors.dart';
import '../theme/redesign_text.dart';
import '../widget/logout_dialog_confirm.dart';
import '../widget/redesign/hero_header.dart';
import '../widget/redesign/r_nav_router.dart';
import '../widget/redesign/r_navbar.dart';

/// Menu principale del redesign: pagina intera (non più un bottom sheet),
/// raggiunge tutte le sezioni non presenti nella nav bar principale.
class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RColors.parchment,
      extendBody: true,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RHeroHeader(
                eyebrow: AppLocalizations.of(context)
                    .translate('menu_eyebrow_student_area'),
                title: AppLocalizations.of(context).translate('menu')),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionLabel(AppLocalizations.of(context)
                      .translate('menu_section_your_path')),
                  _MenuItem(
                    icon: Icons.menu_book_rounded,
                    label: AppLocalizations.of(context)
                        .translate('menu_course_plan'),
                    subtitle: AppLocalizations.of(context)
                        .translate('menu_course_plan_subtitle'),
                    onTap: () => Navigator.pushNamed(
                        context, AppRoutes.courseStudent),
                  ),
                  _MenuItem(
                    icon: Icons.receipt_long_rounded,
                    label: AppLocalizations.of(context).translate('fees'),
                    subtitle: AppLocalizations.of(context)
                        .translate('fees_subtitle_payments_deadlines'),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.feesStudent),
                  ),
                  const SizedBox(height: 22),
                  _SectionLabel(AppLocalizations.of(context)
                      .translate('account_section_label')),
                  _MenuItem(
                    icon: Icons.person_outline_rounded,
                    label: AppLocalizations.of(context)
                        .translate('menu_personal_profile'),
                    subtitle: AppLocalizations.of(context)
                        .translate('personal_profile_subtitle'),
                    onTap: () => Navigator.pushNamed(
                        context, AppRoutes.profileStudent),
                  ),
                  _MenuItem(
                    icon: Icons.apartment_outlined,
                    label: AppLocalizations.of(context)
                        .translate('menu_campus_services'),
                    subtitle: AppLocalizations.of(context)
                        .translate('campus_services_subtitle'),
                    onTap: () => Navigator.pushNamed(
                        context, AppRoutes.campusServices),
                  ),
                  _MenuItem(
                    icon: Icons.info_outline_rounded,
                    label:
                        AppLocalizations.of(context).translate('info_app'),
                    subtitle: AppLocalizations.of(context)
                        .translate('info_app_subtitle'),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.infoAppPage),
                  ),
                  const SizedBox(height: 22),
                  _MenuItem(
                    icon: Icons.logout_rounded,
                    label:
                        AppLocalizations.of(context).translate('menu_logout'),
                    subtitle: AppLocalizations.of(context)
                        .translate('logout_subtitle'),
                    danger: true,
                    onTap: () => showDialog(
                      context: context,
                      builder: (_) => const LogoutConfirmationDialog(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: RNavBar(
        current: RNavTab.menu,
        onTap: (tab) => handleRNavTap(context, RNavTab.menu, tab),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        label.toUpperCase(),
        style: RText.sans(
            size: 10.5,
            weight: FontWeight.w700,
            color: RColors.gold,
            letterSpacing: 1.1),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = danger ? RColors.coral : RColors.azzurroDeep;
    final accentBg = danger ? RColors.coralSoft : RColors.azzurroPale;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: RColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: danger ? RColors.coralSoft : RColors.line),
          boxShadow: RColors.shadow,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accentBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: RText.fraunces(
                          size: 14,
                          weight: FontWeight.w600,
                          color: danger ? RColors.coral : RColors.ink)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: RText.sans(size: 11, color: RColors.inkSoft)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                size: 18, color: danger ? RColors.coral : RColors.inkSoft),
          ],
        ),
      ),
    );
  }
}
