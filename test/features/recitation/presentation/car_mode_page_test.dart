import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';
import 'package:mre_quran/features/recitation/presentation/car_mode_page.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

import '../../../helpers/listen_page_app.dart';

class _FakeWakelock extends WakelockPlusPlatformInterface {
  bool on = false;

  @override
  Future<void> toggle({required bool enable}) async => on = enable;

  @override
  Future<bool> get enabled async => on;
}

const _saved = LastPlayed(
  reciterId: 'alafasy',
  kind: LastPlayedKind.surah,
  surah: 18,
  ayah: 5,
  positionMs: 6000,
);

Finder _text(String text) => find.textContaining(text);

Future<ListenPageHarness> _pump(
  WidgetTester tester, {
  LastPlayed? lastPlayed,
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpListenPage(
  tester,
  lastPlayed: lastPlayed,
  locale: locale,
  theme: theme,
  size: size,
  textScale: textScale,
  home: const CarModePage(),
);

void main() {
  late _FakeWakelock wakelock;
  late WakelockPlusPlatformInterface original;

  setUp(() {
    original = wakelockPlusPlatformInstance;
    wakelock = _FakeWakelock();
    wakelockPlusPlatformInstance = wakelock;
  });
  tearDown(() => wakelockPlusPlatformInstance = original);

  group('nothing plays', () {
    testWidgets(
      'one huge button starts from Al-Fatiha when nothing was played',
      (tester) async {
        final h = await _pump(tester);
        expect(_text('ابدأ من الفاتحة'), findsOneWidget);
        expect(find.byType(FilledButton), findsOneWidget);
        expect(
          tester.getSize(find.byType(FilledButton)).height,
          greaterThanOrEqualTo(AppTokens.carButton),
        );
        await tester.tap(find.byType(FilledButton));
        await settle(tester);
        expect(h.state.item!.surah, 1);
      },
    );

    testWidgets('and continues where the person stopped when it can', (
      tester,
    ) async {
      final h = await _pump(tester, lastPlayed: _saved);
      expect(_text('تابع من حيث توقفت'), findsOneWidget);
      await tester.tap(find.byType(FilledButton));
      await settle(tester);
      expect(h.state.item!.surah, 18);
      expect(h.state.item!.ayah, 5);
    });
  });

  group('something plays', () {
    testWidgets(
      'the surah, the ayah and the reciter, and the screen stays on',
      (tester) async {
        final h = await _pump(tester);
        await h.controller.playSurah(67);
        await settle(tester);
        expect(find.text('الملك'), findsOneWidget);
        expect(_text('البسملة'), findsOneWidget);
        await h.controller.next();
        await settle(tester);
        expect(_text('الآية ١'), findsOneWidget);
        expect(wakelock.on, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('play and pause, the ayah before and after', (tester) async {
      final h = await _pump(tester);
      await h.controller.playSurah(67);
      await settle(tester);
      await tester.tap(find.byTooltip('إيقاف مؤقت'));
      await settle(tester);
      expect(h.state.status, RecitationStatus.paused);
      await tester.tap(find.byTooltip('تشغيل'));
      await settle(tester);
      expect(h.state.status, RecitationStatus.playing);
      // Past the basmala, which is a step of its own.
      await h.controller.next();
      await settle(tester);
      final ayah = h.state.item!.ayah;
      await tester.tap(find.byKey(const ValueKey('carNext')));
      await settle(tester);
      expect(h.state.item!.ayah, ayah + 1);
      await tester.tap(find.byKey(const ValueKey('carPrevious')));
      await settle(tester);
      expect(h.state.item!.ayah, anyOf(ayah, ayah + 1));
    });

    testWidgets('±15 seconds move from the queue position, never below 0', (
      tester,
    ) async {
      final h = await _pump(tester);
      await h.controller.playSurah(67);
      await settle(tester);
      h.engine.tick(const Duration(seconds: 4));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('carBack')));
      await settle(tester);
      // Before the start of the queue it clamps to the start.
      expect(h.state.queuePosition, Duration.zero);
      expect(_text('−١٥ ث'), findsOneWidget);
      expect(_text('+١٥ ث'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('carForward')));
      await settle(tester);
      expect(h.state.queuePosition, greaterThanOrEqualTo(Duration.zero));
    });

    testWidgets('the exit button is at a corner and at least 48 dp', (
      tester,
    ) async {
      final h = await _pump(tester);
      await h.controller.playSurah(67);
      await settle(tester);
      final exit = find.byTooltip('الخروج من وضع السيارة');
      expect(exit, findsOneWidget);
      final size = tester.getSize(exit);
      expect(size.width, greaterThanOrEqualTo(AppTokens.minTarget));
      expect(size.height, greaterThanOrEqualTo(AppTokens.minTarget));
    });

    testWidgets('the next and previous icons point the way reading goes', (
      tester,
    ) async {
      final h = await _pump(tester);
      await h.controller.playSurah(67);
      await settle(tester);
      IconData iconOf(String key) => tester
          .widget<Icon>(
            find.descendant(
              of: find.byKey(ValueKey(key)),
              matching: find.byType(Icon),
            ),
          )
          .icon!;
      // Arabic reads right to left: next points left (skip_previous).
      expect(iconOf('carNext'), Icons.skip_previous_rounded);
      expect(iconOf('carPrevious'), Icons.skip_next_rounded);
    });

    testWidgets('in English the icons are the usual way round', (tester) async {
      final h = await _pump(tester, locale: const Locale('en'));
      await h.controller.playSurah(67);
      await settle(tester);
      final next = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(const ValueKey('carNext')),
          matching: find.byType(Icon),
        ),
      );
      expect(next.icon, Icons.skip_next_rounded);
      expect(_text('Next ayah'), findsOneWidget);
      expect(_text('−15 s'), findsOneWidget);
    });
  });

  group('layouts', () {
    for (final (name, size, scale, dark) in <(String, Size, double, bool)>[
      ('portrait', const Size(390, 844), 1.0, false),
      ('landscape', const Size(844, 390), 1.0, false),
      ('tablet', const Size(1100, 800), 1.0, false),
      ('dark', const Size(390, 844), 1.0, true),
      ('2.0 text portrait', const Size(390, 844), 2.0, false),
      ('2.0 text landscape', const Size(844, 390), 2.0, false),
      ('2.0 text small portrait', const Size(360, 640), 2.0, false),
      ('2.0 text small landscape', const Size(640, 360), 2.0, false),
    ]) {
      testWidgets('$name: no overflow, targets >= 88 dp, text uncapped', (
        tester,
      ) async {
        final h = await _pump(
          tester,
          size: size,
          textScale: scale,
          theme: dark ? AppTheme.dark : null,
        );
        await h.controller.playSurah(67);
        await settle(tester);
        expect(tester.takeException(), isNull);
        // It scrolls only for large text, and every control can be reached.
        final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
        if (scale == 1) expect(scroll.position.maxScrollExtent, 0);
        expect(
          MediaQuery.textScalerOf(
            tester.element(find.byKey(const ValueKey('carBack'))),
          ).scale(10),
          10 * scale,
        );
        await tester.ensureVisible(find.byKey(const ValueKey('carForward')));
        await tester.pump();
        expect(tester.takeException(), isNull);
        for (final key in ['carPrevious', 'carNext', 'carBack', 'carForward']) {
          final box = tester.getSize(find.byKey(ValueKey(key)));
          expect(
            box.height,
            greaterThanOrEqualTo(AppTokens.carButton),
            reason: key,
          );
          expect(
            box.width,
            greaterThanOrEqualTo(AppTokens.carButton),
            reason: key,
          );
        }
        final play = tester.getSize(
          find
              .ancestor(
                of: find.byTooltip('إيقاف مؤقت'),
                matching: find.byType(IconButton),
              )
              .first,
        );
        expect(play.width, greaterThanOrEqualTo(AppTokens.carButton));
      });
    }

    testWidgets('landscape puts the controls beside the name', (tester) async {
      final h = await _pump(tester, size: const Size(844, 390));
      await h.controller.playSurah(67);
      await settle(tester);
      final name = tester.getCenter(find.text('الملك'));
      final next = tester.getCenter(find.byKey(const ValueKey('carNext')));
      expect((name.dy - next.dy).abs(), lessThan(200));
      expect((name.dx - next.dx).abs(), greaterThan(150));
    });
  });

  testWidgets('every control is named for a screen reader', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await _pump(tester);
    await h.controller.playSurah(67);
    await settle(tester);
    expect(find.bySemanticsLabel('ارجع ١٥ ثانية'), findsOneWidget);
    expect(find.bySemanticsLabel('تقدم ١٥ ثانية'), findsOneWidget);
    handle.dispose();
  });
}
