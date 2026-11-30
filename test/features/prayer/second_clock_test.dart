import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/presentation/second_clock.dart';

/// Counts its builds, each a tick of the clock above it.
class _Counter extends StatelessWidget {
  const _Counter(this.builds);

  final List<int> builds;

  @override
  Widget build(BuildContext context) {
    SecondClock.watch(context);
    builds.add(builds.length);
    return const SizedBox();
  }
}

Widget _clock({required bool visible, required List<int> builds}) => TickerMode(
  enabled: visible,
  child: SecondClock(child: _Counter(builds)),
);

void main() {
  testWidgets('ticks once a second while it can be seen', (tester) async {
    final builds = <int>[];
    await tester.pumpWidget(_clock(visible: true, builds: builds));
    await tester.pump(const Duration(milliseconds: 1));
    final start = builds.length;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(builds.length - start, inInclusiveRange(2, 3));
  });

  testWidgets('stops while its tab is out of sight, and ticks at once when '
      'it comes back', (tester) async {
    final builds = <int>[];
    await tester.pumpWidget(_clock(visible: true, builds: builds));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(_clock(visible: false, builds: builds));
    final hidden = builds.length;
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(builds.length, hidden);

    await tester.pumpWidget(_clock(visible: true, builds: builds));
    await tester.pump();
    expect(builds.length, greaterThan(hidden));
  });

  testWidgets('stops in the background', (tester) async {
    final builds = <int>[];
    await tester.pumpWidget(_clock(visible: true, builds: builds));
    await tester.pump(const Duration(seconds: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final paused = builds.length;
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(builds.length, paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(builds.length, greaterThan(paused));
  });
}
