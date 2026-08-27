import 'dart:convert';
import 'dart:math' as math;
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/core/result.dart';
import 'package:appuniparthenope/model/studentService/student_course_data.dart';
import 'package:appuniparthenope/core/api_client.dart';
import 'package:appuniparthenope/core/app_config.dart';
import 'package:appuniparthenope/core/v3_session_client.dart';
import 'package:appuniparthenope/service/api_student_plan_service.dart';
import 'package:http/http.dart' as http;

import '../model/studentService/check_appello_data.dart';

enum CourseAppelliFetchStatus {
  success,
  noAppelli,
  error500,
  errorOther,
}

class CourseAppelliFetchDiagnostic {
  const CourseAppelliFetchDiagnostic({
    required this.courseName,
    required this.adId,
    required this.adsceId,
    required this.cdsId,
    required this.status,
    required this.statusCode,
    required this.attempts,
    required this.durationMs,
    required this.acceptedCount,
    required this.discardedCount,
  });

  final String courseName;
  final int adId;
  final int adsceId;
  final int cdsId;
  final CourseAppelliFetchStatus status;
  final int statusCode;
  final int attempts;
  final int durationMs;
  final int acceptedCount;
  final int discardedCount;
}

class AppelliFetchSummary {
  const AppelliFetchSummary({
    required this.totalCourses,
    required this.successCourses,
    required this.noAppelliCourses,
    required this.error500Courses,
    required this.errorOtherCourses,
    required this.totalAppelliShown,
    required this.totalReceivedWithStatoP,
    required this.totalReceivedWithStatoNonP,
    required this.discardedForNonPrenotabileState,
    required this.failed500CourseNames,
    required this.diagnostics,
  });

  final int totalCourses;
  final int successCourses;
  final int noAppelliCourses;
  final int error500Courses;
  final int errorOtherCourses;
  final int totalAppelliShown;
  final int totalReceivedWithStatoP;
  final int totalReceivedWithStatoNonP;
  final int discardedForNonPrenotabileState;
  final List<String> failed500CourseNames;
  final List<CourseAppelliFetchDiagnostic> diagnostics;
}

class AppelliFetchResponse {
  const AppelliFetchResponse({
    required this.appelli,
    required this.summary,
  });

  final List<CheckAppello> appelli;
  final AppelliFetchSummary summary;
}

class _CourseFetchAttemptData {
  const _CourseFetchAttemptData({
    required this.identifier,
    required this.status,
    required this.statusCode,
    required this.attempts,
    required this.acceptedCount,
    required this.discardedCount,
    required this.appelli,
  });

  final int identifier;
  final CourseAppelliFetchStatus status;
  final int statusCode;
  final int attempts;
  final int acceptedCount;
  final int discardedCount;
  final List<CheckAppello> appelli;
}

class _CourseFetchOutcome {
  const _CourseFetchOutcome({
    required this.appelli,
    required this.diagnostic,
    required this.status,
    required this.failed500CourseName,
    required this.receivedWithStatoP,
    required this.receivedWithStatoNonP,
  });

  final List<CheckAppello> appelli;
  final CourseAppelliFetchDiagnostic diagnostic;
  final CourseAppelliFetchStatus status;
  final String? failed500CourseName;
  final int receivedWithStatoP;
  final int receivedWithStatoNonP;
}

class ApiCheckExamService {
  final String baseUrl = AppConfig.baseUrl;
  static const int _max500Attempts = 3;
  static const Duration _retryDelay = Duration(milliseconds: 350);

  /// Gli appelli vengono richiesti in parallelo a blocchi di 3 insegnamenti.
  static const int _maxConcurrentCourseRequests = 3;

  /// Ottiene tutti gli appelli disponibili per gli esami dello studente
  ///
  /// Parametri senza BuildContext:
  /// - [userId]: ID utente per autenticazione
  /// - [password]: Password per autenticazione
  /// - [cdsId]: ID corso di studi
  /// - [courseList]: Lista dei corsi dello studente
  Future<Result<AppelliFetchResponse>> getAppelliStudent({
    required String userId,
    required String password,
    required int cdsId,
    required List<CourseInfo> courseList,
    bool forzaAggiornamento = false,
  }) async {
    // Via preferita: una sola richiesta al gateway, che ricava il libretto,
    // interroga Esse3 in parallelo e restituisce gli appelli gia' filtrati.
    if (AppConfig.useV3Gateway && AppConfig.useV3ElencoAppelli) {
      final dalGateway = await _getAppelliDalGateway(
        userId: userId,
        password: password,
        cdsId: cdsId,
        aggiorna: forzaAggiornamento,
      );
      if (dalGateway != null) return dalGateway;
      AppLogger.warning(
          'Elenco appelli v3 non disponibile: si ripiega sui percorsi per insegnamento');
    }

    // Ripiego: il libretto delle carriere fuoricorso puo' essere parziale,
    // percio' l'elenco degli insegnamenti da interrogare unisce libretto e
    // piano di studi.
    final insegnamenti = await _insegnamentiDaInterrogare(
      userId: userId,
      password: password,
      courseList: courseList,
    );

    if (AppConfig.useV3Gateway && AppConfig.useV3ExamSessionsBatch) {
      return _getAppelliStudentV3(
        userId: userId,
        password: password,
        cdsId: cdsId,
        courseList: insegnamenti,
      );
    }
    return _getAppelliStudentLegacy(
      userId: userId,
      password: password,
      cdsId: cdsId,
      courseList: insegnamenti,
    );
  }

  /// Unione tra libretto e piano di studi dello studente.
  ///
  /// Integra gli insegnamenti del piano non ancora superati che non
  /// compaiono nel libretto; se il piano non e' disponibile si prosegue
  /// con il solo libretto.
  Future<List<CourseInfo>> _insegnamentiDaInterrogare({
    required String userId,
    required String password,
    required List<CourseInfo> courseList,
  }) async {
    final piano =
        await ApiStudentPlanService().plan(userId: userId, password: password);
    if (piano.isFailure) {
      AppLogger.warning(
          'Piano di studi non disponibile (${piano.errorMessage}): si usa il solo libretto');
      return courseList;
    }

    final adIdNoti = courseList.map((c) => c.adId).toSet();
    final integrati = <CourseInfo>[...courseList];

    for (final voce in piano.data ?? const <Map<String, dynamic>>[]) {
      final adId = _asInt(voce['ad_id']) ?? _asInt(voce['adId']);
      if (adId == null || adId <= 0 || adIdNoti.contains(adId)) continue;

      final statoDes = (voce['stato_des'] ?? '').toString().toLowerCase();
      final voto = (voce['grade'] ?? '').toString().trim();
      final superata = statoDes.contains('superat') ||
          statoDes.contains('convalid') ||
          voto.isNotEmpty;
      if (superata) continue;

      adIdNoti.add(adId);
      integrati.add(CourseInfo(
        nome: (voce['ad_des'] ?? voce['nome'] ?? voce['description'] ?? '')
            .toString(),
        codice: (voce['ad_cod'] ?? voce['codice'] ?? '').toString(),
        adId: adId,
        cfu: _asDouble(voce['cfu']) ?? _asDouble(voce['peso']) ?? 0,
        annoId: _asInt(voce['anno']) ?? 0,
        adsceId: _asInt(voce['adsce_id']) ?? 0,
        numAppelliPrenotabili: 0,
      ));
    }

    AppLogger.info(
        'Appelli: ${courseList.length} insegnamenti dal libretto + ${integrati.length - courseList.length} dal piano di studi');
    return integrati;
  }

  /// Conversione tollerante a int dei valori numerici delle API.
  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  /// Conversione tollerante a double dei valori numerici delle API.
  static double? _asDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  /// Elenco appelli completo esposto dal gateway v3.
  static const String _percorsoElencoAppelli = '/v3/students/appelli';

  /// Scarica tutti gli appelli con una sola richiesta al gateway.
  ///
  /// Il gateway ricava da se' il libretto della carriera attiva, interroga
  /// Esse3 in parallelo, scarta gli appelli non piu' aperti e ordina il
  /// risultato per data d'esame; all'app resta solo da tradurre la risposta.
  /// E' la via piu' veloce e, a differenza del giro per insegnamento,
  /// restituisce sempre lo stesso numero di appelli.
  ///
  /// Restituisce null quando la richiesta non riesce, per lasciare che il
  /// chiamante ripieghi sui percorsi precedenti.
  Future<Result<AppelliFetchResponse>?> _getAppelliDalGateway({
    required String userId,
    required String password,
    required int cdsId,
    required bool aggiorna,
  }) async {
    // Con `aggiorna` il gateway ignora la propria copia in memoria e torna a
    // interrogare ESSE3: serve al trascinamento verso il basso, che
    // altrimenti riceverebbe per cinque minuti la stessa risposta.
    final indirizzo = Uri.parse('$baseUrl$_percorsoElencoAppelli').replace(
      queryParameters: aggiorna ? const {'aggiorna': 'true'} : null,
    );
    final cronometro = Stopwatch()..start();
    try {
      final risposta = await ApiClient.get(indirizzo, headers: {
        'Authorization':
            'Basic ${base64Encode(utf8.encode('$userId:$password'))}',
        'Accept': 'application/json',
      });

      if (risposta.statusCode != 200) {
        AppLogger.warning(
            'Elenco appelli v3: il gateway ha risposto ${risposta.statusCode}');
        return null;
      }

      final corpo = jsonDecode(risposta.body) as Map<String, dynamic>;
      final appelli = (corpo['appelli'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map((voce) => CheckAppello.fromJson(voce))
          .toList();

      final durataMs = cronometro.elapsedMilliseconds;
      final daCache = corpo['dallaCache'] == true;
      AppLogger.info('Elenco appelli v3: ${appelli.length} appelli in '
          '$durataMs ms (cache del gateway: $daCache)');

      return Result.success(AppelliFetchResponse(
        appelli: appelli,
        summary: _riepilogoDalGateway(
          corpo: corpo,
          appelli: appelli,
          cdsId: cdsId,
          durataMs: durataMs,
        ),
      ));
    } catch (errore) {
      AppLogger.warning('Elenco appelli v3 non riuscito: $errore');
      return null;
    } finally {
      cronometro.stop();
    }
  }

  /// Traduce la diagnostica per insegnamento del gateway nel riepilogo che
  /// la bacheca usa per i suoi contatori e per l'avviso di dati parziali.
  AppelliFetchSummary _riepilogoDalGateway({
    required Map<String, dynamic> corpo,
    required List<CheckAppello> appelli,
    required int cdsId,
    required int durataMs,
  }) {
    final diagnostica = <CourseAppelliFetchDiagnostic>[];

    for (final voce
        in (corpo['insegnamenti'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()) {
      final stato = _asInt(voce['stato']) ?? 0;
      final trovati = _asInt(voce['appelli']) ?? 0;
      diagnostica.add(CourseAppelliFetchDiagnostic(
        courseName: (voce['insegnamento'] ?? '').toString(),
        adId: _asInt(voce['adId']) ?? 0,
        adsceId: _asInt(voce['adsceId']) ?? 0,
        cdsId: _asInt(voce['cdsId']) ?? cdsId,
        status: stato != 200
            ? CourseAppelliFetchStatus.errorOther
            : trovati > 0
                ? CourseAppelliFetchStatus.success
                : CourseAppelliFetchStatus.noAppelli,
        statusCode: stato,
        attempts: 1,
        durationMs: durataMs,
        acceptedCount: trovati,
        discardedCount: _asInt(voce['scaduti']) ?? 0,
      ));
    }

    int quanti(CourseAppelliFetchStatus stato) =>
        diagnostica.where((voce) => voce.status == stato).length;

    // Insegnamenti che ESSE3 non ha voluto restituire: i loro appelli
    // mancano all'appello e la bacheca deve dirlo, invece di mostrare un
    // elenco piu' corto senza spiegazioni.
    final falliti = diagnostica
        .where((voce) => voce.status == CourseAppelliFetchStatus.errorOther)
        .map((voce) => voce.courseName)
        .toList();

    final prenotabili =
        appelli.where((appello) => appello.bookable == true).length;

    return AppelliFetchSummary(
      totalCourses: diagnostica.length,
      successCourses: quanti(CourseAppelliFetchStatus.success),
      noAppelliCourses: quanti(CourseAppelliFetchStatus.noAppelli),
      error500Courses: 0,
      errorOtherCourses: quanti(CourseAppelliFetchStatus.errorOther),
      totalAppelliShown: appelli.length,
      totalReceivedWithStatoP: prenotabili,
      totalReceivedWithStatoNonP: appelli.length - prenotabili,
      discardedForNonPrenotabileState: _asInt(corpo['righeSaltate']) ?? 0,
      failed500CourseNames: falliti,
      diagnostics: diagnostica,
    );
  }

  /// Endpoint batch nativo del gateway v3: `/v3/exam-sessions?adIds=...`.
  /// Un solo round-trip per tutti gli insegnamenti; quelli che il batch
  /// rifiuta con un errore per-AD (tipicamente 403) vengono reinterrogati
  /// uno a uno sul percorso legacy per-corso.
  Future<Result<AppelliFetchResponse>> _getAppelliStudentV3({
    required String userId,
    required String password,
    required int cdsId,
    required List<CourseInfo> courseList,
  }) async {
    if (courseList.isEmpty) {
      return const Result.success(
        AppelliFetchResponse(
          appelli: [],
          summary: AppelliFetchSummary(
            totalCourses: 0,
            successCourses: 0,
            noAppelliCourses: 0,
            error500Courses: 0,
            errorOtherCourses: 0,
            totalAppelliShown: 0,
            totalReceivedWithStatoP: 0,
            totalReceivedWithStatoNonP: 0,
            discardedForNonPrenotabileState: 0,
            failed500CourseNames: [],
            diagnostics: [],
          ),
        ),
      );
    }

    try {
      final adIds = courseList.map((c) => c.adId).toSet().toList();
      final response = await _fetchExamSessionsV3(
        userId: userId,
        password: password,
        adIds: adIds,
      );

      if (response.statusCode != 200) {
        AppLogger.error(
          'V3 exam-sessions batch fallito: status=${response.statusCode} body=${response.body}',
        );
        return Result.failure(
            'Errore durante il caricamento degli appelli (status ${response.statusCode})');
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final items =
          (body['items'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final errors = (body['errors'] as Map<String, dynamic>? ?? {});

      final byAdId = <int, List<CheckAppello>>{};
      int receivedP = 0;
      int receivedNonP = 0;

      for (final item in items) {
        final adId = item['ad_id'] as int?;
        if (adId == null) continue;
        final stato = (item['status'] as String?) ?? '';
        if (stato.toUpperCase() == 'P') {
          receivedP++;
        } else {
          receivedNonP++;
        }
        final appello = CheckAppello(
          esame: item['ad_des'] as String?,
          appId: item['app_id'] as int?,
          adId: adId,
          stato: stato,
          bookable: item['bookable'] as bool?,
          motivoNonPrenotabile: item['reason'] as String?,
          statoDes: (item['bookable'] as bool? ?? false)
              ? 'Prenotabile'
              : (item['reason'] as String? ?? ''),
          docente: item['teacher'] as String?,
          docenteCompleto: item['teacher_full'] as String?,
          numIscritti: item['enrolled_count'] as int?,
          note: item['note'] as String?,
          descrizione: item['description'] as String?,
          dataFine: item['registration_end'] as String?,
          dataInizio: item['registration_start'] as String?,
          dataEsame: item['date'] as String?,
        );
        byAdId.putIfAbsent(adId, () => []).add(appello);
      }

      // Il batch v3 restituisce un numero limitato di sessioni per
      // insegnamento: sulle carriere con molto storico la quota si esaurisce
      // con gli appelli degli anni passati e quelli aperti non arrivano.
      // Il percorso legacy per-corso viene quindi interrogato per tutti gli
      // insegnamenti e i due elenchi vengono fusi.
      final esitiLegacy = await _fetchCourseOutcomesInBatch(
        userId: userId,
        password: password,
        cdsId: cdsId,
        courseList: courseList,
      );

      final allAppelli = <CheckAppello>[];
      final diagnostics = <CourseAppelliFetchDiagnostic>[];
      final failed500CourseNames = <String>[];
      int successCourses = 0;
      int noAppelliCourses = 0;
      int error500Courses = 0;
      int errorOtherCourses = 0;
      int appelliDaV3 = 0;
      int appelliSoloLegacy = 0;
      receivedP = 0;
      receivedNonP = 0;

      for (final course in courseList) {
        final erroreAd =
            errors[course.adId.toString()] as Map<String, dynamic>?;
        final appelliV3 = erroreAd == null
            ? (byAdId[course.adId] ?? const <CheckAppello>[])
            : const <CheckAppello>[];
        final esitoLegacy = esitiLegacy[course.adId];
        final appelliLegacy = esitoLegacy?.appelli ?? const <CheckAppello>[];

        final uniti = _unisciAppelli([appelliV3, appelliLegacy]);
        appelliDaV3 += appelliV3.length;
        appelliSoloLegacy += uniti.length - appelliV3.length;
        allAppelli.addAll(uniti);

        for (final appello in uniti) {
          if (_isPrenotabileState(appello.stato)) {
            receivedP++;
          } else {
            receivedNonP++;
          }
        }

        final statoCorso = _statoCorsoUnito(
          v3Riuscito: erroreAd == null,
          statoLegacy: esitoLegacy?.status,
        );
        switch (statoCorso) {
          case CourseAppelliFetchStatus.success:
            successCourses++;
            break;
          case CourseAppelliFetchStatus.noAppelli:
            noAppelliCourses++;
            break;
          case CourseAppelliFetchStatus.error500:
            error500Courses++;
            failed500CourseNames.add(course.nome);
            break;
          case CourseAppelliFetchStatus.errorOther:
            errorOtherCourses++;
            break;
        }

        diagnostics.add(CourseAppelliFetchDiagnostic(
          courseName: course.nome,
          adId: course.adId,
          adsceId: course.adsceId,
          cdsId: cdsId,
          status: statoCorso,
          statusCode:
              erroreAd == null ? 200 : (esitoLegacy?.diagnostic.statusCode ?? 0),
          attempts: 1 + (esitoLegacy?.diagnostic.attempts ?? 0),
          durationMs: esitoLegacy?.diagnostic.durationMs ?? 0,
          acceptedCount: uniti.length,
          discardedCount: esitoLegacy?.diagnostic.discardedCount ?? 0,
        ));
      }

      allAppelli.sort(_confrontaPerDataEsame);
      final appelliFuturi = allAppelli.where(_appelloNonPassato).length;

      AppLogger.info(
          '\u{1F4CA} Riepilogo fetch appelli (v3 + legacy): totCorsi=${courseList.length}, ok=$successCourses, noAppelli=$noAppelliCourses, error500=$error500Courses, errorOther=$errorOtherCourses, daV3=$appelliDaV3, soloLegacy=$appelliSoloLegacy, ricevutiStatoP=$receivedP, ricevutiStatoNonP=$receivedNonP, appelliFuturi=$appelliFuturi, appelliTotali=${allAppelli.length}');

      return Result.success(
        AppelliFetchResponse(
          appelli: allAppelli,
          summary: AppelliFetchSummary(
            totalCourses: courseList.length,
            successCourses: successCourses,
            noAppelliCourses: noAppelliCourses,
            error500Courses: error500Courses,
            errorOtherCourses: errorOtherCourses,
            totalAppelliShown: allAppelli.length,
            totalReceivedWithStatoP: receivedP,
            totalReceivedWithStatoNonP: receivedNonP,
            discardedForNonPrenotabileState: 0,
            failed500CourseNames: failed500CourseNames,
            diagnostics: diagnostics,
          ),
        ),
      );
    } catch (e, stackTrace) {
      AppLogger.error('Errore in _getAppelliStudentV3', e, stackTrace);
      return Result.failure('Errore durante il caricamento degli appelli: $e');
    }
  }

  /// Interroga il percorso legacy per-corso su tutti gli insegnamenti,
  /// in parallelo a blocchi, e restituisce gli esiti indicizzati per adId.
  Future<Map<int, _CourseFetchOutcome>> _fetchCourseOutcomesInBatch({
    required String userId,
    required String password,
    required int cdsId,
    required List<CourseInfo> courseList,
  }) async {
    final esiti = <int, _CourseFetchOutcome>{};
    if (courseList.isEmpty) return esiti;

    final authHeader =
        'Basic ${base64Encode(utf8.encode("$userId:$password"))}';
    final effectiveConcurrency = math.max(
      1,
      math.min(_maxConcurrentCourseRequests, courseList.length),
    );

    for (var i = 0; i < courseList.length; i += effectiveConcurrency) {
      final batch = courseList.skip(i).take(effectiveConcurrency).toList();
      final outcomes = await Future.wait(
        batch.map(
          (course) => _fetchCourseOutcome(
            authHeader: authHeader,
            cdsId: cdsId,
            course: course,
          ),
        ),
      );
      for (var j = 0; j < batch.length; j++) {
        esiti[batch[j].adId] = outcomes[j];
      }
    }
    return esiti;
  }

  /// Fonde piu' elenchi di appelli scartando i duplicati sulla coppia
  /// (adId, appId): vince la prima fonte che contiene l'appello.
  List<CheckAppello> _unisciAppelli(List<List<CheckAppello>> fonti) {
    final chiaviViste = <String>{};
    final uniti = <CheckAppello>[];
    for (final fonte in fonti) {
      for (final appello in fonte) {
        final chiave = '${appello.adId ?? ''}-${appello.appId ?? ''}';
        if (!chiaviViste.add(chiave)) continue;
        uniti.add(appello);
      }
    }
    return uniti;
  }

  /// Stato complessivo di un insegnamento interrogato su entrambe le fonti:
  /// basta che una risponda perche' il corso risulti caricato.
  CourseAppelliFetchStatus _statoCorsoUnito({
    required bool v3Riuscito,
    required CourseAppelliFetchStatus? statoLegacy,
  }) {
    if (v3Riuscito || statoLegacy == CourseAppelliFetchStatus.success) {
      return CourseAppelliFetchStatus.success;
    }
    return statoLegacy ?? CourseAppelliFetchStatus.errorOther;
  }

  /// Ordina gli appelli dal piu' imminente al piu' lontano; quelli senza
  /// data valida finiscono in coda.
  int _confrontaPerDataEsame(CheckAppello a, CheckAppello b) {
    final dataA = _parseAppelloDate(a.dataEsame ?? a.dataFine);
    final dataB = _parseAppelloDate(b.dataEsame ?? b.dataFine);
    if (dataA == null && dataB == null) return 0;
    if (dataA == null) return 1;
    if (dataB == null) return -1;
    return dataA.compareTo(dataB);
  }

  /// Vero se le iscrizioni all'appello non sono ancora chiuse; gli appelli
  /// senza data sono considerati aperti.
  bool _appelloNonPassato(CheckAppello a) {
    final data = _parseAppelloDate(a.dataFine ?? a.dataEsame);
    if (data == null) return true;
    final oggi = DateTime.now();
    return !data.isBefore(DateTime(oggi.year, oggi.month, oggi.day));
  }

  /// GET /v3/exam-sessions?adIds=...&workers=... con retry-once se il
  /// token Bearer risultasse scaduto/rifiutato (stessa filosofia di
  /// ApiClient per la X-API-Key: rinnova e riprova, non fallisce e basta).
  Future<http.Response> _fetchExamSessionsV3({
    required String userId,
    required String password,
    required List<int> adIds,
  }) async {
    Future<http.Response> chiama(String token) {
      final url = Uri.parse(
          '$baseUrl/v3/exam-sessions?adIds=${adIds.join(",")}&workers=5');
      return ApiClient.get(url, headers: {'Authorization': 'Bearer $token'});
    }

    var token = await V3SessionClient.ensureAccessToken(userId, password);
    var response = await chiama(token);

    if (response.statusCode == 401) {
      V3SessionClient.invalidate();
      token = await V3SessionClient.ensureAccessToken(userId, password);
      response = await chiama(token);
    }
    return response;
  }

  Future<Result<AppelliFetchResponse>> _getAppelliStudentLegacy({
    required String userId,
    required String password,
    required int cdsId,
    required List<CourseInfo> courseList,
  }) async {
    try {
      if (courseList.isEmpty) {
        return const Result.success(
          AppelliFetchResponse(
            appelli: [],
            summary: AppelliFetchSummary(
              totalCourses: 0,
              successCourses: 0,
              noAppelliCourses: 0,
              error500Courses: 0,
              errorOtherCourses: 0,
              totalAppelliShown: 0,
              totalReceivedWithStatoP: 0,
              totalReceivedWithStatoNonP: 0,
              discardedForNonPrenotabileState: 0,
              failed500CourseNames: [],
              diagnostics: [],
            ),
          ),
        );
      }

      final authHeader =
          'Basic ${base64Encode(utf8.encode("$userId:$password"))}';
      final List<CheckAppello> allAppelli = [];
      final List<CourseAppelliFetchDiagnostic> diagnostics = [];
      final List<String> failed500CourseNames = [];
      int successCourses = 0;
      int noAppelliCourses = 0;
      int error500Courses = 0;
      int errorOtherCourses = 0;
      int totalReceivedWithStatoP = 0;
      int totalReceivedWithStatoNonP = 0;

      final outcomes = <_CourseFetchOutcome>[];
      final effectiveConcurrency = math.max(
        1,
        math.min(_maxConcurrentCourseRequests, courseList.length),
      );

      for (var i = 0; i < courseList.length; i += effectiveConcurrency) {
        final batch = courseList.skip(i).take(effectiveConcurrency);
        final batchOutcomes = await Future.wait(
          batch.map(
            (course) => _fetchCourseOutcome(
              authHeader: authHeader,
              cdsId: cdsId,
              course: course,
            ),
          ),
        );
        outcomes.addAll(batchOutcomes);
      }

      for (final outcome in outcomes) {
        diagnostics.add(outcome.diagnostic);
        allAppelli.addAll(outcome.appelli);
        totalReceivedWithStatoP += outcome.receivedWithStatoP;
        totalReceivedWithStatoNonP += outcome.receivedWithStatoNonP;

        if (outcome.status == CourseAppelliFetchStatus.success) {
          successCourses++;
        } else if (outcome.status == CourseAppelliFetchStatus.noAppelli) {
          noAppelliCourses++;
        } else if (outcome.status == CourseAppelliFetchStatus.error500) {
          error500Courses++;
          if (outcome.failed500CourseName != null) {
            failed500CourseNames.add(outcome.failed500CourseName!);
          }
        } else {
          errorOtherCourses++;
        }
      }

      AppLogger.info(
          '📊 Riepilogo fetch appelli: totCorsi=${courseList.length}, ok=$successCourses, noAppelli403=$noAppelliCourses, error500=$error500Courses, errorOther=$errorOtherCourses, ricevutiStatoP=$totalReceivedWithStatoP, ricevutiStatoNonP=$totalReceivedWithStatoNonP, appelliMostrati=${allAppelli.length}');

      return Result.success(
        AppelliFetchResponse(
          appelli: allAppelli,
          summary: AppelliFetchSummary(
            totalCourses: courseList.length,
            successCourses: successCourses,
            noAppelliCourses: noAppelliCourses,
            error500Courses: error500Courses,
            errorOtherCourses: errorOtherCourses,
            totalAppelliShown: allAppelli.length,
            totalReceivedWithStatoP: totalReceivedWithStatoP,
            totalReceivedWithStatoNonP: totalReceivedWithStatoNonP,
            discardedForNonPrenotabileState: 0,
            failed500CourseNames: failed500CourseNames,
            diagnostics: diagnostics,
          ),
        ),
      );
    } catch (e, stackTrace) {
      AppLogger.error('Errore in getAppelliStudent', e, stackTrace);
      return Result.failure('Errore durante il caricamento degli appelli: $e');
    }
  }

  /// Verifica che l'appello appartenga davvero all'insegnamento richiesto.
  ///
  /// L'unico criterio di scarto e' un adId diverso da quello atteso: la
  /// descrizione dell'esame su esse3 differisce spesso da quella del
  /// libretto e non e' un indizio affidabile di incoerenza. Se manca, il
  /// nome viene completato con quello dell'insegnamento.
  CheckAppello? _validateAndNormalizeAppello({
    required CheckAppello appello,
    required CourseInfo expectedCourse,
  }) {
    final payloadAdId = appello.adId;
    if (payloadAdId != null && payloadAdId != expectedCourse.adId) {
      AppLogger.warning(
        'Scartato appello incoerente: corsoRichiestoAdId=${expectedCourse.adId}, corsoPayloadAdId=$payloadAdId, corso="${expectedCourse.nome}", esame="${appello.esame}"',
      );
      return null;
    }

    if ((appello.esame ?? '').trim().isEmpty) {
      appello.esame = expectedCourse.nome;
    }

    appello.adId ??= expectedCourse.adId;
    return appello;
  }

  bool _isPrenotabileState(String? stato) {
    return (stato ?? '').trim().toUpperCase() == 'P';
  }

  Future<_CourseFetchOutcome> _fetchCourseOutcome({
    required String authHeader,
    required int cdsId,
    required CourseInfo course,
  }) async {
    final stopwatch = Stopwatch()..start();
    int attempts = 0;
    int finalStatusCode = 0;
    int acceptedCount = 0;
    int discardedCount = 0;
    int receivedWithStatoP = 0;
    int receivedWithStatoNonP = 0;
    CourseAppelliFetchStatus finalStatus = CourseAppelliFetchStatus.errorOther;
    final selectedAppelli = <CheckAppello>[];

    AppLogger.debug(
      '🔎 Fetch appelli corso="${course.nome}" adId=${course.adId} adsceId=${course.adsceId} cdsId=$cdsId',
    );

    final attemptsById = <_CourseFetchAttemptData>[];
    attemptsById.add(
      await _fetchCourseByIdentifier(
        authHeader: authHeader,
        cdsId: cdsId,
        identifier: course.adId,
        expectedCourse: course,
      ),
    );

    final adIdAttempt = attemptsById.first;
    final shouldTryAdsceId = course.adsceId > 0 &&
        course.adsceId != course.adId &&
        adIdAttempt.status != CourseAppelliFetchStatus.success;

    if (shouldTryAdsceId) {
      attemptsById.add(
        await _fetchCourseByIdentifier(
          authHeader: authHeader,
          cdsId: cdsId,
          identifier: course.adsceId,
          expectedCourse: course,
        ),
      );
    }

    final chosen = _selectBestAttempt(attemptsById);
    if (chosen != null) {
      attempts = attemptsById.fold<int>(0, (sum, a) => sum + a.attempts);
      finalStatusCode = chosen.statusCode;
      acceptedCount = chosen.acceptedCount;
      discardedCount = chosen.discardedCount;
      finalStatus = chosen.status;

      if (chosen.status == CourseAppelliFetchStatus.success) {
        selectedAppelli.addAll(chosen.appelli);
        for (final appello in chosen.appelli) {
          if (_isPrenotabileState(appello.stato)) {
            receivedWithStatoP++;
          } else {
            receivedWithStatoNonP++;
          }
        }
        if (chosen.appelli.isNotEmpty) {
          final preview = chosen.appelli
              .take(3)
              .map((a) =>
                  '[esame="${a.esame}", stato="${a.stato}", statoDes="${a.statoDes}", dataEsame="${a.dataEsame}", dataFine="${a.dataFine}"]')
              .join(' ');
          AppLogger.debug(
            'Dettaglio appelli corso="${course.nome}" adId=${course.adId} fonteId=${chosen.identifier}: $preview',
          );
        }
        if (chosen.identifier != course.adId) {
          AppLogger.info(
            'Selezionato risultato alternativo per corso="${course.nome}": fonteId=${chosen.identifier} al posto di adId=${course.adId}',
          );
        }
      }
    }

    stopwatch.stop();
    final diagnostic = CourseAppelliFetchDiagnostic(
      courseName: course.nome,
      adId: course.adId,
      adsceId: course.adsceId,
      cdsId: cdsId,
      status: finalStatus,
      statusCode: finalStatusCode,
      attempts: attempts,
      durationMs: stopwatch.elapsedMilliseconds,
      acceptedCount: acceptedCount,
      discardedCount: discardedCount,
    );

    AppLogger.debug(
      '📌 Esito corso="${course.nome}" adId=${course.adId}: status=$finalStatusCode attempts=$attempts accepted=$acceptedCount discarded=$discardedCount elapsedMs=${stopwatch.elapsedMilliseconds}',
    );

    return _CourseFetchOutcome(
      appelli: selectedAppelli,
      diagnostic: diagnostic,
      status: finalStatus,
      failed500CourseName:
          finalStatus == CourseAppelliFetchStatus.error500 ? course.nome : null,
      receivedWithStatoP: receivedWithStatoP,
      receivedWithStatoNonP: receivedWithStatoNonP,
    );
  }

  /// Percorsi per-corso in ordine di preferenza.
  ///
  /// La v3 segue fino in fondo la paginazione di esse3 e restituisce l'elenco
  /// completo degli appelli dell'insegnamento; la v1 legge solo il primo blocco
  /// (ordinato dal piu' vecchio) e resta come riserva per i server che non
  /// espongono ancora la v3.
  List<Uri> _percorsiAppelliCorso({
    required int cdsId,
    required int identifier,
  }) {
    return [
      Uri.parse(
          '$baseUrl/UniparthenopeApp/v3/students/checkAppello/$cdsId/$identifier'),
      Uri.parse(
          '$baseUrl/UniparthenopeApp/v1/students/checkAppello/$cdsId/$identifier'),
    ];
  }

  Future<_CourseFetchAttemptData> _fetchCourseByIdentifier({
    required String authHeader,
    required int cdsId,
    required int identifier,
    required CourseInfo expectedCourse,
  }) async {
    final percorsi = _percorsiAppelliCorso(
      cdsId: cdsId,
      identifier: identifier,
    );
    int attempts = 0;
    int statusCode = 0;
    int discardedCount = 0;
    final appelli = <CheckAppello>[];
    CourseAppelliFetchStatus status = CourseAppelliFetchStatus.errorOther;

    for (final url in percorsi) {
      appelli.clear();
      discardedCount = 0;
      var tentativi = 0;

      while (tentativi < _max500Attempts) {
        tentativi++;
        attempts++;
        final response = await ApiClient.get(url, headers: {
          'Authorization': authHeader,
        });
        statusCode = response.statusCode;

        if (response.statusCode == 200) {
          final jsonData = jsonDecode(response.body);
          if (jsonData is List) {
            for (final item in jsonData) {
              if (item is! Map<String, dynamic>) continue;
              final parsed = CheckAppello.fromJson(item);
              final validated = _validateAndNormalizeAppello(
                appello: parsed,
                expectedCourse: expectedCourse,
              );
              if (validated != null) {
                appelli.add(validated);
              } else {
                discardedCount++;
              }
            }
          } else if (jsonData is Map<String, dynamic>) {
            final parsed = CheckAppello.fromJson(jsonData);
            final validated = _validateAndNormalizeAppello(
              appello: parsed,
              expectedCourse: expectedCourse,
            );
            if (validated != null) {
              appelli.add(validated);
            } else {
              discardedCount++;
            }
          }
          status = CourseAppelliFetchStatus.success;
          break;
        }

        if (response.statusCode == 403) {
          status = CourseAppelliFetchStatus.noAppelli;
          break;
        }

        if (response.statusCode == 500) {
          status = CourseAppelliFetchStatus.error500;
          if (tentativi < _max500Attempts) {
            await Future.delayed(_retryDelay);
            continue;
          }
          break;
        }

        status = CourseAppelliFetchStatus.errorOther;
        break;
      }

      // Si passa al percorso successivo solo quando quello corrente non esiste
      // sul server interrogato: ogni altra risposta e' gia' significativa.
      if (statusCode != 404 && statusCode != 405) break;
    }

    return _CourseFetchAttemptData(
      identifier: identifier,
      status: status,
      statusCode: statusCode,
      attempts: attempts,
      acceptedCount: appelli.length,
      discardedCount: discardedCount,
      appelli: appelli,
    );
  }

  _CourseFetchAttemptData? _selectBestAttempt(
    List<_CourseFetchAttemptData> attempts,
  ) {
    if (attempts.isEmpty) return null;
    final successAttempts = attempts
        .where((a) => a.status == CourseAppelliFetchStatus.success)
        .toList();
    if (successAttempts.isNotEmpty) {
      successAttempts
          .sort((a, b) => _scoreAttempt(b).compareTo(_scoreAttempt(a)));
      return successAttempts.first;
    }
    final noAppelli = attempts.firstWhere(
      (a) => a.status == CourseAppelliFetchStatus.noAppelli,
      orElse: () => attempts.first,
    );
    if (noAppelli.status == CourseAppelliFetchStatus.noAppelli) {
      return noAppelli;
    }
    final error500 = attempts.firstWhere(
      (a) => a.status == CourseAppelliFetchStatus.error500,
      orElse: () => attempts.first,
    );
    if (error500.status == CourseAppelliFetchStatus.error500) {
      return error500;
    }
    return attempts.first;
  }

  int _scoreAttempt(_CourseFetchAttemptData attempt) {
    final now = DateTime.now();
    int futureCount = 0;
    int latestFutureMillis = 0;
    for (final appello in attempt.appelli) {
      final date = _parseAppelloDate(appello.dataFine ?? appello.dataEsame);
      if (date == null) continue;
      if (!date.isBefore(DateTime(now.year, now.month, now.day))) {
        futureCount++;
        latestFutureMillis =
            math.max(latestFutureMillis, date.millisecondsSinceEpoch);
      }
    }
    return (futureCount * 1000000000) +
        latestFutureMillis +
        attempt.acceptedCount;
  }

  DateTime? _parseAppelloDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final value = raw.trim();
    final iso = DateTime.tryParse(value);
    if (iso != null) return iso;
    try {
      final parts = value.split('/');
      if (parts.length == 3) {
        final day = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        final year = int.parse(parts[2]);
        return DateTime(year, month, day);
      }
    } catch (_) {}
    return null;
  }

  /// Prenota un appello d'esame
  ///
  /// Ritorna `Result<bool>` invece di bool per gestione errori migliore
  ///
  /// Parametri richiesti dall'API:
  /// - adsceId: ID del corso da prenotare (obbligatorio nel body)
  /// - notaEst: Nota aggiuntiva (opzionale, può essere vuota)
  /// Prenota un appello d'esame
  ///
  /// L'API potrebbe richiedere campi aggiuntivi per calcolare l'anno di sessione
  Future<Result<bool>> bookExamAppello({
    required String userId,
    required String password,
    required int cdsId,
    required int adId,
    required int appId,
    required int adsceId,
    required Map<String, dynamic>
        dettaglioTratto, // Dati completi della carriera
    String notaStu = "",
  }) async {
    try {
      // URL CORRETTO dall'API documentation: /bookExam/{cdsId}/{adId}/{appId}
      // NON include matId nell'URL (solo nel body se necessario)

      final url = Uri.parse(
          '$baseUrl/UniparthenopeApp/v1/students/bookExam/$cdsId/$adId/$appId');

      // Proviamo ad aggiungere i campi necessari per calcolare l'anno di sessione
      final bodyData = {
        "adsceId": adsceId,
        "notaStu": notaStu,
        // Aggiungiamo i campi dal dettaglioTratto che potrebbero servire
        if (dettaglioTratto['aaIscrId'] != null)
          "aaIscrId": dettaglioTratto['aaIscrId'],
        if (dettaglioTratto['aaRegId'] != null)
          "aaRegId": dettaglioTratto['aaRegId'],
        if (dettaglioTratto['annoCorso'] != null)
          "annoCorso": dettaglioTratto['annoCorso'],
        if (dettaglioTratto['iscrId'] != null)
          "iscrId": dettaglioTratto['iscrId'],
        if (dettaglioTratto['stuId'] != null) "stuId": dettaglioTratto['stuId'],
        if (dettaglioTratto['matId'] != null) "matId": dettaglioTratto['matId'],
      };
      final bodyContent = jsonEncode(bodyData);

      final authHeader =
          'Basic ${base64Encode(utf8.encode("$userId:$password"))}';

      final headers = {
        'Authorization': authHeader,
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

      final response = await ApiClient.post(
        url,
        headers: headers,
        body: bodyContent,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return const Result.success(true);
      } else {
        AppLogger.error(
            '❌ Errore POST prenotazione: status ${response.statusCode}, body: ${response.body}');

        // Prova a estrarre il messaggio di errore dal body
        String errorMessage =
            'Errore server durante la prenotazione (${response.statusCode})';
        try {
          final jsonResponse = jsonDecode(response.body);
          if (jsonResponse is Map && jsonResponse.containsKey('message')) {
            errorMessage = jsonResponse['message'];
          } else if (jsonResponse is Map &&
              jsonResponse.containsKey('errMsg')) {
            errorMessage = jsonResponse['errMsg'];
          }
        } catch (e) {
          AppLogger.warning(
              '⚠️ Impossibile decodificare il body della risposta: $e');
        }

        return Result.failure(errorMessage);
      }
    } catch (e, stackTrace) {
      AppLogger.error('💥 Errore CATCH in bookExamAppello', e, stackTrace);
      return Result.failure('Errore di rete durante la prenotazione: $e');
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
    required int adsceId,
    Map<String, dynamic>? dettaglioTratto,
    String notaStu = "",
  }) async {
    try {
      final headers = {
        'Authorization':
            'Basic ${base64Encode(utf8.encode("$userId:$password"))}',
        'Accept': 'application/json',
      };

      final url = Uri.parse(
          '$baseUrl/UniparthenopeApp/v1/students/deleteExam/$cdsId/$adId/$appId/$stuId');

      final response = await ApiClient.delete(url, headers: headers);

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 204) {
        return const Result.success(true);
      }

      if (_isBackendJsonDecodeError(response)) {
        AppLogger.warning(
            'Cancellazione completata, ma il backend ha fallito il parsing JSON della risposta upstream.');
        return const Result.success(true);
      }

      return Result.failure(_buildCancelReservationError(response));
    } catch (e, stackTrace) {
      AppLogger.error(
          '💥 Errore CATCH in cancelExamReservation', e, stackTrace);
      return Result.failure('Errore di rete durante la cancellazione: $e');
    }
  }

  bool _isBackendJsonDecodeError(http.Response response) {
    if (response.body.isEmpty) return false;

    try {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse is Map) {
        final title = jsonResponse['errMsgTitle']?.toString() ?? '';
        final message = jsonResponse['errMsg']?.toString() ?? '';
        return _looksLikeBackendDeleteJsonDecodeError('$title\n$message');
      }
    } catch (_) {
      return _looksLikeBackendDeleteJsonDecodeError(response.body);
    }

    return false;
  }

  bool _looksLikeBackendDeleteJsonDecodeError(String text) {
    return text.contains('JSONDecodeError') &&
        text.contains('Expecting value') &&
        text.contains('students_v1.py') &&
        text.contains('delete');
  }

  String _buildCancelReservationError(http.Response response) {
    String? apiMessage;
    try {
      if (response.body.isNotEmpty) {
        final jsonResponse = jsonDecode(response.body);
        if (jsonResponse is Map && jsonResponse.containsKey('message')) {
          apiMessage = jsonResponse['message']?.toString();
        } else if (jsonResponse is Map && jsonResponse.containsKey('errMsg')) {
          apiMessage = jsonResponse['errMsg']?.toString();
        } else {
          apiMessage = response.body;
        }
      }
    } catch (_) {
      apiMessage = response.body;
    }

    final detail = apiMessage == null || apiMessage.trim().isEmpty
        ? 'nessun dettaglio dal server'
        : apiMessage.trim();

    return 'Cancellazione non riuscita (${response.statusCode}) - '
        'DELETE deleteExam: $detail';
  }
}
