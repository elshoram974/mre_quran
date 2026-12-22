import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/widgets/app_switch_tile.dart';
import 'package:mre_quran/core/config/store_links.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/tasbih/domain/tasbih_state.dart';
import 'package:mre_quran/features/tasbih/domain/tasbih_subject.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

import '../../helpers/tasbih_app.dart';

final _counter = find.byKey(const ValueKey('tasbihCounter'));

Future<void> _tapArea(WidgetTester tester, [int times = 1]) async {
  final area = tester.getRect(_counter);
  for (var i = 0; i < times; i++) {
    await tester.tapAt(area.topLeft + const Offset(12, 12));
    await tester.pump();
  }
}

/// Scrolls the page to the counting area, if it is not yet there.
Future<void> _reveal(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    _counter,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

class _FakeWakelock extends WakelockPlusPlatformInterface {
  bool on = false;

  @override
  Future<void> toggle({required bool enable}) async => on = enable;

  @override
  Future<bool> get enabled async => on;
}

const _stores = [
  StoreLink('Google Play', 'https://play.example/app'),
  StoreLink('App Store', 'https://apps.example/app'),
];

void main() {
  late WakelockPlusPlatformInterface original;
  late _FakeWakelock wakelock;

  setUp(() {
    original = wakelockPlusPlatformInstance;
    wakelock = _FakeWakelock();
    wakelockPlusPlatformInstance = wakelock;
  });
  tearDown(() => wakelockPlusPlatformInstance = original);

  group('sharing the count', () {
    testWidgets('goes through the shared footer, with the stores', (
      tester,
    ) async {
      final h = await pumpTasbih(tester, locale: 'en', stores: _stores);
      await _tapArea(tester, 4);
      await tester.tap(find.text('Share the count'));
      await tester.pumpAndSettle();
      expect(h.sharer.texts, hasLength(1));
      final text = h.sharer.texts.single;
      expect(text, startsWith('Tasbih\nCounted 4 times.\n'));
      expect(text, contains('Google Play: https://play.example/app'));
      expect(text, contains('App Store: https://apps.example/app'));
      // In English the footer is not pushed to the right.
      expect(text, isNot(contains('\u200f')));
    });

    testWidgets('in Arabic: Arabic-Indic digits, the footer from the right, '
        'and the dhikr named', (tester) async {
      final h = await pumpTasbih(
        tester,
        stores: _stores,
        repository: MemoryTasbihRepository(
          const TasbihState(subject: TasbihSubject.free)
              .choose(TasbihSubject.custom('سبحان الله')),
        ),
      );
      await _tapArea(tester, 3);
      await tester.tap(find.text('شارك العدّ'));
      await tester.pumpAndSettle();
      final text = h.sharer.texts.single;
      expect(text, startsWith('سبحان الله\n'));
      expect(text, contains('٣'));
      expect(text, contains('\u200fGoogle Play: https://play.example/app'));
    });

    testWidgets('with no store to point to it is the count alone', (
      tester,
    ) async {
      final h = await pumpTasbih(tester, locale: 'en');
      await _tapArea(tester, 2);
      await tester.tap(find.text('Share the count'));
      await tester.pumpAndSettle();
      expect(h.sharer.texts.single, 'Tasbih\nCounted 2 times.');
    });
  });

  group('statistics and options', () {
    testWidgets('today, the days in a row and the last week', (tester) async {
      final repository = MemoryTasbihRepository(
        const TasbihState(
          days: {'2026-12-19': 10, '2026-12-20': 20, '2026-12-21': 30},
        ),
      );
      await pumpTasbih(tester, repository: repository, locale: 'en');
      await tester.tap(find.text('Statistics and options'));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('30'), findsWidgets);
      expect(find.text('3 days'), findsOneWidget);
      expect(find.text('The last seven days'), findsOneWidget);
      expect(find.text('No goal'), findsOneWidget);
      expect(find.text('Counts are kept on this phone only.'), findsOneWidget);
    });

    testWidgets('the daily goal goes up and down in steps, and reaching it '
        'is said', (tester) async {
      final repository = MemoryTasbihRepository(
        const TasbihState(days: {'2026-12-21': 150}),
      );
      await pumpTasbih(tester, repository: repository, locale: 'en');
      await tester.tap(find.text('Statistics and options'));
      await tester.pumpAndSettle();
      Future<void> press(String tooltip) async {
        await tester.ensureVisible(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
      }

      expect(find.text("You reached today's goal"), findsNothing);
      await press('Raise the goal');
      expect(find.text('100 a day'), findsOneWidget);
      expect(repository.state.goal, 100);
      expect(find.text("You reached today's goal"), findsOneWidget);
      await press('Raise the goal');
      expect(find.text('200 a day'), findsOneWidget);
      expect(find.text("You reached today's goal"), findsNothing);
      await press('Lower the goal');
      await press('Lower the goal');
      expect(find.text('No goal'), findsOneWidget);
      expect(repository.state.goal, 0);
    });

    testWidgets('keeping the screen on is asked for while the page is open '
        'and let go of when it closes', (tester) async {
      final repository = MemoryTasbihRepository();
      await pumpTasbih(tester, repository: repository, locale: 'en');
      expect(wakelock.on, isFalse);
      await tester.tap(find.text('Statistics and options'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Keep the screen on'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep the screen on'));
      await tester.pumpAndSettle();
      expect(repository.state.keepAwake, isTrue);
      expect(wakelock.on, isTrue);
      await tester.tap(find.text('Keep the screen on'));
      await tester.pumpAndSettle();
      expect(repository.state.keepAwake, isFalse);
      expect(wakelock.on, isFalse);
    });
  });

  group('the click of a count', () {
    testWidgets('is a switch in the options, off at first and kept', (
      tester,
    ) async {
      final repository = MemoryTasbihRepository();
      await pumpTasbih(tester, repository: repository, locale: 'en');
      await tester.tap(find.text('Statistics and options'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Click for each count'));
      await tester.pumpAndSettle();
      expect(repository.state.sound, isFalse);
      await tester.tap(find.text('Click for each count'));
      await tester.pumpAndSettle();
      expect(repository.state.sound, isTrue);
      await tester.tap(find.text('Click for each count'));
      await tester.pumpAndSettle();
      expect(repository.state.sound, isFalse);
    });

    testWidgets('shows on, and says why, when counting sounds are on for '
        'everything', (tester) async {
      final repository = MemoryTasbihRepository();
      await pumpTasbih(
        tester,
        repository: repository,
        locale: 'en',
        countingSounds: true,
      );
      await tester.tap(find.text('Statistics and options'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Click for each count'));
      await tester.pumpAndSettle();
      expect(
        find.text("On for all counting, from the app's settings"),
        findsOneWidget,
      );
      final tile = tester.widget<AppSwitchTile>(
        find.widgetWithText(AppSwitchTile, 'Click for each count'),
      );
      expect(tile.value, isTrue);
      expect(tile.onChanged, isNull);
    });
  });

  group('the page fits every window, language, theme and text size', () {
    const sizes = <String, Size>{
      'compact phone': Size(360, 640),
      'big phone': Size(430, 932),
      'medium, a tablet standing': Size(700, 1000),
      'medium, wide and short': Size(720, 400),
      'expanded': Size(1200, 800),
      'a phone on its side': Size(640, 360),
    };
    for (final MapEntry(key: name, value: size) in sizes.entries) {
      for (final locale in const ['ar', 'en']) {
        for (final scale in const [1.0, 2.0]) {
          testWidgets('$name, $locale, text x$scale: nothing overflows and '
              'a touch counts', (tester) async {
            await pumpTasbih(
              tester,
              locale: locale,
              size: size,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            // Where the page scrolls, the counting area is scrolled to.
            await _reveal(tester);
            // The counting area has room to be touched. Where the window is
            // too short for a ring and its labels it scrolls, and what shows
            // of it is still a place to touch.
            final area = tester.getRect(_counter);
            expect(area.width, greaterThanOrEqualTo(180));
            expect(area.height, greaterThanOrEqualTo(180));
            final shown = area.intersect(Offset.zero & size);
            expect(shown.width, greaterThanOrEqualTo(180));
            expect(shown.height, greaterThanOrEqualTo(120));
            await _tapArea(tester, 2);
            expect(tester.takeException(), isNull);
            final two = locale == 'ar' ? '٢' : '2';
            expect(
              find.descendant(of: _counter, matching: find.text(two)),
              findsOneWidget,
            );
          });
        }
      }
    }

    testWidgets('dark', (tester) async {
      await pumpTasbih(tester, theme: AppTheme.dark, locale: 'en');
      expect(tester.takeException(), isNull);
      await _tapArea(tester, 3);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('dark, in Arabic, with the page on its side', (tester) async {
      await pumpTasbih(
        tester,
        theme: AppTheme.dark,
        size: const Size(1000, 600),
      );
      expect(tester.takeException(), isNull);
      await _tapArea(tester);
      expect(find.text('١'), findsOneWidget);
    });

    testWidgets('on an iPhone', (tester) async {
      await pumpTasbih(
        tester,
        locale: 'en',
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
      );
      expect(tester.takeException(), isNull);
      await _tapArea(tester, 2);
      expect(find.text('2'), findsOneWidget);
      await tester.tap(find.text('Start again'));
      await tester.pumpAndSettle();
      expect(find.text('Start this count again?'), findsOneWidget);
    });

    testWidgets('on a window as short as a phone on its side the page '
        'scrolls to reach the controls', (tester) async {
      await pumpTasbih(tester, locale: 'en', size: const Size(420, 360));
      expect(tester.takeException(), isNull);
      // The controls and the counter do not fit: the page scrolls.
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
      await _reveal(tester);
      await _tapArea(tester);
      expect(find.text('1'), findsWidgets);
    });
  });
}
