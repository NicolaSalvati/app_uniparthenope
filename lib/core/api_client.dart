import 'dart:convert';

import 'package:appuniparthenope/core/app_config.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// Wrapper condiviso su [http] che gestisce da solo la API key del gateway
/// v3: la richiede se manca, la rinnova se il server la rifiuta, e la
/// allega a ogni richiesta. I service continuano a chiamare `.get`/`.post`
/// esattamente come facevano con `http` diretto — cambia solo l'import.
///
/// La key del gateway è volutamente effimera lato server (vive in RAM,
/// sparisce ad ogni riavvio del container): per questo qui viene sempre
/// ri-richiesta in automatico invece di trattarla come un valore fisso.
class ApiClient {
  ApiClient._();

  static const _storage = FlutterSecureStorage();
  static const _apiKeyStorageKey = 'v3_gateway_api_key';

  static String? _cachedApiKey;
  static Future<String>? _pendingKeyRequest;

  static Future<String> _ensureApiKey() async {
    if (_cachedApiKey != null) return _cachedApiKey!;

    final stored = await _storage.read(key: _apiKeyStorageKey);
    if (stored != null && stored.isNotEmpty) {
      _cachedApiKey = stored;
      return stored;
    }

    return _requestNewApiKey();
  }

  static Future<String> _requestNewApiKey() {
    // Se più richieste falliscono in parallelo, ne facciamo partire una
    // sola invece di bombardare /v3/api-keys con richieste duplicate.
    return _pendingKeyRequest ??= _doRequestNewApiKey().whenComplete(() {
      _pendingKeyRequest = null;
    });
  }

  static Future<String> _doRequestNewApiKey() async {
    final url = Uri.parse('${AppConfig.baseUrl}/v3/api-keys');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'owner': 'appuniparthenope-mobile'}),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      AppLogger.error(
        'API_CLIENT impossibile ottenere una API key: '
        'status=${response.statusCode} body=${response.body}',
      );
      throw Exception('Impossibile ottenere una API key dal gateway');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final apiKey = data['apiKey'] as String?;
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('Risposta del gateway priva di apiKey');
    }

    _cachedApiKey = apiKey;
    await _storage.write(key: _apiKeyStorageKey, value: apiKey);
    AppLogger.info('API_CLIENT nuova API key ottenuta e salvata');
    return apiKey;
  }

  static bool _looksLikeApiKeyError(http.Response response) {
    if (response.statusCode != 401) return false;
    // Distinguiamo l'errore di API key da un 401 di credenziali utente
    // sbagliate (stesso status code, motivo diverso) guardando il "code"
    // nel body dell'errore, che il gateway restituisce sempre.
    return response.body.contains('api_key_required') ||
        response.body.contains('invalid_api_key');
  }

  static Future<Map<String, String>> _withApiKey(
      Map<String, String>? headers) async {
    final merged = {...?headers};
    if (AppConfig.useV3Gateway) {
      merged['X-API-Key'] = await _ensureApiKey();
    }
    return merged;
  }

  static Future<http.Response> get(Uri url,
      {Map<String, String>? headers}) async {
    final response = await http.get(url, headers: await _withApiKey(headers));

    if (AppConfig.useV3Gateway && _looksLikeApiKeyError(response)) {
      _cachedApiKey = null;
      await _storage.delete(key: _apiKeyStorageKey);
      final retryHeaders = await _withApiKey(headers);
      return http.get(url, headers: retryHeaders);
    }

    return response;
  }

  static Future<http.Response> post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) async {
    final response = await http.post(
      url,
      headers: await _withApiKey(headers),
      body: body,
      encoding: encoding,
    );

    if (AppConfig.useV3Gateway && _looksLikeApiKeyError(response)) {
      _cachedApiKey = null;
      await _storage.delete(key: _apiKeyStorageKey);
      final retryHeaders = await _withApiKey(headers);
      return http.post(url,
          headers: retryHeaders, body: body, encoding: encoding);
    }

    return response;
  }

  static Future<http.Response> patch(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) async {
    final response = await http.patch(
      url,
      headers: await _withApiKey(headers),
      body: body,
      encoding: encoding,
    );

    if (AppConfig.useV3Gateway && _looksLikeApiKeyError(response)) {
      _cachedApiKey = null;
      await _storage.delete(key: _apiKeyStorageKey);
      final retryHeaders = await _withApiKey(headers);
      return http.patch(url,
          headers: retryHeaders, body: body, encoding: encoding);
    }

    return response;
  }

  static Future<http.Response> delete(Uri url,
      {Map<String, String>? headers}) async {
    final response =
        await http.delete(url, headers: await _withApiKey(headers));

    if (AppConfig.useV3Gateway && _looksLikeApiKeyError(response)) {
      _cachedApiKey = null;
      await _storage.delete(key: _apiKeyStorageKey);
      final retryHeaders = await _withApiKey(headers);
      return http.delete(url, headers: retryHeaders);
    }

    return response;
  }
}
