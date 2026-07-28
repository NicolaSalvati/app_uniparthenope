import 'package:appuniparthenope/controller/auth_controller.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../provider/auth_provider.dart';
import '../widget/alert_dialog.dart';

/// Classe di utility per le operazioni di autenticazione e gestione dell'utente.
class AuthUtilsFunction {
  /// Gestisce l'autenticazione dell'utente e la navigazione alla homepage.
  static Future<void> authUser(
      BuildContext context, String username, String password) async {
    final AuthController authController = AuthController();

    try {
      // Autentica l'utente con il controller specificato.
      final authenticatedUser =
          await authController.authUser(context, username, password);
      if (!context.mounted) return;

      // Ottiene il provider per impostare i dati dell'utente autenticato.
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Imposta l'utente autenticato e il token di autenticazione nel provider.
      authProvider.setAuthenticatedUser(authenticatedUser, password);
      authProvider.setAuthToken(authenticatedUser.authToken);

      // Se l'utente non è un docente, imposta la carriera selezionata.
      if (authenticatedUser.user.grpDes == 'Studenti') {
        authProvider.setSelectedCareer(authenticatedUser.selectedCareer!);
      }

      // Carica l'immagine dell'utente per la homepage.
      await AuthUtilsFunction.userImg(context);
      if (!context.mounted) return;

      // Naviga alla homepage dopo l'autenticazione.
      if (authenticatedUser.user.grpDes == 'PTA') {
        Navigator.pushReplacementNamed(context, '/homePTA');
      } else if (authenticatedUser.user.grpDes == 'Docenti') {
        Navigator.pushReplacementNamed(context, '/homeProfessor');
      } else if (authenticatedUser.user.grpDes == 'Ipot. Immatricolati' ||
          authenticatedUser.user.grpDes == 'Preiscritti' ||
          authenticatedUser.user.grpDes == 'Iscritti') {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return const CustomAlertDialog(
              title: 'Area Riservata Non Disponibile',
              content:
                  'Gentile utente, attualmente non puoi ancora accedere alla tua area personale. Non preoccuparti, non appena la tua immatricolazione sarà completata, avrai accesso completo ai servizi. Grazie per la tua pazienza!',
              buttonText: 'OK',
              color: Colors.orange,
              icon: Icons.info_outline,
            );
          },
        );
        throw Exception('Utente non ancora immatricolato');
      } else {
        Navigator.pushReplacementNamed(context, '/homePage');
      }
    } catch (_) {
      return;
    }
  }

  /// Carica l'immagine del profilo dell'utente autenticato.
  static Future<void> userImg(BuildContext context) async {
    final AuthController authController = AuthController();
    try {
      // Ottiene l'utente autenticato dal provider.
      final authenticatedUser =
          Provider.of<AuthProvider>(context, listen: false).authenticatedUser;

      // Se l'utente è valido, carica l'immagine del profilo.
      if (authenticatedUser != null) {
        AppLogger.info(
            'IMG FLOW userImg start userId=${authenticatedUser.user.userId} role=${authenticatedUser.user.grpDes}');
        final profileImage = await authController.getUserProfileImage(
            authenticatedUser.user, context);
        if (!context.mounted) return;
        AppLogger.info(
          'IMG FLOW userImg received profileImage len=${profileImage.length} prefix=${profileImage.length > 32 ? profileImage.substring(0, 32) : profileImage}',
        );

        // Aggiorna l'immagine di profilo nel provider.
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        authProvider.setProfileImage(profileImage);
        AppLogger.info('IMG FLOW userImg setProfileImage done');
      } else {}
    } catch (_) {
      AppLogger.error('IMG FLOW userImg exception');
      return;
    }
  }

  /// Carica il codice QR dell'utente autenticato.
  static Future<void> qrCodeImg(BuildContext context) async {
    final AuthController authController = AuthController();
    try {
      // Ottiene l'utente autenticato dal provider.
      final authenticatedUser =
          Provider.of<AuthProvider>(context, listen: false).authenticatedUser;

      // Se l'utente è valido, carica il codice QR.
      if (authenticatedUser != null) {
        final qrCode =
            await authController.getUserQRCode(authenticatedUser.user, context);
        if (!context.mounted) return;

        // Aggiorna il codice QR nel provider.
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        authProvider.setQRCode(qrCode);
      } else {}
    } catch (_) {
      return;
    }
  }
}
