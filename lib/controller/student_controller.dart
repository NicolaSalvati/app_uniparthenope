import 'package:appuniparthenope/model/studentService/calendar_data.dart';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/model/studentService/reservation_data.dart';
import 'package:appuniparthenope/model/studentService/student_course_data.dart';
import 'package:appuniparthenope/model/studentService/exam_data.dart';
import 'package:appuniparthenope/model/user_data_login.dart';
import 'package:appuniparthenope/service/api_student_plan_service.dart';
import 'package:appuniparthenope/service/api_student_service.dart';
import 'package:flutter/material.dart';

import '../model/studentService/student_career_data.dart';
import '../model/studentService/taxes_data.dart';

class StudentController {
  final ApiStudentService apiService = ApiStudentService();
  final ApiStudentPlanService _planService = ApiStudentPlanService();

  /// Ottiene le statistiche totali degli esami di uno studente.
  /// Ritorna un [TotalExamStudent].
  Future<TotalExamStudent> totalExamStatsStudent(
      User student, BuildContext context) async {
    try {
      final Map<String, dynamic> responseData =
          await apiService.studentTotalExamsStats(student, context);

      final TotalExamStudent totStatsExam = TotalExamStudent(
          totAdSuperate: responseData['totAdSuperate'],
          numAdSuperate: responseData['numAdSuperate'],
          cfuPar: responseData['cfuPar'],
          cfuTot: responseData['cfuTot']);

      return totStatsExam;
    } catch (e) {
      throw Exception(
          'Errore durante il caricamento delle statistiche totali degli esami: $e');
    }
  }

  /// Ottiene la media degli esami di uno studente.
  /// Ritorna un [AverageInfo].
  Future<AverageInfo> averageStudent(
      BuildContext context, User student, String averageType) async {
    try {
      final Map<String, dynamic> responseData =
          await apiService.studentAverage(context, student, averageType);

      final AverageInfo averageStats = AverageInfo.fromJson(responseData);

      return averageStats;
    } catch (e) {
      throw Exception('Errore durante il caricamento della media degli esami');
    }
  }

  /// Ottiene tutti gli esami di uno studente.
  /// Ritorna una lista di [ExamData].
  Future<List<ExamData>> fetchAllExamStudent(
      User student, BuildContext context) async {
    try {
      final List<ExamData> responseData =
          await apiService.getStudentExams(student, context);

      if (responseData.isEmpty) {}
      return responseData;
    } catch (e) {
      throw Exception('Errore durante il caricamento degli esami: $e');
    }
  }

  /// Ottiene tutti i corsi di uno studente.
  /// Ritorna una lista di [CourseInfo].
  Future<List<CourseInfo>> fetchAllCourseStudent(
      User student, BuildContext context) async {
    try {
      final List<CourseInfo> responseData =
          await apiService.getAllCourse(student, context);

      if (responseData.isEmpty) {}

      return responseData;
    } catch (e) {
      throw Exception('Errore durante il caricamento dei corsi: $e');
    }
  }

  /// Ottiene lo stato di tutti i corsi di uno studente.
  /// Ritorna una mappa di [StatusCourse] con il codice del corso come chiave.
  Future<Map<String, StatusCourse>> fetchAllCourseStatus(
    User student,
    List<CourseInfo> courses, {
    required String matId,
    required String password,
  }) async {
    final userId = student.userId?.toString();
    if (userId != null) {
      final risultato = await _planService.plan(userId: userId, password: password);
      if (risultato.isSuccess) {
        return _statusMapDaPiano(risultato.data!, courses);
      }
      AppLogger.warning(
          'Piano con esiti (v3) non disponibile, torno alla lettura corso per corso: '
          '${risultato.errorMessage}');
    }
    return _fetchAllCourseStatusUnoAllaVolta(student, courses,
        matId: matId, password: password);
  }

  /// Converte gli elementi di `/v3/students/me/plan` nella stessa mappa che
  /// prima richiedeva un `checkExams` per insegnamento: il resto dell'app
  /// (schermate Corsi/Libretto) non deve cambiare, cambia solo come i dati
  /// arrivano — tutti insieme in una chiamata, non uno alla volta.
  Map<String, StatusCourse> _statusMapDaPiano(
    List<Map<String, dynamic>> piano,
    List<CourseInfo> courses,
  ) {
    final perAdId = <int, Map<String, dynamic>>{
      for (final voce in piano)
        if (voce['ad_id'] != null) voce['ad_id'] as int: voce,
    };

    final Map<String, StatusCourse> statusCoursesMap = {};
    for (final course in courses) {
      final voce = perAdId[course.adId];
      if (voce == null) continue;
      final voto = voce['grade'] as String? ?? '';
      statusCoursesMap[_courseStatusKey(course)] = StatusCourse(
        stato: voce['stato_des'] as String? ?? '',
        tipo: '',
        data: voce['exam_date'] as String? ?? '',
        lode: (voce['honors'] == true) ? 1 : 0,
        voto: voto.isEmpty ? null : double.tryParse(voto),
        anno: voce['anno'] as int? ?? 0,
      );
    }
    return statusCoursesMap;
  }

  /// Vecchio percorso, un `checkExams` per insegnamento: tenuto come
  /// riserva se il gateway v3 non risponde (es. sessione non ancora
  /// disponibile), cosi' la schermata non resta vuota.
  Future<Map<String, StatusCourse>> _fetchAllCourseStatusUnoAllaVolta(
    User student,
    List<CourseInfo> courses, {
    required String matId,
    required String password,
  }) async {
    final Map<String, StatusCourse> statusCoursesMap = {};

    for (final course in courses) {
      try {
        final statusCourse = await apiService.getStatusExam(
          student,
          course,
          matId: matId,
          password: password,
        );
        statusCoursesMap[_courseStatusKey(course)] = statusCourse;
      } catch (e, stackTrace) {
        AppLogger.warning(
          'Status corso non disponibile: ${course.nome} (codice=${course.codice}, adId=${course.adId})',
          e,
          stackTrace,
        );
      }
    }

    return statusCoursesMap;
  }

  String _courseStatusKey(CourseInfo course) {
    final codice = course.codice.trim();
    if (codice.isNotEmpty) return codice;
    return 'ad:${course.adId}';
  }

  /// Ottiene le tasse di uno studente.
  /// Ritorna un [TaxesInfo].
  Future<TaxesInfo> setTaxes(BuildContext context, User student) async {
    try {
      final Map<String, dynamic> taxesData =
          await apiService.getTaxes(student, context);

      final String semaforo = taxesData['semaforo'];
      final List<Payed> payed = List<Payed>.from(
        taxesData['payed'].map((x) => Payed.fromJson(x)),
      );
      final List<ToPay> toPay = List<ToPay>.from(
        taxesData['to_pay'].map((x) => ToPay.fromJson(x)),
      );

      final TaxesInfo taxesInfo = TaxesInfo(
        semaforo: semaforo,
        payed: payed,
        toPay: toPay,
      );

      return taxesInfo;
    } catch (e) {
      throw Exception(
          'Errore durante il recupero delle informazioni sulle tasse');
    }
  }

  /// Ottiene tutte le lezioni di uno studente.
  /// Ritorna una lista di [LecturesInfo].
  Future<List<LecturesInfo>> fetchLectures(
      BuildContext context, User student) async {
    try {
      final List<LecturesInfo> responseData =
          await apiService.getLectures(student, context);

      if (responseData.isEmpty) {}

      return responseData;
    } catch (e) {
      throw Exception(
          'Errore durante il caricamento delle lezioni dello studente');
    }
  }

  /// Ottiene tutte le prenotazioni di uno studente.
  /// Ritorna una lista di [ReservationInfo].
  Future<List<ReservationInfo>> fetchAllReservationStudent(
      User student, BuildContext context) async {
    try {
      final List<ReservationInfo> responseData =
          await apiService.getReservationStudents(student, context);

      if (responseData.isEmpty) {}

      return responseData;
    } catch (e) {
      throw Exception('Errore durante il caricamento delle prenotazioni: $e');
    }
  }
}
