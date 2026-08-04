import 'package:appuniparthenope/controller/professor_controller.dart';
import 'package:appuniparthenope/model/teacherService/course_professor_data.dart';
import 'package:appuniparthenope/model/teacherService/session_professor_data.dart';
import 'package:appuniparthenope/model/user_data_login.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:appuniparthenope/provider/professor_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'student_utils_function.dart';

/// Classe di utility per le operazioni legate ai professori.
class ProfessorUtils {
  /// Precarico della Home docente, eseguito mentre e' ancora a video l'unica
  /// schermata di caricamento del login: sessione, insegnamenti e aule di
  /// oggi. Cosi' anche il docente vede una sola attesa e la Home si apre
  /// gia' popolata invece di riempirsi sotto i suoi occhi.
  static Future<void> precaricaHomeDocente(BuildContext context) async {
    final docente = Provider.of<AuthProvider>(context, listen: false)
        .authenticatedUser
        ?.user;
    if (docente == null) return;

    await Future.wait<void>([
      professorSession(context, docente),
      allCourseProfessor(context, docente),
      StudentUtils.allRooms(context),
    ]);
  }

  /// Ottiene tutti i corsi di un professore.
  ///
  /// Restituisce `true` se il caricamento e' andato a buon fine, `false` se
  /// la richiesta e' fallita: prima veniva solo inghiottita in silenzio, cosi'
  /// la UI non poteva distinguere "nessun corso" da "richiesta fallita" (in
  /// entrambi i casi il dato restava null/vuoto per sempre).
  static Future<bool> allCourseProfessor(
      BuildContext context, User authenticatedUser) async {
    final ProfessorController totalCourseController = ProfessorController();
    final courseDataProvider =
        Provider.of<ProfessorDataProvider>(context, listen: false);
    try {
      // Ottiene la sessione del professore per l'anno accademico corrente.
      final professorSession = await totalCourseController.professorSession(
          authenticatedUser, context);
      if (!context.mounted) return false;

      // Ottiene l'ID dell'anno accademico dalla sessione del professore.
      final aaId = professorSession.aaId;
      if (aaId == null) return false;

      // Ottiene tutti i corsi del professore usando l'ID dell'anno accademico.
      var allCourseProfessor = await totalCourseController
          .fetchAllCourseProfessor(authenticatedUser, aaId, context);

      // getSession restituisce l'anno accademico "corrente" di calendario
      // (es. 2026), ma a inizio anno la didattica non e' ancora caricata li':
      // gli insegnamenti risultano ancora sotto l'anno precedente (es. 2025),
      // quello dell'ultimo semestre effettivamente insegnato. Senza questo
      // fallback il docente vede "nessun insegnamento" per mesi, finche'
      // l'ateneo non pubblica la nuova didattica.
      final aaIdNumerico = int.tryParse(aaId);
      var aaIdEffettivo = aaId;
      if (allCourseProfessor.isEmpty && aaIdNumerico != null) {
        if (!context.mounted) return false;
        aaIdEffettivo = (aaIdNumerico - 1).toString();
        allCourseProfessor = await totalCourseController.fetchAllCourseProfessor(
            authenticatedUser, aaIdEffettivo, context);
      }

      // Aggiorna il provider con i corsi del professore e l'aaId con cui
      // sono stati effettivamente caricati (vedi ProfessorDataProvider.coursesAaId).
      courseDataProvider.setAllCoursesProfessor(allCourseProfessor,
          aaId: aaIdEffettivo);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Ottiene le informazioni sulla sessione di un professore.
  static Future<SessionProfessorInfo?> professorSession(
      BuildContext context, User professor) async {
    final ProfessorController controller = ProfessorController();
    final professorDataProvider =
        Provider.of<ProfessorDataProvider>(context, listen: false);
    try {
      // Ottiene la sessione del professore.
      final session = await controller.professorSession(professor, context);
      if (!context.mounted) return null;

      // Aggiorna il provider con la sessione del professore.
      professorDataProvider.setProfessorSession(session);

      return session;
    } catch (e) {
      return null;
    }
  }

  /// Ottiene i dettagli di un corso di un professore.
  static Future<DetailsCourseInfo?> detailsCourseProfessor(
      BuildContext context, int adLogId) async {
    final ProfessorController controller = ProfessorController();
    final professorDataProvider =
        Provider.of<ProfessorDataProvider>(context, listen: false);
    final professor = Provider.of<AuthProvider>(context, listen: false)
        .authenticatedUser!
        .user;
    try {
      // Ottiene i dettagli del corso per il professore specificato.
      final session = await controller.detailsCourseInfoProfessor(
          professor, adLogId, context);
      if (!context.mounted) return null;

      // Aggiorna il provider con i dettagli del corso del professore.
      professorDataProvider.setDetailsCourseProfessor(session);

      return session;
    } catch (e) {
      return null;
    }
  }

  /// Controlla le informazioni degli esami di un professore.
  static Future<void> checkExamInfoProfessor(
      BuildContext context, int cdsId, int adId) async {
    final ProfessorController controller = ProfessorController();
    final professorDataProvider =
        Provider.of<ProfessorDataProvider>(context, listen: false);
    final professor = Provider.of<AuthProvider>(context, listen: false)
        .authenticatedUser!
        .user;
    try {
      // Ottiene le informazioni sugli esami per il professore specificato.
      final session = await controller.checkExamInfoProfessor(
          professor, cdsId, adId, context);
      if (!context.mounted) return;

      // Aggiorna il provider con le informazioni sugli esami del professore.
      professorDataProvider.setAllExamInfoProfessor(session);
    } catch (_) {
      return;
    }
  }

  /// Ottiene la lista di tutti gli studenti per un esame di un professore.
  static Future<void> allStudentListExam(
      BuildContext context, String cdsId, String aaId, String appId) async {
    final ProfessorController controller = ProfessorController();
    final professorDataProvider =
        Provider.of<ProfessorDataProvider>(context, listen: false);
    final professor = Provider.of<AuthProvider>(context, listen: false)
        .authenticatedUser!
        .user;
    try {
      // Ottiene la lista di tutti gli studenti per un esame di un professore.
      final session = await controller.allStudentListForExam(
          professor, cdsId, aaId, appId, context);
      if (!context.mounted) return;

      // Aggiorna il provider con la lista di tutti gli studenti per l'esame.
      professorDataProvider.setAllStudentListExam(session);
    } catch (_) {
      return;
    }
  }
}
