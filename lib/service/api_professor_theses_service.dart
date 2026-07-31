import 'dart:convert';

import 'package:appuniparthenope/core/api_client.dart';
import 'package:appuniparthenope/core/app_config.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/core/result.dart';
import 'package:appuniparthenope/core/v3_session_client.dart';
import 'package:http/http.dart' as http;

/// Tesi di laurea/dottorato assegnate al docente (relatore/correlatore/
/// tutor), via `/v3/professors/me/theses`. Sola lettura.
class ProfessorThesesService {
  String get _baseUrl => '${AppConfig.baseUrl}/v3/professors/me/theses';

  Future<Result<List<Map<String, dynamic>>>> list({
    required String userId,
    required String password,
  }) async {
    try {
      var token = await V3SessionClient.ensureAccessToken(userId, password);
      Future<http.Response> chiama(String t) => ApiClient.get(
          Uri.parse(_baseUrl), headers: {'Authorization': 'Bearer $t'});
      var response = await chiama(token);
      if (response.statusCode == 401) {
        V3SessionClient.invalidate();
        token = await V3SessionClient.ensureAccessToken(userId, password);
        response = await chiama(token);
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final items =
            (body['items'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
        return Result.success(items);
      }
      AppLogger.error(
          'PROFESSOR_THESES list fallito: status=${response.statusCode} body=${response.body}');
      String message = 'Errore ${response.statusCode}';
      try {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        message = (body['detail'] as String?) ?? (body['title'] as String?) ?? message;
      } catch (_) {}
      return Result.failure(message);
    } catch (e, stackTrace) {
      AppLogger.error('Errore in ProfessorThesesService.list', e, stackTrace);
      return Result.failure('Errore durante il caricamento delle tesi: $e');
    }
  }
}
