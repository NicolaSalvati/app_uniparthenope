import 'package:appuniparthenope/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:appuniparthenope/main.dart';

class ProfileSingleInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Widget icon;
  final bool allowCopy;

  const ProfileSingleInfoRow({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.allowCopy = false,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final copyTooltip = _localizedText(
      context,
      localizations,
      key: 'copy_action',
      italianFallback: 'Copia email',
      englishFallback: 'Copy email',
    );
    final copiedMessage = _localizedText(
      context,
      localizations,
      key: 'email_copied',
      italianFallback: 'Indirizzo email copiato',
      englishFallback: 'Email address copied',
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.primaryColor.withValues(alpha: 0.12),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(child: icon),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.lightGray,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  allowCopy
                      ? SelectableText(
                          value,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.primaryDarkColor,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : Text(
                          value,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.primaryDarkColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ],
              ),
            ),
            if (allowCopy && value.trim().isNotEmpty) ...[
              const SizedBox(width: 8),
              Tooltip(
                message: copyTooltip,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: value));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(copiedMessage),
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 2),
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        backgroundColor: AppColors.primaryDarkColor,
                      ),
                    );
                  },
                  child: Ink(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primaryColor.withValues(alpha: 0.14),
                          AppColors.primaryLightColor.withValues(alpha: 0.20),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primaryColor.withValues(alpha: 0.14),
                      ),
                    ),
                    child: const Icon(
                      Icons.content_copy_rounded,
                      size: 19,
                      color: AppColors.primaryColor,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _localizedText(
    BuildContext context,
    AppLocalizations localizations, {
    required String key,
    required String italianFallback,
    required String englishFallback,
  }) {
    final translated = localizations.translate(key);
    if (translated != key) {
      return translated;
    }

    return Localizations.localeOf(context).languageCode == 'it'
        ? italianFallback
        : englishFallback;
  }
}
