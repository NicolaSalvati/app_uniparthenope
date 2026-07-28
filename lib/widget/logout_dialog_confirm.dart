import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../provider/auth_provider.dart';
import '../theme/redesign_colors.dart';
import '../theme/redesign_text.dart';

class LogoutConfirmationDialog extends StatelessWidget {
  const LogoutConfirmationDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: RColors.card,
          borderRadius: BorderRadius.circular(24),
          boxShadow: RColors.shadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: RColors.coralSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.logout_rounded,
                  color: RColors.coral, size: 26),
            ),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context).translate('logout_message'),
              textAlign: TextAlign.center,
              style: RText.sans(
                  size: 13.5, weight: FontWeight.w600, color: RColors.ink),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: RColors.line),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      AppLocalizations.of(context).translate('no'),
                      style: RText.sans(
                          size: 13.5,
                          weight: FontWeight.w700,
                          color: RColors.inkSoft),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final authProvider =
                          Provider.of<AuthProvider>(context, listen: false);
                      await authProvider.logout(context);
                      if (!context.mounted) return;
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        '/loginPage',
                        (route) => false,
                        arguments: {'transition': true},
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: RColors.coral,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      AppLocalizations.of(context).translate('yes'),
                      style: RText.sans(size: 13.5, weight: FontWeight.w700),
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
