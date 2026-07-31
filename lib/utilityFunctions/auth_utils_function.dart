import 'package:appuniparthenope/controller/auth_controller.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/core/secure_credentials_store.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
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

      // Login riuscito e prima della navigazione: unico punto in cui
      // sappiamo con certezza che le credenziali sono valide, quindi
      // l'unico corretto per proporre "attiva Face ID/Touch ID" (se non
      // lo si è già attivato, e non lo si è già rifiutato in precedenza).
      await _maybeOfferBiometricLogin(context, username, password);
      if (!context.mounted) return;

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
            ),
          ),
        );
      }
    } catch (_) {
      return;
    }
  }

  /// Propone di attivare Face ID/Touch ID dopo un login riuscito.
  ///
  /// Non fa nulla se: il device non supporta biometria, l'utente l'ha già
  /// attivata, o l'ha già rifiutata in precedenza (non si richiede due
  /// volte, altrimenti diventa fastidioso ad ogni accesso).
  static Future<void> _maybeOfferBiometricLogin(
    BuildContext context,
    String username,
    String password,
  ) async {
    if (await SecureCredentialsStore.isBiometricEnabled()) return;
    if (await SecureCredentialsStore.isBiometricPromptDismissed()) return;

    final localAuth = LocalAuthentication();
    bool supported = false;
    List<BiometricType> available = const [];
    try {
      supported = await localAuth.canCheckBiometrics &&
          await localAuth.isDeviceSupported();
      if (supported) {
        available = await localAuth.getAvailableBiometrics();
      }
    } catch (_) {
      supported = false;
    }
    if (!supported || available.isEmpty) return;
    if (!context.mounted) return;

    final usaFaceId = available.contains(BiometricType.face);
    final nomeBiometria = usaFaceId ? 'Face ID' : 'Touch ID';

    final vuoleAttivare = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        icon: Icon(
          usaFaceId ? Icons.face_retouching_natural : Icons.fingerprint,
          color: AppColors.primaryDarkColor,
          size: 32,
        ),
        title: Text(
            '${AppLocalizations.of(context).translate('enable_biometric_prefix')} $nomeBiometria'),
        content: Text(
          '${AppLocalizations.of(context).translate('enable_biometric_message_prefix')} $nomeBiometria'
          '${AppLocalizations.of(context).translate('enable_biometric_message_suffix')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLocalizations.of(context).translate('not_now_button')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLocalizations.of(context).translate('enable_action')),
          ),
        ],
      ),
    );

    if (vuoleAttivare == true) {
      // Verifica che sia davvero l'utente titolare del device, con la sua
      // impronta/volto, prima di legare le credenziali alla biometria —
      // non ci si fida del solo tap su "Attiva".
      bool confermato = false;
      try {
        confermato = await localAuth.authenticate(
          localizedReason: 'Conferma per attivare $nomeBiometria',
          biometricOnly: true,
          persistAcrossBackgrounding: true,
          sensitiveTransaction: true,
        );
      } catch (_) {
        confermato = false;
      }
      if (confermato) {
        await SecureCredentialsStore.saveBiometricCredentials(
          username: username,
          password: password,
        );
        await SecureCredentialsStore.setBiometricEnabled(true);
      }
    } else {
      await SecureCredentialsStore.setBiometricPromptDismissed();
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
