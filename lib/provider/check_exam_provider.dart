import 'dart:async';

import 'package:appuniparthenope/core/appelli_cache_locale.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/core/result.dart';
import 'package:appuniparthenope/core/service_locator.dart';
import 'package:appuniparthenope/service/api_checkexam_service.dart';
import 'package:flutter/material.dart';
import '../utilityFunctions/date_parsing.dart';
import '../model/studentService/check_appello_data.dart';
import '../model/studentService/student_course_data.dart';

class CheckDateExamProvider extends ChangeNotifier {
  final ApiCheckExamService _apiService = getIt<ApiCheckExamService>();
  /// Durata della copia in memoria degli appelli.
  ///
  /// Il precarico avviene una volta sola, all'ingresso nell'area studente:
  /// per tutta la permanenza nell'app i dati restano validi e la bacheca si
  /// apre senza attese. Il dato viene comunque rinfrescato subito dopo una
  /// prenotazione o una cancellazione, e a richiesta con il trascinamento
  /// verso il basso.
  static const Duration _appelliCacheTtl = Duration(minutes: 30);
  _CachedAppelliPayload? _cachedPayload;

  /// Caricamento appelli attualmente in volo: piu' chiamate concorrenti con
  /// la stessa chiave condividono lo stesso Future invece di duplicare le
  /// richieste di rete.
  Future<Result<List<CheckAppello>>>? _richiestaInCorso;
  String? _chiaveRichiestaInCorso;

  List<CheckAppello> _allAppelliStudent = [];
  List<CheckAppello> get allAppelliStudent => _allAppelliStudent;

  /// Vero quando all'ultimo elenco ricevuto mancava qualche insegnamento.
  ///
  /// Un elenco cosi' non e' attendibile: non viene conservato in nessuna
  /// copia e viene richiesto di nuovo alla prima occasione.
  bool _elencoParziale = false;
  bool get elencoParziale => _elencoParziale;

  /// Vero quando la bacheca ha gia' un elenco completo da mostrare.
  ///
  /// La schermata lo interroga per decidere se puo' disegnare subito
  /// l'elenco invece di far partire un caricamento. Un elenco parziale non
  /// conta come pronto, cosi' la bacheca lo rimpiazza appena puo'.
  bool get appelliPronti => _allAppelliStudent.isNotEmpty && !_elencoParziale;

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

    final inCorso = _richiestaInCorso;
    if (inCorso != null && _chiaveRichiestaInCorso == cacheKey) {
      return inCorso;
    }

    // Prima di andare in rete si mostra l'ultimo elenco salvato sul
    // telefono: la bacheca e' subito leggibile e l'aggiornamento avviene
    // dietro, in silenzio.
    if (_allAppelliStudent.isEmpty) {
      await _mostraCopiaLocale(userId: userId, cdsId: cdsId);
    }

    final richiesta = _eseguiFetchAppelli(
      userId: userId,
      password: password,
      cdsId: cdsId,
      courseList: courseList,
      cacheKey: cacheKey,
      forceRefresh: forceRefresh,
    );
    _richiestaInCorso = richiesta;
    _chiaveRichiestaInCorso = cacheKey;
    try {
      return await richiesta;
    } finally {
      if (identical(_richiestaInCorso, richiesta)) {
        _richiestaInCorso = null;
        _chiaveRichiestaInCorso = null;
      }
    }
  }

  /// Esecuzione effettiva del caricamento appelli: rete, cache e stato.
  Future<Result<List<CheckAppello>>> _eseguiFetchAppelli({
    required String userId,
    required String password,
    required int cdsId,
    required List<CourseInfo> courseList,
    required String cacheKey,
    required bool forceRefresh,
  }) async {
    // Il caricamento si dichiara solo quando non c'e' nulla da mostrare: un
    // aggiornamento che parte con l'elenco gia' pieno avviene in silenzio,
    // senza sostituire la lista con una rotella.
    _isLoading = _allAppelliStudent.isEmpty;
    _errorMessage = null;
    _warningMessage = null;
    notifyListeners();

    try {
      final result = await _apiService.getAppelliStudent(
        userId: userId,
        password: password,
        cdsId: cdsId,
        courseList: courseList,
        forzaAggiornamento: forceRefresh,
      );

      if (result.isSuccess) {
        final response = result.data!;
        _lastFetchSummary = response.summary;

        // Un elenco a cui manca qualche insegnamento e' provvisorio: si
        // mostra con un avviso, ma non si conserva ne' in memoria ne' sul
        // telefono, altrimenti resterebbe congelato per ore.
        _elencoParziale = response.summary.error500Courses > 0 ||
            response.summary.errorOtherCourses > 0;

        if (_elencoParziale) {
          _warningMessage =
              'Alcuni insegnamenti non sono verificabili ora, riprova più tardi.';
          _cachedPayload = null;
          unawaited(AppelliCacheLocale.svuota(userId: userId, cdsId: cdsId));
        } else {
          _cachedPayload = _CachedAppelliPayload(
            cacheKey: cacheKey,
            appelli: List<CheckAppello>.from(response.appelli),
            summary: response.summary,
            warningMessage: _warningMessage,
            savedAt: DateTime.now(),
          );
          unawaited(AppelliCacheLocale.salva(
            userId: userId,
            cdsId: cdsId,
            appelli: response.appelli,
          ));
        }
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

      // Trova il corso corrispondente all'adId per ottenere l'adsceId.
      // Se non c'e' (AD mutuato, oppure appello arrivato dal gateway con un
      // ad_id che non compare nel libretto) NON si lancia piu' un'eccezione:
      // si prenota con adsceId=0, altrimenti lo studente vedrebbe un errore
      // generico su un appello perfettamente prenotabile su Esse3.
      CourseInfo? course;
      for (final c in courseList) {
        if (c.adId == adId) {
          course = c;
          break;
        }
      }
      if (course == null) {
        AppLogger.warning(
            '🎓 Nessun insegnamento in libretto con adId=$adId: prenoto con adsceId=0');
      } else {
        AppLogger.info(
            '🎓 Corso trovato: ${course.nome} (adId=${course.adId}, adsceId=${course.adsceId})');
      }

      final result = await _apiService.bookExamAppello(
        userId: userId,
        password: password,
        cdsId: cdsId,
        adId: adId,
        appId: appId,
        adsceId: course?.adsceId ?? 0,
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
      // Stessa logica della prenotazione: l'assenza dell'AD dal libretto non
      // deve impedire la cancellazione.
      CourseInfo? course;
      for (final c in courseList) {
        if (c.adId == adId) {
          course = c;
          break;
        }
      }

      final result = await _apiService.cancelExamReservation(
        userId: userId,
        password: password,
        cdsId: cdsId,
        adId: adId,
        appId: appId,
        stuId: stuId,
        adsceId: course?.adsceId ?? 0,
        dettaglioTratto: dettaglioTratto,
      );

      return result;
    } catch (e) {
      AppLogger.error('Errore in cancelExamReservation', e);
      return Result.failure('Errore imprevisto: $e');
    }
  }

  void setAllAppelliStudent(List<CheckAppello> appelli) {
    // Nessun filtro: si mostrano tutti gli appelli restituiti dall'API,
    // esattamente come su Esse3. Si toglie solo il doppione esatto
    // (stesso adId + stesso appId), che puo' arrivare quando lo stesso
    // appello e' agganciato a piu' insegnamenti del libretto.
    _allAppelliStudent = _rimuoviDoppioni(appelli);
    _sortAppelliByDate();
    _updateSummaryWithStateFiltering();
    notifyListeners();
  }

  /// Elimina i doppioni esatti mantenendo l'ordine di arrivo.
  List<CheckAppello> _rimuoviDoppioni(List<CheckAppello> appelli) {
    final visti = <String>{};
    final unici = <CheckAppello>[];
    for (final a in appelli) {
      final chiave = '${a.adId ?? ''}-${a.appId ?? ''}';
      if (a.adId == null || a.appId == null || visti.add(chiave)) {
        unici.add(a);
      }
    }
    return unici;
  }

  /// Ordina per data d'esame crescente (il piu' vicino in alto).
  ///
  /// Prima si tentava `DateTime.parse` e poi `DateFormat('yyyy/MM/dd HH:mm')`:
  /// con le date Esse3 in `dd/MM/yyyy` fallivano entrambi e il comparatore
  /// restituiva sempre 0, quindi l'elenco NON era ordinato affatto.
  void _sortAppelliByDate() {
    if (_allAppelliStudent.length < 2) return;
    _allAppelliStudent.sort((a, b) {
      final dataA = parseEsse3Date(a.dataEsame) ?? parseEsse3Date(a.dataFine);
      final dataB = parseEsse3Date(b.dataEsame) ?? parseEsse3Date(b.dataFine);
      if (dataA == null && dataB == null) return 0;
      if (dataA == null) return 1; // senza data in fondo
      if (dataB == null) return -1;
      return dataA.compareTo(dataB);
    });
  }

  /// Disegna subito l'ultimo elenco salvato sul telefono.
  ///
  /// Serve al primo ingresso nella bacheca dopo un riavvio dell'app: al
  /// posto della rotella si vedono gli appelli dell'ultima volta, sostituiti
  /// appena il gateway risponde. Se la copia non c'e', e' scaduta o nel
  /// frattempo sono arrivati dati veri, non fa nulla.
  Future<void> _mostraCopiaLocale({
    required String userId,
    required int cdsId,
  }) async {
    final salvati = await AppelliCacheLocale.leggi(userId: userId, cdsId: cdsId);
    if (salvati == null || salvati.isEmpty || _allAppelliStudent.isNotEmpty) {
      return;
    }
    setAllAppelliStudent(salvati);
  }

  void clearAppelli() {
    _cachedPayload = null;
    _elencoParziale = false;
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
    // Valore assoluto, non incrementale: sommando anche il campo precedente
    // il contatore cresceva a ogni chiamata.
    final discardedForState = summary.totalReceivedWithStatoNonP;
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
