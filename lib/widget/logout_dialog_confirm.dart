import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../provider/auth_provider.dart';
import '../main.dart';
import 'student_design.dart';

/// Stesso linguaggio visivo di [StudentErrorDialog] (icona rotonda sfumata,
/// azione primaria + secondaria) ma per una conferma, non un errore.
class LogoutConfirmationDialog extends StatelessWidget {
  const LogoutConfirmationDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
        decoration: BoxDecoration(
          color: AppColors.canvasColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: studentShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StudentIconBadge(
              icon: Icons.logout_rounded,
              base: Color(0xFFE07A6C),
              dark: AppColors.errorColor,
              size: 52,
              iconSize: 24,
            ),
            const SizedBox(height: 14),
            Text(
              AppLocalizations.of(context).translate('logout_message'),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkColor,
                  height: 1.4),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.errorColor,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () async {
                  final authProvider =
                      Provider.of<AuthProvider>(context, listen: false);
                  Navigator.of(context).pop();
                  await authProvider.logout(context);
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => StudentLoadingGate(
                        title: AppLocalizations.of(context)
                            .translate('logging_out_title'),
                        subtitle:
                            AppLocalizations.of(context).translate('see_you_soon'),
                        nextRoute: '/loginPage',
                      ),
                    ),
                    (route) => false,
                  );
                },
                child: Text(
                  AppLocalizations.of(context).translate('yes'),
                  style: const TextStyle(
                      fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                AppLocalizations.of(context).translate('no'),
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
