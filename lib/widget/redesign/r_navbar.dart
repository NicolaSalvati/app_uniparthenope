import 'dart:ui';

import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';

import '../../theme/redesign_colors.dart';

enum RNavTab { home, appelli, libretto, tessera, menu }

/// Bottom nav bar "liquid glass" del redesign, fedele a `.navbar` /
/// `.navitem` nel mockup: pillola blurrata flottante con icona attiva
/// evidenziata da un badge a gradiente blu.
class RNavBar extends StatelessWidget {
  /// Voce attualmente attiva, oppure null se la schermata mostrata non
  /// corrisponde a nessuna delle 5 (es. Corsi, Tasse, Profilo): la barra
  /// resta comunque visibile per navigare altrove, senza evidenziare
  /// nulla.
  final RNavTab? current;
  final ValueChanged<RNavTab> onTap;

  const RNavBar({super.key, required this.current, required this.onTap});

  static const _items = [
    (tab: RNavTab.home, labelKey: 'nav_home', icon: Icons.home_rounded),
    (tab: RNavTab.appelli, labelKey: 'nav_exams', icon: Icons.event_note_rounded),
    (tab: RNavTab.libretto, labelKey: 'nav_transcript', icon: Icons.school_rounded),
    (tab: RNavTab.tessera, labelKey: 'nav_card', icon: Icons.badge_rounded),
    (tab: RNavTab.menu, labelKey: 'nav_menu', icon: Icons.menu_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        22 + MediaQuery.paddingOf(context).bottom * 0.3,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x47173F72),
                  blurRadius: 32,
                  offset: Offset(0, 12),
                  spreadRadius: -8,
                ),
              ],
            ),
            child: Row(
              children: [
                for (final item in _items)
                  Expanded(
                    child: _NavItem(
                      label: AppLocalizations.of(context)
                          .translate(item.labelKey),
                      icon: item.icon,
                      active: item.tab == current,
                      onTap: () => onTap(item.tab),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: active
                  ? LinearGradient(
                      begin: const Alignment(-0.6, -1),
                      end: const Alignment(0.6, 1),
                      colors: [RColors.azzurro, RColors.azzurroDeep],
                    )
                  : null,
              borderRadius: BorderRadius.circular(14),
              boxShadow: active
                  ? const [
                      BoxShadow(
                        color: Color(0x801B4D72),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                        spreadRadius: -2,
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              icon,
              size: 18,
              color: active ? Colors.white : RColors.inkSoft,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? RColors.azzurroDeep : RColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}
