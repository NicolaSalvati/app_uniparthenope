import 'package:appuniparthenope/model/studentService/exam_data.dart';
import 'package:appuniparthenope/screens/student/career_student.dart';
import 'package:flutter_test/flutter_test.dart';

ExamData _exam(String nome) => ExamData(
      nome: nome,
      codice: null,
      tipo: null,
      adId: null,
      adsceID: null,
      docente: null,
      docenteID: null,
      semestre: null,
      semestreDes: null,
      adLogId: null,
      domPartCod: null,
      status: Status(esito: null, voto: null, lode: null, data: null),
      cfu: null,
      annoId: 1,
      numAppelliPrenotabili: null,
      tipoInsDes: null,
      tipoInsCod: null,
      tipoEsaDes: null,
    );

void main() {
  group('checkCareerState', () {
    test('returns loading when exams are not loaded yet', () {
      final state = checkCareerState(allExamInfo: null);

      expect(state, CareerState.loading);
    });

    test('returns empty only when exams list is empty', () {
      final state = checkCareerState(allExamInfo: const []);

      expect(state, CareerState.empty);
    });

    test('returns populated when exams exist', () {
      final state = checkCareerState(allExamInfo: [_exam('Analisi I')]);

      expect(state, CareerState.populated);
    });

    test('returns populated with multiple exams', () {
      final state = checkCareerState(
        allExamInfo: [_exam('Fisica I'), _exam('Programmazione')],
      );

      expect(state, CareerState.populated);
    });
  });
}
