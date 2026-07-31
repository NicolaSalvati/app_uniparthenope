import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/core/result.dart';
import 'package:appuniparthenope/core/service_locator.dart';
import 'package:appuniparthenope/service/api_checkexam_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../model/studentService/check_appello_data.dart';
import '../model/studentService/student_course_data.dart';

class CheckDateExamProvider extends ChangeNotifier {
  final ApiCheckExamService _apiService = getIt<ApiCheckExamService>();
  static const Duration _appelliCacheTtl = Duration(seconds: 45);
  _CachedAppelliPayload? _cachedPayload;

  List<CheckAppello> _allAppelliStudent = [];
  List<CheckAppello> get allAppelliStudent => _allAppelliStudent;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;
  String? _warningMessage;
  String? get warningMessage => _warningMessage;
  AppelliFetchSummary? _lastFetchSummary;
  AppelliFetchSummary? get lastFetchSummary => _lastFetchSummary;

  Map<String, List<CheckAppello>> get groupedAppelliByExam {
    final Map<String, List<CheckAppello>> grouped = {};

    for (final appello in _allAppelliStudent) {
      final examName = (appello.esame ?? 'Esame').trim();
      grouped.putIfAbsent(examName, () => []).add(appello);
    }

    final sortedEntries = grouped.entries.toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));

    return Map<String, List<CheckAppello>>.fromEntries(sortedEntries);
  }

  /// Carica tutti gli appelli disponibili per lo studente
  ///
  /// Questo metodo sostituisce il controller eliminando il layer ridondante
  Future<Result<List<CheckAppello>>> fetchAllAppelliStudent({
    required String userId,
    required String password,
    required int cdsId,
    required List<CourseInfo> courseList,
    bool forceRefresh = false,
  }) async {
    final cacheKey = _buildCacheKey(
      userId: userId,
      cdsId: cdsId,
      courseList: courseList,
    );
    final cachedPayload = !forceRefresh ? _cachedPayload : null;
    if (cachedPayload != null &&
        cachedPayload.cacheKey == cacheKey &&
        DateTime.now().difference(cachedPayload.savedAt) <= _appelliCacheTtl) {
      _errorMessage = null;
      _warningMessage = cachedPayload.warningMessage;
      _lastFetchSummary = cachedPayload.summary;
      setAllAppelliStudent(List<CheckAppello>.from(cachedPayload.appelli));
      return Result.success(_allAppelliStudent);
    }

    _isLoading = true;
    _errorMessage = null;
    _warningMessage = null;
    _lastFetchSummary = null;
    notifyListeners();

    try {
      final result = await _apiService.getAppelliStudent(
        userId: userId,
        password: password,
        cdsId: cdsId,
        courseList: courseList,
      );

      if (result.isSuccess) {
        final response = result.data!;
        _lastFetchSummary = response.summary;
        if (response.summary.error500Courses > 0) {
          _warningMessage =
              'Alcuni insegnamenti non sono verificabili ora, riprova più tardi.';
        }
        _cachedPayload = _CachedAppelliPayload(
          cacheKey: cacheKey,
          appelli: List<CheckAppello>.from(response.appelli),
          summary: response.summary,
          warningMessage: _warningMessage,
          savedAt: DateTime.now(),
        );
        setAllAppelliStudent(response.appelli);
        _isLoading = false;
        notifyListeners();
        return Result.success(response.appelli);
      } else {
        _errorMessage = result.errorMessage;
        _isLoading = false;
        notifyListeners();
        return Result.failure(result.errorMessage!);
      }
    } catch (e) {
      AppLogger.error('Errore in fetchAllAppelliStudent', e);
      _errorMessage = 'Errore imprevisto: $e';
      _isLoading = false;
      notifyListeners();
      return Result.failure(_errorMessage!);
    }
  }

  /// Prenota un appello d'esame
  ///
  /// Passa tutti i dati necessari dal dettaglioTratto per calcolare l'anno di sessione
  Future<Result<bool>> bookExamAppello({
    required String userId,
    required String password,
    required int cdsId,
    required int adId,
    required int appId,
    required Map<String, dynamic>
        dettaglioTratto, // Dati completi della carriera
    required List<CourseInfo> courseList,
  }) async {
    try {
      AppLogger.info('🔵 PROVIDER: bookExamAppello chiamato');
      AppLogger.info('   - userId: $userId');
      AppLogger.info('   - cdsId: $cdsId');
      AppLogger.info('   - adId: $adId');
      AppLogger.info('   - appId: $appId');
      AppLogger.info('   - courseList length: ${courseList.length}');
      AppLogger.info('   - dettaglioTratto keys: ${dettaglioTratto.keys}');

      // Trova il corso corrispondente all'adId per ottenere l'adsceId
      final course = courseList.firstWhere(
        (c) => c.adId == adId,
        orElse: () => throw Exception(
            'Corso con adId=$adId non trovato nella lista corsi'),
      );

      AppLogger.info('🎓 Corso trovato:');
      AppLogger.info('   - Nome: ${course.nome}');
      AppLogger.info('   - adId: ${course.adId}');
      AppLogger.info('   - adsceId: ${course.adsceId}');

      final result = await _apiService.bookExamAppello(
        userId: userId,
        password: password,
        cdsId: cdsId,
        adId: adId,
        appId: appId,
        adsceId: course.adsceId,
        dettaglioTratto: dettaglioTratto,
        notaStu: "",
      );

      AppLogger.info('🔵 PROVIDER: Risultato ricevuto dal service');
      AppLogger.info('   - isSuccess: ${result.isSuccess}');
      AppLogger.info('   - errorMessage: ${result.errorMessage}');

      if (result.isSuccess) {
        // Ricarica gli appelli dopo la prenotazione riuscita
        AppLogger.info('Prenotazione riuscita, ricarico gli appelli...');
        await fetchAllAppelliStudent(
          userId: userId,
          password: password,
          cdsId: cdsId,
          courseList: courseList,
          forceRefresh: true,
        );
      }

      return result;
    } catch (e) {
      AppLogger.error('Errore in bookExamAppello', e);
      return Result.failure('Errore imprevisto: $e');
    }
  }

  /// Cancella una prenotazione a un appello d'esame.
  Future<Result<bool>> cancelExamReservation({
    required String userId,
    required String password,
    required int cdsId,
    required int adId,
    required int appId,
    required int stuId,
    required Map<String, dynamic> dettaglioTratto,
    required List<CourseInfo> courseList,
  }) async {
    try {
      final course = courseList.firstWhere(
        (c) => c.adId == adId,
        orElse: () => throw Exception(
            'Corso con adId=$adId non trovato nella lista corsi'),
      );

      final result = await _apiService.cancelExamReservation(
        userId: userId,
        password: password,
        cdsId: cdsId,
        adId: adId,
        appId: appId,
        stuId: stuId,
        adsceId: course.adsceId,
        dettaglioTratto: dettaglioTratto,
      );

      return result;
    } catch (e) {
      AppLogger.error('Errore in cancelExamReservation', e);
      return Result.failure('Errore imprevisto: $e');
    }
  }

  void setAllAppelliStudent(List<CheckAppello> appelli) {
    _allAppelliStudent = appelli;
    // Nessun filtro: si mostrano tutti gli appelli restituiti dall'API,
    // esattamente come su Esse3.
    _sortAppelliByDate();
    _updateSummaryWithStateFiltering();
    notifyListeners();
  }

  void _sortAppelliByDate() {
    if (_allAppelliStudent.isNotEmpty) {
      _allAppelliStudent.sort((a, b) {
        final String? dateAStr = a.dataFine ?? a.dataEsame;
        final String? dateBStr = b.dataFine ?? b.dataEsame;
        if (dateAStr == null || dateBStr == null) return 0;

        // Prova il parsing automatico ISO, fallback a altri formati se necessario
        DateTime? dateA, dateB;
        try {
          dateA = DateTime.parse(dateAStr);
        } catch (_) {
          try {
            dateA = DateFormat('yyyy/MM/dd HH:mm').parse(dateAStr);
          } catch (_) {
            dateA = null;
          }
        }
        try {
          dateB = DateTime.parse(dateBStr);
        } catch (_) {
          try {
            dateB = DateFormat('yyyy/MM/dd HH:mm').parse(dateBStr);
          } catch (_) {
            dateB = null;
          }
        }
        if (dateA == null || dateB == null) return 0;

        // Dal più vicino al più lontano (ascendente)
        return dateA.compareTo(dateB);
      });
    }
  }

  void clearAppelli() {
    _cachedPayload = null;
    _allAppelliStudent = [];
    _errorMessage = null;
    _warningMessage = null;
    _lastFetchSummary = null;
    _isLoading = false;
    notifyListeners();
  }

  void _updateSummaryWithStateFiltering() {
    final summary = _lastFetchSummary;
    if (summary == null) return;
    final discardedForState = summary.totalReceivedWithStatoNonP +
        summary.discardedForNonPrenotabileState;
    _lastFetchSummary = AppelliFetchSummary(
      totalCourses: summary.totalCourses,
      successCourses: summary.successCourses,
      noAppelliCourses: summary.noAppelliCourses,
      error500Courses: summary.error500Courses,
      errorOtherCourses: summary.errorOtherCourses,
      totalAppelliShown: _allAppelliStudent.length,
      totalReceivedWithStatoP: summary.totalReceivedWithStatoP,
      totalReceivedWithStatoNonP: summary.totalReceivedWithStatoNonP,
      discardedForNonPrenotabileState: discardedForState,
      failed500CourseNames: summary.failed500CourseNames,
      diagnostics: summary.diagnostics,
    );
  }

  String _buildCacheKey({
    required String userId,
    required int cdsId,
    required List<CourseInfo> courseList,
  }) {
    final coursesSignature = courseList
        .map((course) => '${course.adId}:${course.adsceId}:${course.nome}')
        .join('|');
    return '$userId::$cdsId::$coursesSignature';
  }
}

class _CachedAppelliPayload {
  const _CachedAppelliPayload({
    required this.cacheKey,
    required this.appelli,
    required this.summary,
    required this.warningMessage,
    required this.savedAt,
  });

  final String cacheKey;
  final List<CheckAppello> appelli;
  final AppelliFetchSummary? summary;
  final String? warningMessage;
  final DateTime savedAt;
}
