import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/widgets/loading_sign.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/domain/quran_text.dart';
import 'package:mre_quran/features/startup/application/launch_hold.dart';
import 'package:mre_quran/features/startup/application/startup_providers.dart';
import 'package:mre_quran/features/startup/presentation/launch_gate.dart';
import 'package:mre_quran/features/startup/presentation/reader_painted_mark.dart';

import '../../helpers/adhkar_fixtures.dart';

void main() {
  /// Lets the gate hear what changed, draw its frames and release.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(Duration.zero);
    }
  }

  /// The gate over [screen], holding the first frame for at most [most],
  /// with the text read when [text] completes, opening on [location].
  /// [tapped] is what the adhan's notice started the app with, and
  /// [reminder] what a reminder did.
  Future<(ProviderContainer, LaunchHold)> pump(
    WidgetTester tester, {
    required Completer<QuranText> text,
    String location = '/reader',
    Duration most = const Duration(seconds: 4),
    List<String>? reasons,
    Future<String?>? tapped,
    String? reminder,
    Widget screen = const Text('screen'),
  }) async {
    final hold = LaunchHold.hold(most: most, onRelease: reasons?.add);
    addTearDown(hold.release);
    final container = ProviderContainer(
      overrides: [
        quranTextProvider.overrideWith((ref) => text.future),
        initialLocationProvider.overrideWithValue(location),
        launchHoldProvider.overrideWithValue(hold),
        adhanLaunchProvider.overrideWith(
          (ref) => tapped ?? Future<String?>.value(),
        ),
        if (reminder != null)
          reminderSchedulerProvider.overrideWithValue(
            FakeReminderScheduler(launch: reminder),
          ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: LaunchGate(child: screen),
          ),
        ),
      ),
    );
    return (container, hold);
  }

  /// Whether what the gate wraps may animate.
  bool still(WidgetTester tester) =>
      MediaQuery.disableAnimationsOf(tester.element(find.text('screen')));

  testWidgets('holds the launch screen until the text is read and the page '
      'is on screen, building the screen underneath', (tester) async {
    final text = Completer<QuranText>();
    final (container, hold) = await pump(tester, text: text);
    expect(find.text('screen'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(hold.held, isTrue);

    text.completeError(StateError('no text'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(hold.held, isTrue, reason: 'the page is not on screen yet');

    container.read(readerPaintedProvider.notifier).painted();
    await settle(tester);
    expect(hold.held, isFalse);
  });

  testWidgets('a screen other than the Mushaf does not wait for the page', (
    tester,
  ) async {
    final (_, hold) = await pump(
      tester,
      text: Completer<QuranText>(),
      location: '/prayer',
    );
    await settle(tester);
    expect(hold.held, isFalse);
  });

  testWidgets('keeps the launch screen over a screen being opened until it is '
      'open and nothing on it is loading', (tester) async {
    final loading = ValueNotifier(true);
    addTearDown(loading.dispose);
    final (container, hold) = await pump(
      tester,
      text: Completer<QuranText>(),
      reminder: 'prayer:times',
      screen: ValueListenableBuilder(
        valueListenable: loading,
        builder: (context, waiting, _) => Column(
          children: [
            const Text('screen'),
            if (waiting) const LoadingSign(child: SizedBox()),
          ],
        ),
      ),
    );
    await settle(tester);
    expect(hold.held, isTrue, reason: 'not open yet');
    expect(still(tester), isTrue);

    container.read(launchTargetProvider.notifier).opened();
    await settle(tester);
    expect(hold.held, isTrue, reason: 'the screen is still loading');

    loading.value = false;
    await settle(tester);
    expect(hold.held, isFalse);
    expect(still(tester), isFalse);
  });

  testWidgets('a loader offstage does not keep the launch screen', (
    tester,
  ) async {
    final (_, hold) = await pump(
      tester,
      text: Completer<QuranText>(),
      location: '/prayer',
      screen: const TickerMode(
        enabled: false,
        child: LoadingSign(child: SizedBox()),
      ),
    );
    await settle(tester);
    expect(hold.held, isFalse);
  });

  testWidgets('does not show the Mushaf ahead of the answer to what a notice '
      'asked for, nor over what it asked for', (tester) async {
    final tapped = Completer<String?>();
    // Read already, so only the answer and the opening are waited for.
    final text = Completer<QuranText>()
      ..future.ignore()
      ..completeError(StateError('no text'));
    final (container, hold) = await pump(
      tester,
      text: text,
      tapped: tapped.future,
    );
    container.read(readerPaintedProvider.notifier).painted();
    await settle(tester);
    expect(hold.held, isTrue, reason: 'Android has not answered yet');

    tapped.complete('prayer:times');
    await settle(tester);
    expect(hold.held, isTrue, reason: 'the screen asked for is not open');

    container.read(launchTargetProvider.notifier)
      ..openedElsewhere()
      ..opened();
    await settle(tester);
    expect(hold.held, isFalse);
  });

  testWidgets('lets the launch screen go after its limit, whatever is still '
      'loading, and says so', (tester) async {
    final reasons = <String>[];
    final (_, hold) = await pump(
      tester,
      text: Completer<QuranText>(),
      reasons: reasons,
      location: '/prayer',
      screen: const LoadingSign(child: SizedBox()),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(hold.held, isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(hold.held, isFalse);
    expect(reasons, ['limit']);
  });

  testWidgets('a screen ready in time is let through as ready, once', (
    tester,
  ) async {
    final reasons = <String>[];
    await pump(
      tester,
      text: Completer<QuranText>(),
      location: '/prayer',
      reasons: reasons,
    );
    await settle(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(reasons, ['ready']);
  });

  testWidgets('a release after the first is ignored', (tester) async {
    final (_, hold) = await pump(
      tester,
      text: Completer<QuranText>(),
      location: '/prayer',
    );
    await settle(tester);
    expect(hold.held, isFalse);
    hold.release();
    expect(hold.held, isFalse);
  });

  testWidgets('when a notification or widget opens another screen over the '
      'Mushaf, it opens even with the text still loading', (tester) async {
    final (container, hold) = await pump(tester, text: Completer<QuranText>());
    container.read(launchTargetProvider.notifier).openedElsewhere();
    await settle(tester);
    expect(hold.held, isTrue);
    container.read(launchTargetProvider.notifier).opened();
    await settle(tester);
    expect(container.read(readerPaintedProvider), isFalse);
    expect(hold.held, isFalse);
  });

  testWidgets('a page view marks the reader painted on its first frame', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(readerPaintedProvider), isFalse);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ReaderPaintedMark(child: SizedBox()),
      ),
    );
    expect(container.read(readerPaintedProvider), isTrue);
  });
}
