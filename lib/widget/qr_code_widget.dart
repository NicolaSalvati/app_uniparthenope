import 'dart:io';

import 'package:appuniparthenope/widget/custom_loading_indicator.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../provider/auth_provider.dart';

/// QR-Code personale dello studente.
///
/// Il file su disco cambia nome a ogni richiesta (vedi `ApiService.userQRCode`)
/// e la `ValueKey` sul percorso forza Flutter a ricostruire l'immagine: cosi'
/// il codice cambia davvero quando l'utente lo rigenera.
class QRCodeWidget extends StatelessWidget {
  final double size;
  final double borderWidth;
  final double radius;

  const QRCodeWidget({
    super.key,
    this.size = 170,
    this.borderWidth = 5,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final qrCode = context.watch<AuthProvider>().qrCode;
    final hasQrValue = qrCode != null && qrCode.isNotEmpty;
    final hasLocalQr = !kIsWeb && hasQrValue && File(qrCode).existsSync();
    final disponibile = (kIsWeb && hasQrValue) || hasLocalQr;

    Widget immagine({BoxFit fit = BoxFit.contain}) => Image(
          key: ValueKey(qrCode),
          image: kIsWeb
              ? NetworkImage(qrCode!) as ImageProvider
              : FileImage(File(qrCode!)),
          fit: fit,
          gaplessPlayback: false,
          errorBuilder: (_, __, ___) => const Center(
            child: Icon(Icons.qr_code_2_rounded,
                color: AppColors.primaryDarkColor, size: 56),
          ),
        );

    return GestureDetector(
      onTap: !disponibile
          ? null
          : () => showDialog<void>(
                context: context,
                builder: (_) => Dialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24)),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: SizedBox(
                      width: 300,
                      height: 300,
                      child: immagine(),
                    ),
                  ),
                ),
              ),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: borderWidth <= 0
              ? null
              : Border.all(
                  color: AppColors.primaryDarkColor, width: borderWidth),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: disponibile
              ? immagine(fit: BoxFit.cover)
              : hasQrValue
                  ? const Center(
                      child: Icon(Icons.qr_code_2_rounded,
                          color: AppColors.primaryDarkColor, size: 56),
                    )
                  : const CustomLoadingIndicator(
                      text: 'Caricamento QR-Code',
                      myColor: AppColors.primaryDarkColor,
                    ),
        ),
      ),
    );
  }
}
