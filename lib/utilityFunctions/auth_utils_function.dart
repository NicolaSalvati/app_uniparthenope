import 'dart:async';

import 'package:appuniparthenope/controller/auth_controller.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/model/user_data_login.dart';
import 'package:appuniparthenope/service/api_login_service.dart';
import 'package:appuniparthenope/utilityFunctions/exam_utils_function.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_localizations.dart';
import '../main.dart';
import '../provider/auth_provider.dart';
import '../widget/alert_dialog.dart';
import '../widget/student_design.dart';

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

      // L'immagine di profilo NON blocca piu' il login: partiva qui con
      // un await e, quando esse3 andava in read timeout lato proxy,
      // teneva l'utente fermo sulla schermata di accesso anche 7-8 s per
      // una foto che (a) e' gia' salvata in locale e (b) non serve a
      // mostrare la Home. Ora parte in background e l'avatar compare
      // appena disponibile.
      unawaited(AuthUtilsFunction.userImg(context));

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
            return CustomAlertDialog(
              title: AppLocalizations.of(context)
                  .translate('reserved_area_unavailable_title'),
              content: AppLocalizations.of(context)
                  .translate('reserved_area_unavailable_message'),
              buttonText: AppLocalizations.of(context).translate('ok'),
              color: Colors.orange,
              icon: Icons.info_outline,
            );
          },
        );
        throw Exception('Utente non ancora immatricolato');
      } else {
        // Gate branded invece del salto diretto: la Home non compare piu'
        // per un istante a meta' popolata mentre piano/appelli/tasse
        // arrivano ancora (fetch "unawaited" in home.dart).
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => StudentLoadingGate(
              title: AppLocalizations.of(context)
                  .translate('preparing_student_area_title'),
              subtitle:
                  AppLocalizations.of(context).translate('loading_your_data'),
              nextRoute: '/homePage',
              precarico: CheckExamUtils.precaricaBachecaAppelli,
            ),
          ),
        );
      }
    } catch (_) {
      return;
    }
  }

  // La proposta di attivare Face ID/Touch ID NON vive piu' qui: chiederla
  // subito dopo il login era invadente. Ora la biometria si attiva solo
  // dall'ingranaggio Impostazioni, quando e' l'utente a volerlo.

  /// Carica l'immagine del profilo dell'utente autenticato.
  ///
  /// Strategia "cache-first": se la foto e' gia' sul dispositivo la mostra
  /// subito, poi la aggiorna dalla rete in background. Nessuna schermata
  /// aspetta piu' questa chiamata.
  static Future<void> userImg(BuildContext context) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final authenticatedUser = authProvider.authenticatedUser;
    final password = authProvider.password;
    if (authenticatedUser == null || password == null) return;

    // Tutto cio' che serve viene letto ORA, in modo sincrono: dopo il
    // primo await il context potrebbe essere gia' stato smontato
    // (pushReplacement verso la Home) e Provider.of fallirebbe.
    await caricaImmagineProfilo(
      context,
      authProvider: authProvider,
      user: authenticatedUser.user,
      password: password,
    );
  }

  /// Versione "context-free" della userImg: usa solo riferimenti gia'
  /// risolti, cosi' puo' completare anche dopo un cambio di schermata.
  static Future<void> caricaImmagineProfilo(
    BuildContext context, {
    required AuthProvider authProvider,
    required User user,
    required String password,
  }) async {
    final AuthController authController = AuthController();

    // 1) Avatar immediato dalla copia locale (profile_image_<userId>.jpg).
    final attuale = authProvider.profileImage;
    if (attuale == null || attuale.isEmpty) {
      try {
        final cached = await ApiService().cachedProfileImagePath(user);
        if (cached != null) {
          authProvider.setProfileImage(cached);
          AppLogger.info('IMG FLOW userImg da cache locale path=$cached');
        }
      } catch (_) {}
    }

    // 2) Aggiornamento dalla rete, con timeout corto lato service.
    try {
      AppLogger.info(
          'IMG FLOW userImg refresh userId=${user.userId} role=${user.grpDes}');
      final profileImage = await authController.getUserProfileImage(
        user,
        context,
        passwordOverride: password,
      );
      if (profileImage.isEmpty) return;
      authProvider.setProfileImage(profileImage);
      AppLogger.info('IMG FLOW userImg setProfileImage done');
    } catch (e) {
      // Nessun problema: se avevamo la copia locale resta quella, altrimenti
      // la UI mostra le iniziali. L'avvio non deve dipendere da questo.
      AppLogger.warning('IMG FLOW userImg refresh fallito', e);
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
