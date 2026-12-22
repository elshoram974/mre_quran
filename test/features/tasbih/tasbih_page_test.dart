import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/sounds/count_sounds.dart';
import 'package:mre_quran/features/tasbih/application/tasbih_providers.dart';
import 'package:mre_quran/features/tasbih/domain/tasbih_state.dart';
import 'package:mre_quran/features/tasbih/presentation/tasbih_page.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

import '../../helpers/tasbih_app.dart';

final _counter = find.byKey(const ValueKey('tasbihCounter'));

/// A touch on the counting area, far from the ring.
Future<void> _tapArea(WidgetTester tester, [int times = 1]) async {
  final area = tester.getRect(_counter);
  for (var i = 0; i < times; i++) {
    await tester.tapAt(area.topLeft + const Offset(12, 12));
    await tester.pump();
  }
}

class _FakeWakelock extends WakelockPlusPlatformInterface {
  bool on = false;

  @override
  Future<void> toggle({required bool enable}) async => on = enable;

  @override
  Future<bool> get enabled async => on;
}

void main() {
  late WakelockPlusPlatformInterface original;
  late _FakeWakelock wakelock;

  setUp(() {
    original = wakelockPlusPlatformInstance;
    wakelock = _FakeWakelock();
    wakelockPlusPlatformInstance = wakelock;
  });
  tearDown(() => wakelockPlusPlatformInstance = original);

  group('counting', () {
    testWidgets('Arabic, right to left: a touch anywhere on the counter adds '
        'one, in Arabic-Indic digits', (tester) async {
      final h = await pumpTasbih(tester);
      expect(
        Directionality.of(tester.element(find.byType(TasbihPage))),
        TextDirection.rtl,
      );
      expect(find.text('المسبحة'), findsOneWidget);
      expect(find.text('٠'), findsOneWidget);
      expect(find.text('من ٣٣'), findsOneWidget);
      await _tapArea(tester);
      expect(find.text('١'), findsOneWidget);
      await tester.tapAt(tester.getCenter(find.text('١')));
      await tester.pump();
      expect(find.text('٢'), findsOneWidget);
      expect(find.text('اليوم: ٢'), findsOneWidget);
      expect(h.haptics.calls, ['tick', 'tick']);
    });

    testWidgets('a click for each count only when the person asked for it', (
      tester,
    ) async {
      final h = await pumpTasbih(
        tester,
        repository: MemoryTasbihRepository(const TasbihState(sound: true)),
      );
      await _tapArea(tester, 3);
      expect(h.sounds.calls, List.filled(3, CountSound.tick));
      expect(h.haptics.calls, ['tick', 'tick', 'tick']);
      h.container.read(tasbihProvider.notifier).setSound(false);
      await tester.pump();
      await _tapArea(tester, 2);
      expect(h.sounds.calls, hasLength(3), reason: 'switched off, it is quiet');
      expect(h.haptics.calls, hasLength(5), reason: 'the vibration goes on');
    });

    testWidgets('counting sounds from the settings sound here too, once for '
        'each count, a chime for a lap', (tester) async {
      final h = await pumpTasbih(
        tester,
        repository: MemoryTasbihRepository(const TasbihState(sound: true)),
        countingSounds: true,
      );
      await _tapArea(tester, 33);
      expect(h.sounds.calls, [
        ...List.filled(32, CountSound.tick),
        CountSound.step,
      ]);
    });

    testWidgets('English, left to right, Western digits', (tester) async {
      await pumpTasbih(tester, locale: 'en');
      expect(
        Directionality.of(tester.element(find.byType(TasbihPage))),
        TextDirection.ltr,
      );
      await _tapArea(tester, 3);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('of 33'), findsOneWidget);
      expect(find.text('Today: 3'), findsOneWidget);
      expect(find.text('No full lap yet'), findsOneWidget);
    });

    testWidgets('a firmer pulse ends a lap, a lap is counted, and the next '
        'count starts a new one', (tester) async {
      final h = await pumpTasbih(tester, locale: 'en');
      await _tapArea(tester, 33);
      expect(h.haptics.calls.where((c) => c == 'tick'), hasLength(32));
      expect(h.haptics.calls.last, 'step');
      expect(find.text('1 full lap'), findsOneWidget);
      expect(
        find.descendant(of: _counter, matching: find.text('33')),
        findsOneWidget,
      );
      await _tapArea(tester);
      expect(
        find.descendant(of: _counter, matching: find.text('1')),
        findsOneWidget,
      );
      expect(find.text('1 full lap'), findsOneWidget);
    });

    testWidgets('the targets 33, 99, 100 and free', (tester) async {
      await pumpTasbih(tester, locale: 'en');
      await tester.tap(find.text('99'));
      await tester.pumpAndSettle();
      expect(find.text('of 99'), findsOneWidget);
      await tester.tap(find.text('100'));
      await tester.pumpAndSettle();
      expect(find.text('of 100'), findsOneWidget);
      await tester.tap(find.text('Free'));
      await tester.pumpAndSettle();
      expect(find.textContaining('of 100'), findsNothing);
      expect(find.textContaining('full lap'), findsNothing);
      await _tapArea(tester, 120);
      expect(find.text('120'), findsOneWidget);
    });

    testWidgets('undo takes back the last count and is dimmed when there is '
        'nothing to take back', (tester) async {
      await pumpTasbih(tester, locale: 'en');
      await _tapArea(tester, 2);
      expect(find.text('2'), findsOneWidget);
      await tester.tap(find.text('Undo the last count'));
      await tester.pump();
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Today: 1'), findsOneWidget);
      await tester.tap(find.text('Undo the last count'));
      await tester.pump();
      expect(find.text('0'), findsOneWidget);
      // Nothing left: the action is inert.
      await tester.tap(find.text('Undo the last count'));
      await tester.pump();
      expect(find.text('0'), findsOneWidget);
      expect(find.text('Today: 0'), findsOneWidget);
    });

    testWidgets('start again asks first; keeping the count leaves it, the '
        'quiet button throws it away and the day stays', (tester) async {
      final h = await pumpTasbih(tester, locale: 'en');
      await _tapArea(tester, 5);
      await tester.tap(find.text('Start again'));
      await tester.pumpAndSettle();
      expect(find.text('Start this count again?'), findsOneWidget);
      await tester.tap(find.text('Keep the count'));
      await tester.pumpAndSettle();
      expect(find.text('5'), findsOneWidget);
      await tester.tap(find.text('Start again'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Start again'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('0'), findsOneWidget);
      expect(find.text('Today: 5'), findsOneWidget);
      expect(h.repository.state.count, 0);
    });

    testWidgets('with animations off a count is still taken and nothing is '
        'animated', (tester) async {
      await pumpTasbih(tester, disableAnimations: true);
      await _tapArea(tester, 4);
      expect(find.text('٤'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(
        tester
            .widgetList<AnimatedScale>(find.byType(AnimatedScale))
            .every((scale) => scale.duration == Duration.zero),
        isTrue,
      );
    });

    testWidgets('the counts are kept: the page opens as it was left', (
      tester,
    ) async {
      final repository = MemoryTasbihRepository();
      await pumpTasbih(tester, repository: repository, locale: 'en');
      await _tapArea(tester, 7);
      await tester.pumpAndSettle();
      expect(repository.state.count, 7);
      await pumpTasbih(tester, repository: repository, locale: 'en');
      expect(find.text('7'), findsOneWidget);
      expect(find.text('Today: 7'), findsOneWidget);
    });

    testWidgets('the page is drawn at once but deaf until the saved counts '
        'are read, so no tap is lost under them', (tester) async {
      final repository = MemoryTasbihRepository(
        const TasbihState().tap('2026-12-21').tap('2026-12-21'),
      )..hold = Completer<void>();
      await pumpTasbih(
        tester,
        repository: repository,
        locale: 'en',
        settle: false,
      );
      await tester.pump();
      expect(find.text('Tasbih'), findsOneWidget);
      await tester.tapAt(
        tester.getRect(_counter).topLeft + const Offset(12, 12),
      );
      await tester.pump();
      repository.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);
    });
  });

  group('the dhikr', () {
    testWidgets('written by the person: counted on its own, the free count '
        'is kept', (tester) async {
      await pumpTasbih(tester, locale: 'en');
      await _tapArea(tester, 3);
      await tester.tap(find.text('Free count'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'سبحان الله وبحمده');
      await tester.pump();
      await tester.tap(find.text('Use it'));
      await tester.pumpAndSettle();
      expect(find.text('سبحان الله وبحمده'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      await _tapArea(tester, 2);
      expect(find.text('Today: 5'), findsOneWidget);
      // Back to the free count: its three are as they were.
      await tester.tap(find.text('سبحان الله وبحمده'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Free count').last);
      await tester.pumpAndSettle();
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('chosen from the adhkar, found by its words, and then '
        'listed with its count', (tester) async {
      await pumpTasbih(tester, locale: 'en');
      await tester.tap(find.text('Free count'));
      await tester.pumpAndSettle();
      expect(find.text('From the adhkar'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'ذكر 2');
      await tester.pumpAndSettle();
      expect(find.text('ذكر 1'), findsNothing);
      // The fixture has the same words in its two lists.
      expect(find.text('ذكر 2'), findsWidgets);
      await tester.tap(find.text('ذكر 2').last);
      await tester.pumpAndSettle();
      expect(find.text('ذكر 2'), findsOneWidget);
      await _tapArea(tester);
      await tester.tap(find.text('ذكر 2'));
      await tester.pumpAndSettle();
      expect(find.text("Each dhikr's count"), findsOneWidget);
    });

    testWidgets('a search that finds nothing says so', (tester) async {
      await pumpTasbih(tester, locale: 'en');
      await tester.tap(find.text('Free count'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('Nothing found'), findsOneWidget);
    });
  });
}
