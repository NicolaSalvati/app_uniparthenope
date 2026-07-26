import 'package:flutter/material.dart';

import '../app_localizations.dart';
import '../controller/auth_controller.dart';
import '../theme/redesign_colors.dart';
import '../theme/redesign_text.dart';
import 'redesign/hero_header.dart';

/// Schermata (non più un dialog) mostrata dopo il login quando lo
/// studente ha più carriere: fedele al mockup "Selettore Carriera".
class CustomCareerSelectionDialog extends StatelessWidget {
  final List<Map<String, dynamic>> careers;

  const CustomCareerSelectionDialog({super.key, required this.careers});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RColors.parchment,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RHeroHeader(
              eyebrow: 'Area studente',
              title: AppLocalizations.of(context).translate('select_career'),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final career in careers)
                    _CareerCard(
                      career: career,
                      onTap: () => Navigator.of(context).pop(
                        AuthController.buildCareerSelectionKey(career),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    "La carriera scelta sarà quella attiva per l'intera sessione.",
                    textAlign: TextAlign.center,
                    style: RText.sans(
                        size: 10.5, color: RColors.inkSoft, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CareerCard extends StatelessWidget {
  final Map<String, dynamic> career;
  final VoidCallback onTap;

  const _CareerCard({required this.career, required this.onTap});

  String _toCamelCase(String text) {
    return text.split(' ').map((word) {
      if (word.isNotEmpty) {
        return word[0].toUpperCase() + word.substring(1).toLowerCase();
      } else {
        return '';
      }
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final isActive = career['staStuDes'].toString() == 'Attivo';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: RColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RColors.line),
        boxShadow: RColors.shadow,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _toCamelCase((career['cdsDes'] ?? '').toString()),
                    style: RText.fraunces(size: 16, weight: FontWeight.w600),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: RColors.inkSoft, size: 18),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: RColors.azzurroPale,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.badge_outlined,
                          size: 14, color: RColors.azzurroDeep),
                      const SizedBox(width: 6),
                      Text(
                        '${AppLocalizations.of(context).translate('studentid')}: ${career['matricola']}',
                        style: RText.sans(
                            size: 11.5,
                            weight: FontWeight.w700,
                            color: RColors.azzurroDeep),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isActive ? RColors.sageSoft : RColors.coralSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    career['staStuDes'].toString(),
                    style: RText.sans(
                      size: 11,
                      weight: FontWeight.w700,
                      color: isActive ? RColors.sage : RColors.coral,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
