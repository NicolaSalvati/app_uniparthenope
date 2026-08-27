import 'package:appuniparthenope/model/studentService/reservation_data.dart';
import 'package:appuniparthenope/model/studentService/student_course_data.dart';
import 'package:appuniparthenope/model/studentService/exam_data.dart';
import 'package:appuniparthenope/model/studentService/student_career_data.dart';
import 'package:flutter/material.dart';

import '../utilityFunctions/date_parsing.dart';

import '../model/studentService/events_data.dart';
import '../service/grade_sync_service.dart';
import '../core/service_locator.dart';

class ExamDataProvider extends ChangeNotifier {
  String? _pianoId;
  TotalExamStudent? _totalExamStatsStudent;
  AverageInfo? _aritmeticAverageStatsStudent;
  AverageInfo? _weightedAverageStatsStudent;
  String? _averageLoadWarningKey;
  List<ExamData>? _allExamStudent;
  List<CourseInfo>? _allCourseStudent; //this is the list of courses
  String? _courseLoadError;
  List<StatusCourse>? _allStatusCourses;
  Map<String, StatusCourse>? _statusCoursesMap;
  List<EventsInfo>? _allEvents;
  List<ReservationInfo>? _allReservation;

  String? get pianoId => _pianoId;

  TotalExamStudent? get totalExamStudent => _totalExamStatsStudent;

  AverageInfo? get aritmeticAverageStatsStudent =>
      _aritmeticAverageStatsStudent;

  AverageInfo? get weightedAverageStatsStudent => _weightedAverageStatsStudent;
  String? get averageLoadWarningKey => _averageLoadWarningKey;

  List<ExamData>? get allExamStudent => _allExamStudent;

  List<CourseInfo>? get allCourseStudent => _allCourseStudent;
  String? get courseLoadError => _courseLoadError;

  List<StatusCourse>? get allStatusCourses => _allStatusCourses;

  Map<String, StatusCourse>? get statusCoursesMap => _statusCoursesMap;

  List<EventsInfo>? get allEventsList => _allEvents;

  List<ReservationInfo>? get allReservationInfo => _allReservation;

  // Metodo per impostare l'anagrafica dell'utente
  void setPianoId(String? pianoId) {
    _pianoId = pianoId;
    notifyListeners();
  }

  // Metodo per impostare le statistiche degli esami dell'utente
  void setTotalStatsExamStudent(TotalExamStudent totalExamStudent) {
    _totalExamStatsStudent = totalExamStudent;
    notifyListeners();
  }

  void setTotalAverageExamStudent(AverageInfo aritmeticAverageStatsStudent,
      AverageInfo weightedAverageStatsStudent) {
    _aritmeticAverageStatsStudent = aritmeticAverageStatsStudent;
    _weightedAverageStatsStudent = weightedAverageStatsStudent;
    _averageLoadWarningKey = null;
    notifyListeners();
  }

  void setAverageLoadWarningKey(String? warningKey) {
    _averageLoadWarningKey = warningKey;
    notifyListeners();
  }

  // Metodo per impostare gli esami dell'utente
  void setAllExamStudent(
    List<ExamData> allExamStudent, {
    String? cacheScope,
  }) {
    // Verifica e notifica nuovi voti PRIMA di aggiornare la lista
    _syncGradesAsync(allExamStudent, cacheScope: cacheScope);

    _allExamStudent = allExamStudent;
    notifyListeners();
  }

  void _syncGradesAsync(
    List<ExamData> newGrades, {
    String? cacheScope,
  }) async {
    final gradeSyncService = getIt<GradeSyncService>();
    try {
      await gradeSyncService.syncGrades(
        grades: newGrades,
        cacheScope: cacheScope ?? 'default',
      );
    } catch (_) {
      return;
    }
  }

  // Metodo per impostare i corsi dell'utente
  void setAllCoursesStudent(List<CourseInfo> allCourseStudent) {
    _allCourseStudent = allCourseStudent;
    _courseLoadError = null;
    notifyListeners();
  }

  void setCourseLoadError(String? error) {
    _courseLoadError = error;
    notifyListeners();
  }

  // Metodo per impostare lo stato dei corsi dell'utente
  void setAllStatusCourses(List<StatusCourse> allStatusCourses) {
    _allStatusCourses = allStatusCourses;
    notifyListeners();
  }

  // Metodo per impostare la mappa degli stati dei corsi dell'utente
  void setStatusCoursesMap(Map<String, StatusCourse> statusCoursesMap) {
    _statusCoursesMap = statusCoursesMap;
    notifyListeners();
  }

  // Metodo per impostare gli eventi
  void setAllEvents(List<EventsInfo> allEventsList) {
    _allEvents = allEventsList;
    notifyListeners();
  }

  void setAllReservationStudent(List<ReservationInfo> allReservation) {
    _allReservation = allReservation;
    _sortReservationByDate();
    notifyListeners();
  }

  void clearReservations() {
    _allReservation = [];
    notifyListeners();
  }

  // Metodo per ripulire i dati della carriera
  void clearCareerData() {
    _pianoId = null;
    _totalExamStatsStudent = null;
    _aritmeticAverageStatsStudent = null;
    _weightedAverageStatsStudent = null;
    _averageLoadWarningKey = null;
    _allExamStudent = null;
    _allCourseStudent = null;
    _courseLoadError = null;
    _allStatusCourses = null;
    _statusCoursesMap = null;
    _allEvents = null;
    _allReservation = null;
    notifyListeners();
  }

  // Ordina le prenotazioni dalla piu' recente alla piu' vecchia.
  //
  // Prima si usava `DateFormat('yyyy/MM/dd HH:mm').parse(...)` diretto: con le
  // date Esse3 in `dd/MM/yyyy` (o con `dataEsa` nullo) lanciava un'eccezione
  // PRIMA di `notifyListeners()`, e le schede "Prenotati"/"Scaduti" restavano
  // vuote senza alcun messaggio d'errore.
  void _sortReservationByDate() {
    final prenotazioni = _allReservation;
    if (prenotazioni == null || prenotazioni.length < 2) return;
    prenotazioni.sort((a, b) {
      final dataA = parseEsse3Date(a.dataEsa);
      final dataB = parseEsse3Date(b.dataEsa);
      if (dataA == null && dataB == null) return 0;
      if (dataA == null) return 1; // senza data in fondo
      if (dataB == null) return -1;
      return dataB.compareTo(dataA);
    });
  }
}
