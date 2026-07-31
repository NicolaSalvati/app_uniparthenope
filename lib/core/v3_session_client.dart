import 'dart:convert';

import 'package:appuniparthenope/core/api_client.dart';
import 'package:appuniparthenope/core/app_config.dart';
import 'package:appuniparthenope/core/logger.dart';

/// Sessione del gateway v3 (Bearer token), separata dalla Basic Auth
/// legacy usata ovunque il resto: gli endpoint nativi v3 (es.
/// `/v3/exam-sessions`) richiedono `POST /v3/auth/sessions` prima, con le
/// stesse credenziali d'ateneo, poi `Authorization: Bearer <accessToken>`.
///
/// Il token vive solo in memoria per la durata dell'app (niente storage:
/// si rinnova da solo rifacendo login se il gateway lo rifiuta, come già
/// fa ApiClient per la API key). Tenuto per username: un cambio di account
/// nella stessa sessione app (es. da docente a studente durante un test)
/// non deve riusare il token di un altro utente — prima capitava, e la
/// chiamata falliva silenziosamente facendo scattare inutilmente i
/// percorsi di riserva più lenti.
class V3SessionClient {
  V3SessionClient._();

  static String? _username;
  static String? _accessToken;
  static Future<String>? _pendingLogin;

  static Future<String> _login(String username, String password) async {
    final url = Uri.parse('${AppConfig.baseUrl}/v3/auth/sessions');
    final response = await ApiClient.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      AppLogger.error(
        'V3_SESSION login fallito: status=${response.statusCode} body=${response.body}',
      );
      throw Exception(
          'Login sessione v3 fallito (status ${response.statusCode})');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final token = data['accessToken'] as String?;
    if (token == null || token.isEmpty) {
      throw Exception('Risposta di login v3 priva di accessToken');
    }
    _username = username;
    _accessToken = token;
    return token;
  }

  /// Ritorna un accessToken valido, rifacendo login solo se serve (nessuna
  /// chiamata di rete se già presente in memoria da una richiesta precedente
  /// nella stessa sessione app, PER LO STESSO utente).
  static Future<String> ensureAccessToken(String username, String password) {
    if (_accessToken != null && _username == username) {
      return Future.value(_accessToken!);
    }
    if (_username != null && _username != username) {
      // Cambio account: il token in memoria appartiene a un altro utente,
      // non va mai usato per questo.
      _accessToken = null;
    }
    // Più chiamate in parallelo durante il primo caricamento non devono
    // fare N login separati: se ne condivide uno solo in corso.
    return _pendingLogin ??= _login(username, password).whenComplete(() {
      _pendingLogin = null;
    });
  }

  /// Da chiamare se il gateway rifiuta il token (scaduto/non più valido):
  /// il prossimo [ensureAccessToken] rifà login da zero.
  static void invalidate() {
    _accessToken = null;
  }
}
