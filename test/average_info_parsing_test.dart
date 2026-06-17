import 'package:appuniparthenope/model/studentService/student_career_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AverageInfo parsing', () {
    test('parses string values with decimal comma', () {
      final average = AverageInfo.fromJson({
        'trenta': '27,54',
        'base_trenta': '30',
        'base_centodieci': '110',
        'centodieci': '100,98',
      });

      expect(average.trenta, 27.54);
      expect(average.baseTrenta, 30);
      expect(average.baseCentodieci, 110);
      expect(average.centodieci, 100.98);
    });
  });
}
