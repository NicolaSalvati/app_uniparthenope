import 'package:appuniparthenope/theme/redesign_colors.dart';
import 'package:appuniparthenope/widget/custom_loading_indicator.dart';
import 'package:flutter/material.dart';

Future<void> showCompactLoadingDialog(
  BuildContext context, {
  required String message,
  String? slowMessage,
  Color color = RColors.azzurroDeep,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: RColors.azzurroDeep.withValues(alpha: 0.22),
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 48),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: 190,
            maxWidth: 280,
            minHeight: 160,
            maxHeight: 280,
          ),
          child: CustomLoadingIndicator(
            text: message,
            slowText: slowMessage,
            myColor: color,
          ),
        ),
      ),
    ),
  );
}
