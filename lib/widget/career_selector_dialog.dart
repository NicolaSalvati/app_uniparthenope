import 'package:flutter/material.dart';

import '../app_localizations.dart';
import '../controller/auth_controller.dart';
import '../theme/redesign_colors.dart';
import '../theme/redesign_text.dart';

/// Selettore carriera mostrato dopo il login quando lo studente ha più
/// carriere. Resta un dialog (non una schermata separata): il mockup la
/// mostra come frame a sé, ma trasformarla in una route a parte avrebbe
/// richiesto toccare il flusso di autenticazione oltre lo scope estetico
/// di questa passata — qui riprende solo lo stile del redesign.
class CustomCareerSelectionDialog extends StatelessWidget {
  final List<Map<String, dynamic>> careers;

  const CustomCareerSelectionDialog({super.key, required this.careers});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: RColors.parchment,
          borderRadius: BorderRadius.circular(28),
          boxShadow: RColors.shadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
              decoration: const BoxDecoration(
                gradient: RColors.heroGradient,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: RColors.goldSoft, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text('P',
                        style: RText.fraunces(
                            size: 24,
                            weight: FontWeight.w600,
                            color: Colors.white)),
                  ),
                  const SizedBox(height: 12),
                  Text('Area studente',
                      style: RText.eyebrow(color: RColors.goldSoft)),
                  const SizedBox(height: 4),
                  Text(
                    AppLocalizations.of(context).translate('select_career'),
                    textAlign: TextAlign.center,
                    style: RText.heroTitle(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              child: SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: careers.length,
                  itemBuilder: (BuildContext context, int index) {
                    final career = careers[index];
                    final isActive =
                        career['staStuDes'].toString() == 'Attivo';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: RColors.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: RColors.line),
                        boxShadow: RColors.shadow,
                      ),
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).pop(
                            AuthController.buildCareerSelectionKey(career),
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _toCamelCase(career['cdsDes']),
                                    style: RText.fraunces(
                                        size: 16, weight: FontWeight.w600),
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
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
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
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? RColors.sageSoft
                                        : RColors.coralSoft,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    career['staStuDes'].toString(),
                                    style: RText.sans(
                                      size: 11,
                                      weight: FontWeight.w700,
                                      color: isActive
                                          ? RColors.sage
                                          : RColors.coral,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _toCamelCase(String text) {
    return text.split(' ').map((word) {
      if (word.isNotEmpty) {
        return word[0].toUpperCase() + word.substring(1).toLowerCase();
      } else {
        return '';
      }
    }).join(' ');
  }
}
