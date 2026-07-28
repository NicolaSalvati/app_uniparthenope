import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/model/user_data_anagrafic.dart';
import 'package:flutter/material.dart';
import 'package:appuniparthenope/service/api_login_service.dart';
import 'package:appuniparthenope/model/user_data_login.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../screens/student/career_selector_page.dart';
import '../widget/alert_dialog.dart';

class AuthController {
  final ApiService apiService = ApiService();

  static String buildCareerSelectionKey(Map<String, dynamic> career) {
    final matId = career['matId']?.toString() ?? '';
    final stuId = career['stuId']?.toString() ?? '';
    final cdsId = career['cdsId']?.toString() ?? '';
    return '$matId::$stuId::$cdsId';
  }

  static Map<String, dynamic> resolveSelectedCareer(
    List<Map<String, dynamic>> careers,
    String selectionKey,
  ) {
    return careers.firstWhere(
      (career) => buildCareerSelectionKey(career) == selectionKey,
      orElse: () => throw Exception('Carriera selezionata non trovata'),
    );
  }

  /// Autentica l'utente utilizzando username e password.
  /// Se l'autenticazione ha successo, ritorna un oggetto [UserInfo].
  Future<UserInfo> authUser(
      BuildContext context, String username, String password) async {
    try {
      final Map<String, dynamic> responseData =
          await apiService.login(username, password, context);
      if (!context.mounted) {
        throw Exception('Context non piu disponibile');
      }

      final String authToken = responseData['authToken'] ?? '';

      final Map<String, dynamic>? userData = responseData['user'];
      if (userData == null) {
        throw Exception('Dati utente mancanti');
      }

      final List<dynamic> trattiCarrieraDynamic =
          userData['trattiCarriera'] ?? [];

      if (trattiCarrieraDynamic.isNotEmpty) {
        final careers = trattiCarrieraDynamic.cast<Map<String, dynamic>>();
        final duplicateCdsIds = <String>{};
        final seenCdsIds = <String>{};
        for (final career in careers) {
          final cdsId = career['cdsId']?.toString() ?? '';
          if (!seenCdsIds.add(cdsId)) {
            duplicateCdsIds.add(cdsId);
          }
        }
        if (duplicateCdsIds.isNotEmpty) {
          AppLogger.warning(
            'AUTH careers contain duplicated cdsId values: ${duplicateCdsIds.join(", ")}. Using unique career selection key.',
          );
        }

        String? selectedCareerKey;

        // PROVA GRAFICA: il Selettore Carriera viene mostrato SEMPRE, anche
        // a chi ha una sola carriera.
        // Comportamento definitivo -> ripristinare: if (careers.length > 1) {
        if (careers.isNotEmpty) {
          // Se lo studente ha scelto una carriera predefinita nel Selettore
          // Carriera, quella viene aperta automaticamente all'accesso.
          final prefs = await SharedPreferences.getInstance();
          final defaultKey =
              prefs.getString(CareerSelectorPage.defaultCareerPrefKey);
          final hasDefault = defaultKey != null &&
              careers.any((c) => buildCareerSelectionKey(c) == defaultKey);
          if (!context.mounted) {
            throw Exception('Context non piu disponibile');
          }
          // PROVA GRAFICA: mostriamo il selettore anche quando esiste una
          // carriera predefinita (dentro la schermata resta evidenziata).
          // Comportamento definitivo -> ripristinare:
          // selectedCareerKey = hasDefault
          //     ? defaultKey
          //     : await showCareerSelectionDialog(context, careers);
          AppLogger.info(
              'AUTH selettore carriera aperto (carriere: ${careers.length}, predefinita: ${hasDefault ? defaultKey : "nessuna"})');
          selectedCareerKey =
              await showCareerSelectionDialog(context, careers);
          if (!context.mounted) {
            throw Exception('Context non piu disponibile');
          }
          if (selectedCareerKey == null) {
            throw Exception('Carriera non selezionata');
          }
        } else {
          selectedCareerKey = buildCareerSelectionKey(careers[0]);
        }

        final selectedCareer =
            resolveSelectedCareer(careers, selectedCareerKey);

        return UserInfo(
          authToken: authToken,
          user: User.fromJson(userData),
          selectedCareer: TrattiCarriera.fromJson(selectedCareer),
        );
      } else if (userData['grpDes'] == 'Docenti') {
        return UserInfo(
          authToken: authToken,
          user: User.fromJson(userData),
          selectedCareer: null,
        );
      } else if (userData['grpDes'] == 'PTA') {
        return UserInfo(
          authToken: authToken,
          user: User.fromJson(userData),
          selectedCareer: null,
        );
      } else if (userData['grpDes'] == 'Ipot. Immatricolati' ||
          userData['grpDes'] == 'Preiscritti' ||
          userData['grpDes'] == 'Iscritti') {
        if (!context.mounted) {
          throw Exception('Context non piu disponibile');
        }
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
      } else if (userData.values.any((value) => value == null || value == '')) {
        if (!context.mounted) {
          throw Exception('Context non piu disponibile');
        }
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return const CustomAlertDialog(
              title: 'Dati Mancanti',
              content:
                  'Alcune informazioni nel tuo profilo risultano mancanti o incomplete. '
                  'Si prega di contattare il supporto per risolvere il problema.',
              buttonText: 'OK',
              color: Colors.orange,
              icon: Icons.warning,
            );
          },
        );
        throw Exception('Dati utenti mancanti');
      } else {
        throw Exception('Nessuna carriera trovata');
      }
    } catch (e) {
      if (context.mounted &&
          e.toString().contains('Errore Credenziali Invalide')) {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return const CustomAlertDialog(
              title: 'Errore',
              content:
                  'Le credenziali fornite non sono valide. Per favore riprova.',
              buttonText: 'OK',
              color: Colors.red,
              icon: Icons.error,
            );
          },
        );
      }
      rethrow;
    }
  }

  /// Mostra un dialogo per la selezione della carriera.
  /// Ritorna l'ID della carriera selezionata.
  Future<String?> showCareerSelectionDialog(
      BuildContext context, List<Map<String, dynamic>> careers) async {
    return Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        settings: const RouteSettings(name: '/careerSelector'),
        builder: (BuildContext context) => CareerSelectorPage(
          careers: careers,
          selectionMode: true,
        ),
      ),
    );
  }

  /// Imposta i dati anagrafici dello studente.
  /// Ritorna un oggetto [UserAnagrafe].
  Future<UserAnagrafe> setAnagrafe(BuildContext context, User student) async {
    try {
      final Map<String, dynamic> responseData =
          await apiService.userAnagrafe(student, context);

      UserAnagrafe userAnagrafe = UserAnagrafe.fromJson(responseData);

      return userAnagrafe;
    } catch (e) {
      throw Exception('Errore nella fase di acquisizione dei dati anagrafici');
    }
  }

  /// Ottiene l'immagine di profilo dello studente.
  /// Ritorna una stringa con il percorso dell'immagine.
  Future<String> getUserProfileImage(User student, BuildContext context) async {
    try {
      final String profileImage =
          await apiService.userProfileImage(student, context);

      return profileImage;
    } catch (e) {
      throw Exception('Errore durante il recupero dell\'immagine di profilo');
    }
  }

  /// Ottiene il QR-Code dello studente.
  /// Ritorna una stringa con il QR-Code.
  Future<String> getUserQRCode(User student, BuildContext context) async {
    try {
      final String qrCode = await apiService.userQRCode(student, context);

      return qrCode;
    } catch (e) {
      throw Exception('\nErrore durante il recupero del QR-Code');
    }
  }
}
