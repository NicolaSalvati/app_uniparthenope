import 'dart:convert';

import 'package:appuniparthenope/core/api_client.dart';
import 'package:appuniparthenope/core/app_config.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/core/result.dart';
import 'package:appuniparthenope/core/v3_session_client.dart';
import 'package:http/http.dart' as http;

/// Piano di studi con esiti (voto/stato/crediti) via `/v3/students/me/plan`.
///
/// Sostituisce il giro precedente — un `checkExams` alla volta per ogni
/// insegnamento — con un'unica chiamata: gli esiti mancanti li legge in
/// parallelo il gateway stesso, non più il device uno dopo l'altro.
class ApiStudentPlanService {
  String get _baseUrl => '${AppConfig.baseUrl}/v3/students/me/plan';

  Future<Result<List<Map<String, dynamic>>>> plan({
    required String userId,
    required String password,
  }) async {
    try {
      Future<http.Response> chiama(String token) => ApiClient.get(
          Uri.parse(_baseUrl), headers: {'Authorization': 'Bearer $token'});

      var token = await V3SessionClient.ensureAccessToken(userId, password);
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
          'STUDENT_PLAN fallito: status=${response.statusCode} body=${response.body}');
      String message = 'Errore ${response.statusCode}';
      try {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        message = (body['detail'] as String?) ?? (body['title'] as String?) ?? message;
      } catch (_) {}
      return Result.failure(message);
    } catch (e, stackTrace) {
      AppLogger.error('Errore in ApiStudentPlanService.plan', e, stackTrace);
      return Result.failure('Errore durante il caricamento del piano di studi: $e');
    }
  }
}
