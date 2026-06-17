import 'package:appuniparthenope/controller/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthController career selection', () {
    test('buildCareerSelectionKey uses unique career identifiers', () {
      final first = {
        'cdsId': 42,
        'matId': 1001,
        'stuId': 5001,
      };
      final second = {
        'cdsId': 42,
        'matId': 1002,
        'stuId': 5002,
      };

      expect(
        AuthController.buildCareerSelectionKey(first),
        isNot(AuthController.buildCareerSelectionKey(second)),
      );
    });

    test('resolveSelectedCareer does not confuse careers sharing cdsId', () {
      final careers = <Map<String, dynamic>>[
        {
          'cdsId': 42,
          'matId': 1001,
          'stuId': 5001,
          'matricola': 'MAT001',
          'cdsDes': 'Informatica',
        },
        {
          'cdsId': 42,
          'matId': 1002,
          'stuId': 5002,
          'matricola': 'MAT002',
          'cdsDes': 'Informatica',
        },
      ];

      final selectionKey =
          AuthController.buildCareerSelectionKey(careers.last);
      final resolved =
          AuthController.resolveSelectedCareer(careers, selectionKey);

      expect(resolved['matId'], 1002);
      expect(resolved['stuId'], 5002);
      expect(resolved['matricola'], 'MAT002');
    });
  });
}
