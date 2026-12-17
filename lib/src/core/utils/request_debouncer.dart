import 'dart:async';

/// Coalesces rapid search / typeahead input into a single callback.
class RequestDebouncer {
  RequestDebouncer({this.delay = const Duration(milliseconds: 350)});

  final Duration delay;
  Timer? _timer;
  bool _disposed = false;

  bool get isPending => _timer?.isActive ?? false;

  void schedule(void Function() action) {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(delay, () {
      _timer = null;
      if (_disposed) return;
      action();
    });
  }

  /// Runs [action] immediately and drops any pending timer.
  void flush(void Function() action) {
    cancel();
    if (_disposed) return;
    action();
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    _disposed = true;
    cancel();
  }
}

/// Generation counter so a later search can ignore a slower earlier GET.
class SearchRequestGate {
  int _generation = 0;

  int get generation => _generation;

  int next() => ++_generation;

  bool isCurrent(int generation) => generation == _generation;
}
