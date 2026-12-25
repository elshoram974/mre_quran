import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/remote_config/fetch_retry.dart';

void main() {
  const delays = [Duration(seconds: 5), Duration(seconds: 15)];

  testWidgets('a failed fetch is tried again, later each time, until one '
      'succeeds', (tester) async {
    var tries = 0;
    final retry = FetchRetry(() async => ++tries > 3, delays: delays);
    addTearDown(retry.dispose);
    await retry.run();
    expect(tries, 1);
    await tester.pump(const Duration(seconds: 5));
    expect(tries, 2);
    await tester.pump(const Duration(seconds: 14));
    expect(tries, 2);
    await tester.pump(const Duration(seconds: 1));
    expect(tries, 3);
    // The last wait repeats.
    await tester.pump(const Duration(seconds: 15));
    expect(tries, 4);
    await tester.pump(const Duration(hours: 1));
    expect(tries, 4);
  });

  testWidgets('asked for while a try runs, one more is made after it', (
    tester,
  ) async {
    final gates = [Completer<bool>(), Completer<bool>()];
    var tries = 0;
    final retry = FetchRetry(() => gates[tries++].future, delays: delays);
    addTearDown(retry.dispose);
    final running = retry.run();
    await retry.run();
    expect(tries, 1);
    gates[0].complete(true);
    await tester.pump();
    expect(tries, 2);
    gates[1].complete(true);
    await running;
  });

  testWidgets('once stopped, nothing more is tried', (tester) async {
    var tries = 0;
    final retry = FetchRetry(() async {
      tries++;
      return false;
    }, delays: delays);
    await retry.run();
    retry.dispose();
    await tester.pump(const Duration(hours: 1));
    expect(tries, 1);
  });
}
