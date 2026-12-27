import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_palette.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/domain/sleep_timer.dart';
import 'package:mre_quran/features/recitation/presentation/full_player_sheet.dart';
import 'package:mre_quran/features/recitation/presentation/mini_player.dart';
import 'package:mre_quran/features/recitation/presentation/sleep_screen.dart';
import 'package:mre_quran/features/recitation/presentation/sleep_timer_sheet.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

import '../../../helpers/recitation_bar_app.dart';

class _FakeWakelock extends WakelockPlusPlatformInterface {
  bool on = false;

  @override
  Future<void> toggle({required bool enable}) async => on = enable;

  @override
  Future<bool> get enabled async => on;
}

/// The time left, as the sleep screen's big text.
final Finder _left = find.textContaining(RegExp(r'^(١٩|٢٠):[٠-٩]{2}$'));

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Widget _opener(BuildContext context) => Center(
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      TextButton(
        onPressed: () => showSleepTimerSheet(context),
        child: const Text('open'),
      ),
      const MiniPlayer(),
    ],
  ),
);

Future<RecitationBarHarness> _open(
  WidgetTester tester, {
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 844),
  double textScale = 1,
  SleepTimerSpec? running,
  Widget Function(BuildContext)? body,
  bool openSheet = true,
}) async {
  final h = await pumpRecitationBar(
    tester,
    locale: locale,
    theme: theme,
    size: size,
    textScale: textScale,
    body: body ?? _opener,
  );
  unawaited(h.controller.playFromAyah(const AyahRef(1, 2)));
  await _settle(tester);
  if (running != null) {
    await h.controller.startSleepTimer(running);
    await tester.pump();
  }
  addTearDown(h.controller.cancelSleepTimer);
  if (openSheet) {
    await tester.tap(find.text('open'));
    await _settle(tester);
  }
  return h;
}

void main() {
  group('the sheet', () {
    testWidgets('offers every choice, big, and a way to the sleep screen', (
      tester,
    ) async {
      await _open(tester);
      for (final label in [
        '١٠ دقيقة',
        '٢٠ دقيقة',
        '٣٠ دقيقة',
        '٦٠ دقيقة',
        'حتى نهاية السورة',
        'حتى نهاية الجزء',
        'شاشة النوم',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // Nothing runs: no remaining time, no cancel.
      expect(find.text('إلغاء المؤقت'), findsNothing);
    });

    for (final (label, spec) in <(String, SleepTimerSpec)>[
      ('١٠ دقيقة', SleepTimerSpec.minutes(10)),
      ('٢٠ دقيقة', SleepTimerSpec.minutes(20)),
      ('٣٠ دقيقة', SleepTimerSpec.minutes(30)),
      ('٦٠ دقيقة', SleepTimerSpec.minutes(60)),
      ('حتى نهاية السورة', SleepTimerSpec.endOfSurah),
      ('حتى نهاية الجزء', SleepTimerSpec.endOfJuz),
    ]) {
      testWidgets('one tap on «$label» starts it, closes the sheet and says '
          'so', (tester) async {
        final h = await _open(tester);
        await tester.tap(find.text(label));
        await _settle(tester);
        expect(h.state.sleep?.spec, spec);
        expect(find.byType(SleepTimerSheet), findsNothing);
        expect(find.text('مؤقت النوم: $label'), findsOneWidget);
      });
    }

    testWidgets('English LTR', (tester) async {
      final h = await _open(tester, locale: const Locale('en'));
      expect(find.text('Until the end of the surah'), findsOneWidget);
      await tester.tap(find.text('20 minutes'));
      await _settle(tester);
      expect(h.state.sleep?.spec, SleepTimerSpec.minutes(20));
      expect(find.text('Sleep timer: 20 minutes'), findsOneWidget);
    });

    testWidgets('running: the time left, more time, cancel', (tester) async {
      final h = await _open(tester, running: SleepTimerSpec.minutes(20));
      expect(
        find.textContaining(RegExp('^يتوقف بعد (١٩|٢٠):')),
        findsOneWidget,
      );
      // The chosen one is marked.
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      await tester.tap(find.text('+١٠ دقائق'));
      await _settle(tester);
      expect(h.state.sleep!.remaining!.inMinutes, greaterThanOrEqualTo(29));
      await tester.tap(find.text('إلغاء المؤقت'));
      await _settle(tester);
      expect(h.state.sleep, isNull);
      expect(find.byType(SleepTimerSheet), findsNothing);
    });

    testWidgets('running until the end of the surah has no extend', (
      tester,
    ) async {
      await _open(tester, running: SleepTimerSpec.endOfSurah);
      expect(find.textContaining('+'), findsNothing);
      expect(find.text('إلغاء المؤقت'), findsOneWidget);
    });

    testWidgets('semantics: choices are buttons, the chosen one selected', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, running: SleepTimerSpec.minutes(20));
      expect(find.bySemanticsLabel('مؤقت النوم'), findsWidgets);
      expect(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.selected == true,
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    for (final (name, size) in <(String, Size)>[
      ('compact', const Size(360, 700)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1200, 800)),
    ]) {
      for (final (mode, theme, scale) in <(String, ThemeData, double)>[
        ('light', AppTheme.light, 1.0),
        ('dark 2.0 text', AppTheme.dark, 2.0),
      ]) {
        testWidgets('$name, $mode: targets of 48 dp, no overflow', (
          tester,
        ) async {
          await _open(
            tester,
            size: size,
            theme: theme,
            textScale: scale,
            running: SleepTimerSpec.minutes(30),
          );
          final buttons = find.descendant(
            of: find.byType(SleepTimerSheet),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          );
          expect(buttons, findsWidgets);
          for (final element in buttons.evaluate()) {
            final box = element.renderObject! as RenderBox;
            expect(box.size.height, greaterThanOrEqualTo(AppTokens.minTarget));
            expect(box.size.width, greaterThanOrEqualTo(AppTokens.minTarget));
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('with nothing playing', () {
    Future<RecitationBarHarness> openIdle(WidgetTester tester) async {
      final h = await pumpRecitationBar(tester, body: _opener);
      await tester.tap(find.text('open'));
      await _settle(tester);
      return h;
    }

    testWidgets('a choice starts al-Fatiha and then the timer', (tester) async {
      final h = await openIdle(tester);
      addTearDown(h.controller.cancelSleepTimer);
      await tester.tap(find.text('٢٠ دقيقة'));
      await _settle(tester);
      expect(h.state.item?.surah, 1);
      expect(h.engine.isPlaying, isTrue);
      expect(h.state.sleep?.spec, SleepTimerSpec.minutes(20));
      expect(find.text('مؤقت النوم: ٢٠ دقيقة'), findsOneWidget);
      h.controller.cancelSleepTimer();
    });

    testWidgets('when nothing can play it says so and claims no timer', (
      tester,
    ) async {
      final h = await openIdle(tester);
      h.engine.failWhen = (_) => true;
      await tester.tap(find.text('٢٠ دقيقة'));
      await _settle(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(h.state.sleep, isNull);
      expect(find.text('مؤقت النوم: ٢٠ دقيقة'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text('تعذّر تشغيل هذه الآية'),
        ),
        findsOneWidget,
      );
    });
  });

  group('the chip', () {
    testWidgets('shows while a timer runs, in the mini and full players', (
      tester,
    ) async {
      final h = await _open(
        tester,
        running: SleepTimerSpec.minutes(20),
        openSheet: false,
      );
      // The mini player under the opener.
      final button = find.byKey(const ValueKey('sleep-timer-button'));
      expect(button, findsOneWidget);
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      unawaited(showFullPlayer(tester.element(find.text('open'))));
      await _settle(tester);
      // The full player counts down too, and opens the sheet.
      final counts = find.textContaining(RegExp(r'^يتوقف .* · (١٩|٢٠):'));
      expect(counts, findsOneWidget);
      await tester.tap(counts);
      await _settle(tester);
      expect(find.byType(SleepTimerSheet), findsOneWidget);
      h.controller.cancelSleepTimer();
    });

    testWidgets('an end-of-surah timer says about when, and names the end '
        'while paused', (tester) async {
      final h = await _open(
        tester,
        running: SleepTimerSpec.endOfSurah,
        openSheet: false,
      );
      expect(find.bySemanticsLabel(RegExp('يتوقف نحو ')), findsOneWidget);
      await h.controller.pause();
      await tester.pump(const Duration(seconds: 2));
      expect(find.bySemanticsLabel(RegExp('نهاية السورة')), findsOneWidget);
    });

    testWidgets('the mini player holds all its lines while a timer runs', (
      tester,
    ) async {
      await _open(
        tester,
        running: SleepTimerSpec.minutes(20),
        openSheet: false,
      );
      await _settle(tester);
      final player = tester.getRect(find.byType(MiniPlayer));
      for (final words in [
        find.text('سورة الفاتحة'),
        find.textContaining('آية ٢ من ٧'),
        find.text('يتوقف'),
      ]) {
        final box = tester.getRect(words);
        expect(box.top, greaterThanOrEqualTo(player.top));
        expect(box.bottom, lessThanOrEqualTo(player.bottom));
      }
    });

    testWidgets('the small player says when it stops, at 2.0 text too', (
      tester,
    ) async {
      await _open(
        tester,
        running: SleepTimerSpec.minutes(20),
        openSheet: false,
        textScale: 2,
        body: (_) => const Center(child: MiniPlayer(compact: true)),
      );
      expect(find.text('يتوقف'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final compact in [false, true]) {
      testWidgets(
        'a tap on the time opens the sleep sheet (compact: $compact)',
        (tester) async {
          await _open(
            tester,
            running: SleepTimerSpec.minutes(20),
            openSheet: false,
            body: (_) => Center(child: MiniPlayer(compact: compact)),
          );
          await _settle(tester);
          await tester.tap(find.byKey(const ValueKey('sleep-timer-button')));
          await _settle(tester);
          expect(find.byType(SleepTimerSheet), findsOneWidget);
          expect(find.byType(FullPlayerSheet), findsNothing);
        },
      );
    }

    testWidgets('no timer, no chip; the full player has the sleep button', (
      tester,
    ) async {
      await _open(tester, openSheet: false);
      expect(find.byIcon(Icons.bedtime_rounded), findsNothing);
      unawaited(showFullPlayer(tester.element(find.text('open'))));
      await _settle(tester);
      await tester.tap(find.byTooltip('مؤقت النوم'));
      await _settle(tester);
      expect(find.byType(SleepTimerSheet), findsOneWidget);
    });
  });

  group('the sleep screen', () {
    late _FakeWakelock wakelock;
    late WakelockPlusPlatformInterface original;

    setUp(() {
      original = wakelockPlusPlatformInstance;
      wakelock = _FakeWakelock();
      wakelockPlusPlatformInstance = wakelock;
    });
    tearDown(() => wakelockPlusPlatformInstance = original);

    Widget screen(BuildContext _) => const SleepScreen();

    testWidgets('shows the time left, the recitation and the controls, and '
        'keeps the screen on', (tester) async {
      final h = await _open(
        tester,
        body: screen,
        openSheet: false,
        running: SleepTimerSpec.minutes(20),
      );
      expect(_left, findsOneWidget);
      expect(find.textContaining('آية ٢'), findsOneWidget);
      expect(find.textContaining('مشاري راشد العفاسي'), findsOneWidget);
      expect(find.byTooltip('إيقاف مؤقت'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sleep-time')));
      await _settle(tester);
      expect(find.byType(SleepTimerSheet), findsOneWidget);
      expect(find.text('شاشة النوم'), findsNothing);
      Navigator.of(tester.element(find.byType(SleepTimerSheet))).pop();
      await _settle(tester);
      expect(find.text('إيقاف المؤقت'), findsOneWidget);
      expect(wakelock.on, isTrue);
      await tester.tap(find.byTooltip('إيقاف مؤقت'));
      await _settle(tester);
      expect(h.engine.isPlaying, isFalse);
      await tester.tap(find.text('إيقاف المؤقت'));
      await _settle(tester);
      expect(h.state.sleep, isNull);
    });

    testWidgets('English, and a clock when no timer runs', (tester) async {
      await _open(
        tester,
        locale: const Locale('en'),
        body: screen,
        openSheet: false,
      );
      expect(find.text('Stop the timer'), findsNothing);
      expect(find.textContaining(RegExp(r'^\d{1,2}:\d{2}$')), findsOneWidget);
      expect(find.byTooltip('Pause'), findsOneWidget);
    });

    testWidgets('the controls go after five seconds and a tap brings them '
        'back', (tester) async {
      await _open(tester, body: screen, openSheet: false);
      double opacity() => tester
          .widget<AnimatedOpacity>(find.byType(AnimatedOpacity).first)
          .opacity;
      expect(opacity(), 1);
      await tester.pump(const Duration(seconds: 6));
      expect(opacity(), 0);
      expect(
        tester
            .widget<IgnorePointer>(
              find
                  .ancestor(
                    of: find.byTooltip('إيقاف مؤقت', skipOffstage: false),
                    matching: find.byType(IgnorePointer),
                  )
                  .first,
            )
            .ignoring,
        isTrue,
      );
      await tester.tapAt(const Offset(200, 300));
      await tester.pump();
      expect(opacity(), 1);
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('it is black with dim words, whatever the app theme', (
      tester,
    ) async {
      await _open(
        tester,
        body: screen,
        openSheet: false,
        theme: AppTheme.light,
        running: SleepTimerSpec.minutes(20),
      );
      final black = AppTheme.of(AppPaper.black, AppAccent.gold).colorScheme;
      final scaffold = tester.widget<Scaffold>(
        find.descendant(
          of: find.byType(SleepScreen),
          matching: find.byType(Scaffold),
        ),
      );
      expect(scaffold.backgroundColor, black.surface);
      final clock = tester.widget<Text>(_left);
      expect(clock.style!.color!.a, lessThan(0.7));
    });

    for (final (name, size) in <(String, Size)>[
      ('compact', const Size(360, 700)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1200, 800)),
    ]) {
      testWidgets('$name at 2.0 text: 48 dp targets, no overflow', (
        tester,
      ) async {
        await _open(
          tester,
          body: screen,
          openSheet: false,
          size: size,
          textScale: 2,
          running: SleepTimerSpec.minutes(20),
        );
        final buttons = find.byWidgetPredicate(
          (w) => w is IconButton || w is TextButton,
        );
        for (final element in buttons.evaluate()) {
          final box = element.renderObject! as RenderBox;
          expect(box.size.height, greaterThanOrEqualTo(AppTokens.minTarget));
          expect(box.size.width, greaterThanOrEqualTo(AppTokens.minTarget));
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('it closes by itself when the recitation stops', (
      tester,
    ) async {
      final h = await _open(
        tester,
        body: (context) => Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SleepScreen()),
            ),
            child: const Text('go'),
          ),
        ),
        openSheet: false,
      );
      await tester.tap(find.text('go'));
      await _settle(tester);
      expect(find.byType(SleepScreen), findsOneWidget);
      await h.controller.stop();
      await _settle(tester);
      // The page leaves with the platform's own transition.
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SleepScreen), findsNothing);
    });
  });
}
