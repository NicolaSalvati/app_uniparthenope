import 'dart:convert';
import 'package:appuniparthenope/core/api_client.dart';
import 'package:appuniparthenope/core/app_config.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/model/user_data_login.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'dart:io';

class ApiService {
  final String baseUrl = AppConfig.baseUrl;

  Future<Directory> _resolveWritableDir() async {
    if (kIsWeb) {
      return Directory.systemTemp;
    }
    try {
      return await getApplicationDocumentsDirectory();
    } catch (e) {
      AppLogger.warning('IMG API fallback to systemTemp', e);
      return Directory.systemTemp;
    }
  }

  Future<Map<String, dynamic>> login(
      String username, String password, BuildContext context) async {
    final url = Uri.parse('$baseUrl/UniparthenopeApp/v1/login');
    final response = await ApiClient.get(url, headers: {
      'Authorization':
          'Basic ${base64Encode(utf8.encode("$username:$password"))}',
    });

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = json.decode(response.body);
      return data;
    } else if (response.statusCode == 401) {
      throw Exception('Errore Credenziali Invalide');
      //Mostra una modale
    } else if (response.statusCode == 500) {
      throw Exception('Errore del server durante il login');
    } else {
      throw Exception('Errore durante il login');
    }
  }

  Future<Map<String, dynamic>> userAnagrafe(
      User student, BuildContext context) async {
    final String persId = student.persId.toString();
    final String docenteId = student.docenteId.toString();

    final String? userId = student.userId;
    final String password =
        Provider.of<AuthProvider>(context, listen: false).password!;

    final String id = student.grpDes == 'Docenti' ? docenteId : persId;
    final url =
        Uri.parse('$baseUrl/UniparthenopeApp/v1/general/anagrafica/$id');

    final response = await ApiClient.get(url, headers: {
      'Authorization':
          'Basic ${base64Encode(utf8.encode("$userId:$password"))}',
    });

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = json.decode(response.body);
      return data;
    } else if (response.statusCode == 500) {
      throw Exception(
          'Errore del server durante il caricamento dei dati anagrafici');
    } else {
      throw Exception('Errore durante l\'anagrafica');
    }
  }

  // Ottieni l'immagine del profilo dell'utente dal server
  /*Future<String> userProfileImage(User user, BuildContext context) async {
    try {
      final String role = user.grpDes.toString();
      final String persId = user.persId.toString();
      final String idAb = user.idAb.toString();
      final String password =
          Provider.of<AuthProvider>(context, listen: false).password!;

      String url;
      if (role == 'Studenti') {
        url = '$baseUrl/UniparthenopeApp/v1/general/image/$persId';
      } else if (role == 'Docenti') {
        url = '$baseUrl/UniparthenopeApp/v1/general/image_prof/$idAb';
      } else {
        throw Exception('Ruolo non valido');
      }

      final response = await ApiClient.get(
        Uri.parse(url),
        headers: {
          'Authorization':
              'Basic ${base64Encode(utf8.encode("${user.userId}:$password"))}',
          'Content-Type': 'image/jpg',
        },
      );


      if (response.statusCode == 200) {
        Uint8List imageData = response.bodyBytes;

        Directory appDocDir = await getApplicationDocumentsDirectory();
        File imageFile = File('${appDocDir.path}/my_img.jpg');
        await imageFile.writeAsBytes(imageData);

        return imageFile.path;
      } else {
        throw Exception(
            'Errore durante il recupero dell\'immagine: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Errore durante il recupero dell\'immagine di profilo');
    }
  }
*/

  // RIMOSSO: Non servono permessi storage/foto per scaricare l'immagine profilo via HTTP
  // L'immagine viene caricata direttamente in memoria come Uint8List
  /*
  Future<void> requestPermissions() async {
    if (Platform.isAndroid) {
      // Controlla la versione di Android
      if (await Permission.storage.request().isGranted ||
          await Permission.photos.request().isGranted ||
          await Permission.videos.request().isGranted ||
          await Permission.audio.request().isGranted) {
      } else {
        // Gestione degli errori o richieste ripetute qui
      }
    } else if (Platform.isIOS) {
      PermissionStatus status = await Permission.photos.request();
      if (status.isGranted) {
      } else {
      }
    }
  }
  */

  /// Percorso dell'immagine di profilo gia' scaricata in precedenza.
  ///
  /// La foto tessera non cambia praticamente mai: se il file e' gia' sul
  /// dispositivo lo mostriamo subito, senza aspettare la rete. Serve a
  /// evitare che l'avatar blocchi il primo frame utile dell'app.
  Future<String?> cachedProfileImagePath(User user) async {
    if (kIsWeb) return null;
    try {
      final dir = await _resolveWritableDir();
      final file = File('${dir.path}/profile_image_${user.userId}.jpg');
      if (await file.exists() && await file.length() > 0) {
        return file.path;
      }
    } catch (_) {}
    return null;
  }

  /// Attesa massima per la foto profilo su ogni backend interrogato.
  ///
  /// Esse3 impiega abitualmente 7-8 s per servire l'immagine: valori piu'
  /// bassi fanno scadere la richiesta e mostrano l'avatar di default.
  static const Duration _imageTimeout = Duration(seconds: 15);

  Future<String> userProfileImage(
    User user,
    BuildContext context, {
    String? passwordOverride,
  }) async {
    // RIMOSSO: Non servono permessi per scaricare l'immagine via HTTP
    // if (Platform.isAndroid || Platform.isIOS) {
    //   await requestPermissions();
    // }

    try {
      final String role = user.grpDes.toString();
      final String persId = user.persId.toString();
      final String idAb = user.idAb.toString();
      // Con passwordOverride NON tocchiamo il context: cosi' la richiesta
      // puo' continuare in background anche se la pagina che l'ha avviata
      // (es. il login) e' gia' stata sostituita.
      final String password = passwordOverride ??
          Provider.of<AuthProvider>(context, listen: false).password!;

      final String percorso;
      if (role == 'Studenti') {
        percorso = '/UniparthenopeApp/v1/general/image/$persId';
      } else if (role == 'Docenti') {
        percorso = '/UniparthenopeApp/v1/general/image_prof/$idAb';
      } else {
        throw Exception('Invalid role');
      }

      AppLogger.info(
        'IMG API start role=$role persId=$persId idAb=$idAb userId=${user.userId} kIsWeb=$kIsWeb path=$percorso',
      );

      // L'immagine e' esposta solo dal backend v1/v2: quando l'app punta al
      // gateway v3 la prima richiesta puo' fallire, quindi si ritenta sul
      // dominio legacy prima di rinunciare.
      final basi = <String>{baseUrl, AppConfig.legacyBaseUrl};
      Uint8List? imageData;

      for (final base in basi) {
        try {
          final response = await ApiClient.get(
            Uri.parse('$base$percorso'),
            headers: {
              'Authorization':
                  'Basic ${base64Encode(utf8.encode("${user.userId}:$password"))}',
              'Content-Type': 'image/jpg',
            },
          ).timeout(
            _imageTimeout,
            onTimeout: () => throw Exception(
                'IMG API timeout dopo ${_imageTimeout.inSeconds}s'),
          );

          AppLogger.info(
            'IMG API response base=$base status=${response.statusCode} contentType=${response.headers['content-type']} bytes=${response.bodyBytes.length}',
          );

          if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
            imageData = response.bodyBytes;
            break;
          }

          AppLogger.warning(
            'IMG API non-200 base=$base status=${response.statusCode}',
          );
        } catch (e) {
          AppLogger.warning('IMG API tentativo fallito su $base', e);
        }
      }

      if (imageData == null) {
        throw Exception('Error retrieving image');
      }

      {
        if (kIsWeb) {
          // Sul web usiamo i bytes autenticati e li convertiamo in data-uri,
          // così il rendering non dipende da una seconda richiesta non autenticata.
          final encoded = base64Encode(imageData);
          AppLogger.info('IMG API web data-uri length=${encoded.length}');
          return 'data:image/jpeg;base64,$encoded';
        } else {
          final appDocDir = await _resolveWritableDir();
          String filePath =
              '${appDocDir.path}/profile_image_${user.userId}.jpg';

          File imageFile = File(filePath);
          await imageFile.writeAsBytes(imageData);

          bool fileExists = await imageFile.exists();
          AppLogger.info(
            'IMG API local save path=$filePath exists=$fileExists bytes=${imageData.length}',
          );

          if (fileExists) {
            return imageFile.path;
          } else {
            throw Exception('File not found in specified path');
          }
        }
      }
    } catch (e) {
      AppLogger.error('IMG API exception', e);
      throw Exception('Error retrieving profile image');
    }
  }

  Future<String> userQRCode(User student, BuildContext context) async {
    try {
      final String password =
          Provider.of<AuthProvider>(context, listen: false).password!;
      final url = Uri.parse('$baseUrl/Badges/v2/generateQrCode');

      final response = await ApiClient.get(
        url,
        headers: {
          'Authorization':
              'Basic ${base64Encode(utf8.encode("${student.userId}:$password"))}',
          'Content-Type': 'image/jpg',
        },
      );

      if (response.statusCode == 200) {
        Uint8List imageData = response.bodyBytes;

        // Ottieni la directory di salvataggio dell'applicazione
        final appDocDir = await _resolveWritableDir();

        // Il file cambia nome a ogni richiesta: senza questo accorgimento la
        // cache delle immagini di Flutter continuerebbe a mostrare il vecchio
        // QR-Code anche dopo averlo rigenerato.
        final stamp = DateTime.now().millisecondsSinceEpoch;
        final File imageFile = File('${appDocDir.path}/my_qrCode_$stamp.jpg');
        await imageFile.writeAsBytes(imageData);

        // Ripulisce i QR-Code generati in precedenza.
        try {
          for (final f in appDocDir.listSync()) {
            if (f is File &&
                f.path != imageFile.path &&
                f.uri.pathSegments.last.startsWith('my_qrCode')) {
              f.deleteSync();
            }
          }
        } catch (_) {}

        return imageFile.path;
      } else {
        throw Exception(
            'Errore durante il recupero del QR-Code: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Errore durante il recupero QR-Code personale');
    }
  }

  Future<void> deleteProfileImage() async {
    try {
      final appDocDir = await _resolveWritableDir();
      String filePath = '${appDocDir.path}/my_img.jpg';
      File imageFile = File(filePath);

      if (await imageFile.exists()) {
        await imageFile.delete();
      }
    } catch (_) {
      return;
    }
  }
}
