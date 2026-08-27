import 'dart:convert';

import 'package:appuniparthenope/core/api_client.dart';
import 'package:appuniparthenope/core/app_config.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/core/result.dart';
import 'package:appuniparthenope/core/v3_session_client.dart';
import 'package:http/http.dart' as http;

/// Servizio di TEST per le nuove API `/v3/professors/me/exam-sessions`
/// (creazione/modifica appelli docente). Pensato per verificare il flusso
/// con credenziali docente reali sul gateway v3 prima di rifinirne la UX:
/// espone la risposta grezza del gateway invece di un modello dedicato.
///
/// Stessa filosofia di [ApiClient] e di `_fetchExamSessionsV3` in
/// `api_checkexam_service.dart`: Bearer ottenuto da [V3SessionClient],
/// retry-once se il token risulta scaduto/rifiutato.
class ProfessorExamSessionsService {
  String get _professorsBaseUrl => '${AppConfig.baseUrl}/v3/professors/me';
  String get _baseUrl => '$_professorsBaseUrl/exam-sessions';

  Future<http.Response> _chiama(
    String userId,
    String password,
    Future<http.Response> Function(String token) esegui,
  ) async {
    var token = await V3SessionClient.ensureAccessToken(userId, password);
    var response = await esegui(token);

    if (response.statusCode == 401) {
      V3SessionClient.invalidate();
      token = await V3SessionClient.ensureAccessToken(userId, password);
      response = await esegui(token);
    }
    return response;
  }

  Result<Map<String, dynamic>> _risultato(http.Response response, String op) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return const Result.success({});
      return Result.success(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    AppLogger.error(
        'PROFESSOR_EXAM_SESSIONS $op fallito: status=${response.statusCode} body=${response.body}');
    String message = 'Errore ${response.statusCode}';
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      message = (body['detail'] as String?) ?? (body['title'] as String?) ?? message;
    } catch (_) {
      // corpo non JSON: si tiene il messaggio generico sopra
    }
    return Result.failure(message);
  }

  /// Insegnamenti del docente su tutti gli anni accademici, con
  /// cdsId/adId/aaId gia' pronti — non serve indovinare l'aaId "giusto"
  /// come con la vecchia API v1 `professor/getCourses/{aaId}`.
  Future<Result<List<Map<String, dynamic>>>> teachings({
    required String userId,
    required String password,
  }) async {
    try {
      final response = await _chiama(userId, password, (token) {
        return ApiClient.get(Uri.parse('$_professorsBaseUrl/teachings'),
            headers: {'Authorization': 'Bearer $token'});
      });
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final items =
            (body['items'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
        return Result.success(items);
      }
      return _risultato(response, 'teachings')
          .map((_) => const <Map<String, dynamic>>[]);
    } catch (e, stackTrace) {
      AppLogger.error('Errore in ProfessorExamSessionsService.teachings', e, stackTrace);
      return Result.failure('Errore durante il caricamento degli insegnamenti: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> list({
    required String userId,
    required String password,
    required int cdsId,
    required int adId,
    required int aaId,
    String visibility = 'all',
  }) async {
    try {
      final response = await _chiama(userId, password, (token) {
        final url = Uri.parse(
            '$_baseUrl?cdsId=$cdsId&adId=$adId&aaId=$aaId&visibility=$visibility');
        return ApiClient.get(url, headers: {'Authorization': 'Bearer $token'});
      });
      return _risultato(response, 'list');
    } catch (e, stackTrace) {
      AppLogger.error('Errore in ProfessorExamSessionsService.list', e, stackTrace);
      return Result.failure('Errore durante il caricamento degli appelli: $e');
    }
  }

  /// Campi e opzioni realmente ammesse da ESSE3 per l'insegnamento indicato
  /// (tipo esame, partizionamento, riservato al docente...): usato per le
  /// "opzioni avanzate" del form, con i valori veri invece di indovinarli.
  Future<Result<Map<String, dynamic>>> formFields({
    required String userId,
    required String password,
    required int cdsId,
    required int adId,
    required int aaId,
    String tipoProva = 'PF',
    int? appId,
  }) async {
    try {
      final query = {
        'cdsId': '$cdsId',
        'adId': '$adId',
        'aaId': '$aaId',
        'tipoProva': tipoProva,
        if (appId != null) 'appId': '$appId',
      };
      final response = await _chiama(userId, password, (token) {
        final url = Uri.parse('$_baseUrl/form')
            .replace(queryParameters: query);
        return ApiClient.get(url, headers: {'Authorization': 'Bearer $token'});
      });
      return _risultato(response, 'formFields');
    } catch (e, stackTrace) {
      AppLogger.error('Errore in ProfessorExamSessionsService.formFields', e, stackTrace);
      return Result.failure('Errore durante il caricamento dei campi del modulo: $e');
    }
  }

  /// Studenti iscritti a un appello (matricola, nominativo, esito...).
  Future<Result<Map<String, dynamic>>> enrollments({
    required String userId,
    required String password,
    required int appId,
    required int cdsId,
    required int adId,
    required int aaId,
  }) async {
    try {
      final response = await _chiama(userId, password, (token) {
        final url = Uri.parse('$_baseUrl/$appId/enrollments').replace(
            queryParameters: {'cdsId': '$cdsId', 'adId': '$adId', 'aaId': '$aaId'});
        return ApiClient.get(url, headers: {'Authorization': 'Bearer $token'});
      });
      return _risultato(response, 'enrollments');
    } catch (e, stackTrace) {
      AppLogger.error('Errore in ProfessorExamSessionsService.enrollments', e, stackTrace);
      return Result.failure('Errore durante il caricamento degli iscritti: $e');
    }
  }

  /// PDF ufficiale "Iscritti appello - Dettaglio" generato da ESSE3 stesso
  /// (stessa intestazione delle stampe ufficiali dell'Ateneo).
  Future<Result<List<int>>> enrollmentsPdf({
    required String userId,
    required String password,
    required int appId,
    required int cdsId,
    required int adId,
    required int aaId,
  }) async {
    try {
      final response = await _chiama(userId, password, (token) {
        final url = Uri.parse('$_baseUrl/$appId/enrollments/pdf').replace(
            queryParameters: {'cdsId': '$cdsId', 'adId': '$adId', 'aaId': '$aaId'});
        return ApiClient.get(url, headers: {'Authorization': 'Bearer $token'});
      });
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return Result.success(response.bodyBytes);
      }
      AppLogger.error(
          'PROFESSOR_EXAM_SESSIONS enrollmentsPdf fallito: status=${response.statusCode}');
      return Result.failure('Errore ${response.statusCode}');
    } catch (e, stackTrace) {
      AppLogger.error('Errore in ProfessorExamSessionsService.enrollmentsPdf', e, stackTrace);
      return Result.failure('Errore durante il download del PDF: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> create({
    required String userId,
    required String password,
    required int cdsId,
    required int adId,
    required int aaId,
    required String tipoProva,
    required Map<String, dynamic> appello,
    String submit = 'save',
  }) async {
    try {
      final body = jsonEncode({
        'cdsId': cdsId,
        'adId': adId,
        'aaId': aaId,
        'tipoProva': tipoProva,
        'appello': appello,
        'submit': submit,
      });
      final response = await _chiama(userId, password, (token) {
        return ApiClient.post(
          Uri.parse(_baseUrl),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: body,
        );
      });
      return _risultato(response, 'create');
    } catch (e, stackTrace) {
      AppLogger.error('Errore in ProfessorExamSessionsService.create', e, stackTrace);
      return Result.failure('Errore durante la creazione dell\'appello: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> update({
    required String userId,
    required String password,
    required int appId,
    required int cdsId,
    required int adId,
    required int aaId,
    required String tipoProva,
    required Map<String, dynamic> appello,
    String submit = 'save',
  }) async {
    try {
      final body = jsonEncode({
        'cdsId': cdsId,
        'adId': adId,
        'aaId': aaId,
        'tipoProva': tipoProva,
        'appello': appello,
        'submit': submit,
      });
      final response = await _chiama(userId, password, (token) {
        return ApiClient.patch(
          Uri.parse('$_baseUrl/$appId'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: body,
        );
      });
      return _risultato(response, 'update');
    } catch (e, stackTrace) {
      AppLogger.error('Errore in ProfessorExamSessionsService.update', e, stackTrace);
      return Result.failure('Errore durante la modifica dell\'appello: $e');
    }
  }

  Future<Result<Map<String, dynamic>>> delete({
    required String userId,
    required String password,
    required int appId,
    required int cdsId,
    required int adId,
    required int aaId,
  }) async {
    try {
      final response = await _chiama(userId, password, (token) {
        final url = Uri.parse(
            '$_baseUrl/$appId?cdsId=$cdsId&adId=$adId&aaId=$aaId');
        return ApiClient.delete(url, headers: {'Authorization': 'Bearer $token'});
      });
      return _risultato(response, 'delete');
    } catch (e, stackTrace) {
      AppLogger.error('Errore in ProfessorExamSessionsService.delete', e, stackTrace);
      return Result.failure('Errore durante la cancellazione dell\'appello: $e');
    }
  }
}
