import 'package:flutter_test/flutter_test.dart';
import 'package:helty/src/core/utils/patient_display_name.dart';

void main() {
  group('formatPatientDisplayName', () {
    test('joins first, other, and surname', () {
      expect(
        formatPatientDisplayName(
          firstName: 'John',
          otherName: 'Michael',
          surname: 'Doe',
        ),
        'JOHN MICHAEL DOE',
      );
    });

    test('prefixes title when present', () {
      expect(
        formatPatientDisplayName(
          title: 'Mrs',
          firstName: 'Ada',
          otherName: 'Grace',
          surname: 'Okafor',
        ),
        'MRS ADA GRACE OKAFOR',
      );
    });

    test('returns Unknown when all parts empty', () {
      expect(formatPatientDisplayName(), 'Unknown');
    });

    test('skips empty parts', () {
      expect(
        formatPatientDisplayName(firstName: 'Jane', surname: 'Smith'),
        'JANE SMITH',
      );
    });
  });

  group('patientDisplayNameFromJson', () {
    test('prefers patientName from API', () {
      expect(
        patientDisplayNameFromJson({
          'firstName': 'John',
          'surname': 'Doe',
          'patientName': 'Mrs Ada Grace Okafor',
        }),
        'MRS ADA GRACE OKAFOR',
      );
    });

    test('falls back to structured fields', () {
      expect(
        patientDisplayNameFromJson({
          'title': null,
          'firstName': 'John',
          'otherName': 'Michael',
          'surname': 'Doe',
        }),
        'JOHN MICHAEL DOE',
      );
    });

    test('returns null variant for empty list rows', () {
      expect(patientDisplayNameFromJsonOrNull({}), isNull);
    });
  });
}
