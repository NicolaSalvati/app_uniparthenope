import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../provider/auth_provider.dart';
import '../../../utilityFunctions/auth_utils_function.dart';

/// QR Code della tessera universitaria.
///
/// L'immagine viene generata dal server a ogni richiesta e scaricata
/// all'apertura della tessera: su mobile arriva come file locale, su web
/// come URL. Un tocco sul riquadro apre la versione ingrandita, dalla
/// quale si può anche richiedere un codice nuovo.
class TesseraQrWidget extends StatelessWidget {
  /// Lato del riquadro che contiene il codice.
  final double dimensione;

  const TesseraQrWidget({super.key, this.dimensione = 150});

  @override
  Widget build(BuildContext context) {
    final qrCode = Provider.of<AuthProvider>(context).qrCode;
    final immagine = _immagineQr(qrCode);

    return GestureDetector(
      onTap:
          immagine == null ? null : () => _mostraIngrandito(context, immagine),
      child: Container(
        width: dimensione,
        height: dimensione,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE7AB1B), width: 2.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: immagine != null
              // L'immagine generata dal server ha già un margine bianco
              // interno piuttosto largo: il leggero ingrandimento lo
              // ritaglia, lasciando solo la cornice minima del riquadro.
              ? Transform.scale(
                  scale: 1.18,
                  child: Image(
                    image: immagine,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const _QrNonDisponibile(),
                  ),
                )
              : const Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF0A4787),
                    strokeWidth: 3,
                  ),
                ),
        ),
      ),
    );
  }

  /// Risolve la sorgente dell'immagine in base alla piattaforma.
  ImageProvider? _immagineQr(String? qrCode) {
    if (qrCode == null || qrCode.isEmpty) {
      return null;
    }
    if (kIsWeb) {
      return NetworkImage(qrCode);
    }
    final file = File(qrCode);
    if (!file.existsSync()) {
      return null;
    }

    final immagine = FileImage(file);
    // Il server genera un codice nuovo a ogni apertura della tessera, ma
    // il file viene sovrascritto sempre allo stesso percorso: senza questa
    // pulizia Flutter riproporrebbe la copia in cache e il QR sembrerebbe
    // sempre uguale.
    immagine.evict();
    return immagine;
  }

  /// Apre il QR ingrandito, con la possibilità di rigenerarlo.
  void _mostraIngrandito(BuildContext context, ImageProvider immagine) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 280,
                height: 280,
                child: Image(image: immagine, fit: BoxFit.contain),
              ),
              TextButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Aggiorna QR Code'),
                onPressed: () {
                  Navigator.pop(dialogContext);
                  AuthUtilsFunction.qrCodeImg(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Segnaposto mostrato se l'immagine del QR non si riesce a leggere.
class _QrNonDisponibile extends StatelessWidget {
  const _QrNonDisponibile();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.qr_code_2_rounded,
        color: Color(0xFF0A4787),
        size: 56,
      ),
    );
  }
}
