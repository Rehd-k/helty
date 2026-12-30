import 'package:flutter_test/flutter_test.dart';
import 'package:helty/src/models/ward_models.dart';

void main() {
  test('every ward type round-trips through JSON', () {
    for (final type in WardType.values) {
      final ward = Ward.fromJson({
        'id': 'w1',
        'name': 'Ward A',
        'capacity': 4,
        'type': wardTypeToJson(type),
      });
      expect(ward.type, type);
      expect(ward.toJson()['type'], type.name.toUpperCase());
    }
  });

  test('isolation wards are not read as general', () {
    final ward = Ward.fromJson({'id': 'w1', 'type': 'ISOLATION'});
    expect(ward.type, WardType.isolation);
    expect(ward.type.label, 'Isolation');
  });
}
