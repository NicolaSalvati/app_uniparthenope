import 'package:appuniparthenope/screens/student/career_student.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('checkCareerState', () {
    test('returns loading when exams are not loaded yet', () {
      final state = checkCareerState(
        totalExamStats: null,
        aritmeticAverageStats: null,
        weightedAverageStats: null,
        allExamInfo: null,
      );

      expect(state, CareerState.loading);
    });

    test('returns empty only when exams list is empty', () {
      final state = checkCareerState(
        totalExamStats: null,
        aritmeticAverageStats: null,
        weightedAverageStats: null,
        allExamInfo: const [],
      );

      expect(state, CareerState.empty);
    });

    test('returns populated when exams exist even without averages', () {
      final state = checkCareerState(
        totalExamStats: null,
        aritmeticAverageStats: null,
        weightedAverageStats: null,
        allExamInfo: [
          {'nome': 'Analisi I'}
        ],
      );

      expect(state, CareerState.populated);
    });

    test('returns populated when exams exist and averages fail', () {
      final state = checkCareerState(
        totalExamStats: null,
        aritmeticAverageStats: null,
        weightedAverageStats: null,
        allExamInfo: [
          {'nome': 'Fisica I'},
          {'nome': 'Programmazione'},
        ],
      );

      expect(state, CareerState.populated);
    });
  });
}
