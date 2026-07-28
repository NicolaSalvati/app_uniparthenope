import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/redesign_colors.dart';
import '../theme/redesign_text.dart';

class UpdateDialog extends StatelessWidget {
  final String currentVersion;
  final String newVersion;
  final String releaseNotes;
  final String? downloadUrl;
  final VoidCallback? onDismiss;

  const UpdateDialog({
    super.key,
    required this.currentVersion,
    required this.newVersion,
    required this.releaseNotes,
    this.downloadUrl,
    this.onDismiss,
  });

  Future<void> _launchUpdate() async {
    if (downloadUrl != null && downloadUrl!.isNotEmpty) {
      try {
        if (await canLaunchUrl(Uri.parse(downloadUrl!))) {
          await launchUrl(
            Uri.parse(downloadUrl!),
            mode: LaunchMode.externalApplication,
          );
        }
      } catch (_) {
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: RColors.card,
          borderRadius: BorderRadius.circular(24),
          boxShadow: RColors.shadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: RColors.azzurroPale,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.system_update_rounded,
                      color: RColors.azzurroDeep, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Aggiornamento disponibile',
                      style:
                          RText.fraunces(size: 16, weight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              "È disponibile una nuova versione dell'app.",
              style: RText.sans(size: 13, color: RColors.ink),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: RColors.parchment,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Versione attuale: $currentVersion',
                      style: RText.sans(size: 11.5, color: RColors.inkSoft)),
                  const SizedBox(height: 4),
                  Text('Nuova versione: $newVersion',
                      style: RText.sans(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: RColors.azzurroDeep)),
                ],
              ),
            ),
            if (releaseNotes.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('Note di rilascio',
                  style:
                      RText.sans(size: 11, weight: FontWeight.w700, color: RColors.gold)),
              const SizedBox(height: 6),
              SizedBox(
                height: 80,
                child: SingleChildScrollView(
                  child: Text(releaseNotes,
                      style: RText.sans(size: 12, color: RColors.inkSoft)),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onDismiss?.call();
                    },
                    child: Text('Più tardi',
                        style: RText.sans(
                            size: 13, weight: FontWeight.w700, color: RColors.inkSoft)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _launchUpdate,
                    icon: const Icon(Icons.download_rounded, size: 17),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: RColors.azzurroDeep,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    label: Text('Aggiorna ora',
                        style: RText.sans(size: 13, weight: FontWeight.w700)),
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

/// Widget helper per mostrare il dialog di aggiornamento
void showUpdateDialogIfNeeded(
  BuildContext context, {
  required String currentVersion,
  required String newVersion,
  required String releaseNotes,
  String? downloadUrl,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) {
      return UpdateDialog(
        currentVersion: currentVersion,
        newVersion: newVersion,
        releaseNotes: releaseNotes,
        downloadUrl: downloadUrl,
      );
    },
  );
}

/// Widget Snackbar per notificare aggiornamento disponibile
void showUpdateSnackBar(BuildContext context,
    {required String newVersion, VoidCallback? onTap}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Nuova versione disponibile: $newVersion'),
      action: SnackBarAction(
        label: 'Aggiorna',
        onPressed: onTap ?? () {},
      ),
      duration: const Duration(seconds: 5),
    ),
  );
}
