import 'dart:async';
import 'dart:math' as math;

/// Runs a fetch until it succeeds, waiting longer after each failure: a slow
/// or dropped connection is tried again while the app runs.
class FetchRetry {
  /// Creates the retrier of [fetch], which says whether it succeeded.
  FetchRetry(
    this.fetch, {
    this.delays = const [
      Duration(seconds: 5),
      Duration(seconds: 15),
      Duration(minutes: 1),
      Duration(minutes: 5),
    ],
  });

  /// One try.
  final Future<bool> Function() fetch;

  /// The waits after each failure in a row; the last one repeats.
  final List<Duration> delays;

  Timer? _timer;
  int _failures = 0;
  bool _running = false;
  bool _again = false;
  bool _disposed = false;

  /// Tries now, dropping any wait. Asked for while a try runs, one more is
  /// made after it: what was published meanwhile is not missed.
  Future<void> run() async {
    if (_disposed) return;
    if (_running) {
      _again = true;
      return;
    }
    _timer?.cancel();
    _running = true;
    bool succeeded;
    do {
      _again = false;
      succeeded = await fetch();
    } while (_again && !_disposed);
    _running = false;
    if (_disposed) return;
    if (succeeded) {
      _failures = 0;
      return;
    }
    final wait = delays[math.min(_failures, delays.length - 1)];
    _failures++;
    _timer = Timer(wait, () => unawaited(run()));
  }

  /// Stops trying.
  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }
}
