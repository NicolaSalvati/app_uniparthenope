import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.system_update, color: Colors.blue),
          const SizedBox(width: 8),
          Text(AppLocalizations.of(context).translate('update_available_title')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).translate('update_available_message'),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryPaleColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${AppLocalizations.of(context).translate('current_version_label')} $currentVersion',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '${AppLocalizations.of(context).translate('new_version_label')} $newVersion',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (releaseNotes.isNotEmpty) ...[
            Text(
              AppLocalizations.of(context).translate('release_notes_label'),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 80,
              child: SingleChildScrollView(
                child: Text(
                  releaseNotes,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            onDismiss?.call();
          },
          child: Text(AppLocalizations.of(context).translate('later_button')),
        ),
        ElevatedButton.icon(
          onPressed: _launchUpdate,
          icon: const Icon(Icons.download),
          label:
              Text(AppLocalizations.of(context).translate('update_now_button')),
        ),
      ],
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
      content: Text(
          '${AppLocalizations.of(context).translate('new_version_available_prefix')} $newVersion'),
      action: SnackBarAction(
        label: AppLocalizations.of(context).translate('update_button'),
        onPressed: onTap ?? () {},
      ),
      duration: const Duration(seconds: 5),
    ),
  );
}
