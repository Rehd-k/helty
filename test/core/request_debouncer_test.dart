import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helty/src/core/utils/request_debouncer.dart';

void main() {
  test('fires once after 350ms', () {
    fakeAsync((async) {
      final debouncer = RequestDebouncer();
      var fires = 0;
      debouncer.schedule(() => fires++);
      expect(debouncer.isPending, isTrue);
      async.elapse(const Duration(milliseconds: 349));
      expect(fires, 0);
      async.elapse(const Duration(milliseconds: 1));
      expect(fires, 1);
      expect(debouncer.isPending, isFalse);
    });
  });

  test('resets the timer when scheduled again', () {
    fakeAsync((async) {
      final debouncer = RequestDebouncer();
      var fires = 0;
      debouncer.schedule(() => fires++);
      async.elapse(const Duration(milliseconds: 200));
      debouncer.schedule(() => fires++);
      async.elapse(const Duration(milliseconds: 349));
      expect(fires, 0);
      async.elapse(const Duration(milliseconds: 1));
      expect(fires, 1);
    });
  });

  test('flush is immediate and drops the pending timer', () {
    fakeAsync((async) {
      final debouncer = RequestDebouncer();
      var fires = 0;
      debouncer.schedule(() => fires++);
      debouncer.flush(() => fires++);
      expect(fires, 1);
      expect(debouncer.isPending, isFalse);
      async.elapse(const Duration(milliseconds: 350));
      expect(fires, 1);
    });
  });

  test('cancel prevents fire', () {
    fakeAsync((async) {
      final debouncer = RequestDebouncer();
      var fires = 0;
      debouncer.schedule(() => fires++);
      debouncer.cancel();
      async.elapse(const Duration(milliseconds: 350));
      expect(fires, 0);
      expect(debouncer.isPending, isFalse);
    });
  });
}
