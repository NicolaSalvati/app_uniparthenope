import 'package:flutter/material.dart';

import '../../app_routes.dart';
import '../../theme/redesign_colors.dart';
import '../../theme/redesign_text.dart';
import '../logout_dialog_confirm.dart';

/// Bottom sheet "Menu" del redesign, aperta dall'ultima voce della nav bar.
Future<void> showRMenuSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => const _RMenuSheet(),
  );
}

class _RMenuSheet extends StatelessWidget {
  const _RMenuSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
        decoration: const BoxDecoration(
          color: RColors.parchment,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: RColors.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: RColors.azzurroPale,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.menu_rounded,
                      size: 17, color: RColors.azzurroDeep),
                ),
                const SizedBox(width: 12),
                Text('Menu', style: RText.fraunces(size: 19)),
              ],
            ),
            const SizedBox(height: 18),
            _MenuItem(
              icon: Icons.badge_outlined,
              label: 'Student Card',
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.qrCodePage);
              },
            ),
            _MenuItem(
              icon: Icons.event_note_outlined,
              label: 'Prenotazioni',
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.listaAppelliStudent);
              },
            ),
            _MenuItem(
              icon: Icons.apartment_outlined,
              label: 'Sedi e Servizi',
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.universityServices);
              },
            ),
            _MenuItem(
              icon: Icons.info_outline_rounded,
              label: 'Informazioni App',
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.infoAppPage);
              },
            ),
            const SizedBox(height: 6),
            _MenuItem(
              icon: Icons.logout_rounded,
              label: 'Esci',
              danger: true,
              onTap: () {
                Navigator.pop(context);
                showDialog(
                  context: context,
                  builder: (_) => const LogoutConfirmationDialog(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  const _MenuItem({
    required this.icon,
    required this.label,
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
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: accentBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 17, color: accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: RText.sans(
                  size: 13.5,
                  weight: FontWeight.w600,
                  color: danger ? RColors.coral : RColors.ink,
                ),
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
