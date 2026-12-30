import 'package:flutter_test/flutter_test.dart';
import 'package:helty/src/core/utils/search_request_gate.dart';

void main() {
  test('later generation invalidates earlier loads', () {
    final gate = SearchRequestGate();
    final first = gate.next();
    final second = gate.next();
    expect(gate.isCurrent(first), isFalse);
    expect(gate.isCurrent(second), isTrue);
    expect(gate.generation, second);
  });
}
