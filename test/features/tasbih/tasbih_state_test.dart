import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/tasbih/domain/tasbih_state.dart';
import 'package:mre_quran/features/tasbih/domain/tasbih_subject.dart';

TasbihState _tapMany(TasbihState state, int times, String day) {
  var next = state;
  for (var i = 0; i < times; i++) {
    next = next.tap(day);
  }
  return next;
}

void main() {
  const day = '2026-12-21';

  group('counting', () {
    test('a tap adds one to the dhikr and to the day', () {
      final state = const TasbihState().tap(day).tap(day);
      expect(state.count, 2);
      expect(state.today(day), 2);
      expect(state.today('2026-12-20'), 0);
    });

    test(
      'a lap is its target: the ring is full on it and starts again after',
      () {
        var state = _tapMany(const TasbihState(), 32, day);
        expect((state.inLap, state.laps, state.atTarget), (32, 0, false));
        state = state.tap(day);
        expect((state.inLap, state.laps, state.atTarget), (33, 1, true));
        expect(state.progress, 1);
        state = state.tap(day);
        expect((state.inLap, state.laps, state.atTarget), (1, 1, false));
        expect(state.count, 34);
      },
    );

    test('the targets are 33, 99, 100 and none', () {
      expect(TasbihTarget.values.map((target) => target.size), [
        33,
        99,
        100,
        null,
      ]);
      final free = const TasbihState().withTarget(TasbihTarget.free);
      final counted = _tapMany(free, 250, day);
      expect((counted.inLap, counted.laps, counted.atTarget), (250, 0, false));
      expect(counted.progress, 0);
      final hundred = _tapMany(
        const TasbihState().withTarget(TasbihTarget.hundred),
        100,
        day,
      );
      expect(hundred.atTarget, isTrue);
    });

    test('the tap that ends a lap, and the one that reaches the goal, are '
        'told apart from the others', () {
      var state = _tapMany(const TasbihState().withGoal(34), 32, day);
      var next = state.tap(day);
      var result = state.resultOf(next, day);
      expect((result.lapDone, result.goalReached), (true, false));
      state = next;
      next = state.tap(day);
      result = state.resultOf(next, day);
      expect((result.lapDone, result.goalReached), (false, true));
      state = next;
      next = state.tap(day);
      result = state.resultOf(next, day);
      expect((result.lapDone, result.goalReached), (false, false));
    });

    test(
      'each dhikr has its own count, and keeps it when another is chosen',
      () {
        const subhan = 'سبحان الله';
        var state = _tapMany(const TasbihState(), 3, day);
        state = state.choose(TasbihSubject.custom(subhan));
        expect(state.count, 0);
        state = _tapMany(state, 5, day);
        expect(state.count, 5);
        state = state.choose(TasbihSubject.free);
        expect(state.count, 3);
        expect(state.today(day), 8);
        expect(
          [for (final item in state.counted) (item.text, item.count)],
          [(subhan, 5), ('', 3)],
        );
      },
    );

    test('the words written are tidied, and none is the free count', () {
      expect(TasbihSubject.custom('  سبحان   الله ').text, 'سبحان الله');
      expect(TasbihSubject.custom('   '), TasbihSubject.free);
    });
  });

  group('taking back and starting again', () {
    test('undo takes back the last tap from the dhikr and from its day', () {
      var state = _tapMany(const TasbihState(), 2, '2026-12-20');
      state = _tapMany(state, 1, day);
      state = state.undo();
      expect(
        (state.count, state.today(day), state.today('2026-12-20')),
        (2, 0, 2),
      );
      expect(state.days.containsKey(day), isFalse);
      state = state.undo().undo();
      expect((state.count, state.canUndo), (0, false));
      expect(state.undo(), same(state));
    });

    test('only the latest hundred taps can be taken back', () {
      final state = _tapMany(const TasbihState(), 130, day);
      expect(state.undoable, hasLength(TasbihState.undoDepth));
      expect(state.count, 130);
    });

    test('reset sends this dhikr to zero, keeps the day and others', () {
      var state = _tapMany(const TasbihState(), 4, day);
      state = state.choose(TasbihSubject.custom('الله أكبر'));
      state = _tapMany(state, 2, day).reset();
      expect(state.count, 0);
      expect(state.today(day), 6);
      state = state.choose(TasbihSubject.free);
      expect(state.count, 4);
      // The taps of the dhikr that was reset can no longer be taken back,
      // those of the other can.
      expect(state.undoable.every((tap) => tap.key == 'free'), isTrue);
    });
  });

  group('the days', () {
    test('the streak counts the days in a row up to today', () {
      var state = const TasbihState();
      for (final d in ['2026-12-18', '2026-12-19', '2026-12-20', day]) {
        state = state.tap(d);
      }
      expect(state.streak(day), 4);
      expect(state.streak('2026-12-20'), 3);
    });

    test(
      'a day with nothing yet today does not break it, a missed day does',
      () {
        final state = const TasbihState().tap('2026-12-19').tap('2026-12-20');
        expect(state.streak(day), 2);
        expect(state.streak('2026-12-22'), 0);
        final gap = const TasbihState().tap('2026-12-10').tap(day);
        expect(gap.streak(day), 1);
      },
    );

    test('the streak crosses a month and a year as the calendar does', () {
      var state = const TasbihState();
      for (final d in ['2025-12-30', '2025-12-31', '2026-01-01']) {
        state = state.tap(d);
      }
      expect(state.streak('2026-01-01'), 3);
    });

    test('a clock set back before the days counted gives no streak', () {
      final state = const TasbihState().tap('2026-12-20').tap(day);
      expect(state.streak('2026-12-01'), 0);
      expect(state.today('2026-12-01'), 0);
    });

    test('the last seven days are listed oldest first, empty days as zero', () {
      final state = _tapMany(const TasbihState(), 3, '2026-12-19').tap(day);
      final week = state.lastDays(day);
      expect(week.map((d) => d.day).first, '2026-12-15');
      expect(week.map((d) => d.day).last, day);
      expect(week.map((d) => d.count), [0, 0, 0, 0, 3, 0, 1]);
    });

    test('old days are dropped, the latest four hundred kept', () {
      var state = const TasbihState();
      var date = DateTime(2024);
      for (var i = 0; i < 430; i++) {
        state = state.tap(
          '${date.year}-${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}',
        );
        date = DateTime(date.year, date.month, date.day + 1);
      }
      final restored = TasbihState.fromJson(state.toJson());
      expect(restored.days.length, TasbihState.daysKept);
      expect(restored.days.containsKey('2024-01-01'), isFalse);
    });
  });

  group('what is kept', () {
    test('it reads back as it was written, but for the taps to take back', () {
      var state = const TasbihState()
          .choose(TasbihSubject.custom('لا إله إلا الله'))
          .withTarget(TasbihTarget.ninetyNine)
          .withGoal(300)
          .withKeepAwake(true)
          .withSound(true);
      state = _tapMany(state, 7, day);
      final restored = TasbihState.fromJson(state.toJson());
      expect(restored.subject, state.subject);
      expect(restored.target, TasbihTarget.ninetyNine);
      expect(restored.counts, state.counts);
      expect(restored.texts, state.texts);
      expect(restored.days, state.days);
      expect(
        (restored.goal, restored.keepAwake, restored.sound),
        (300, true, true),
      );
      expect(restored.undoable, isEmpty);
    });

    test('anything unreadable is left out and never stops the tasbih', () {
      expect(TasbihState.fromJson('nonsense').count, 0);
      final restored = TasbihState.fromJson({
        'subject': {'key': 'weird:1', 'text': 'x'},
        'target': 'nothing',
        'counts': {
          'free': {'count': -4, 'text': ''},
          'custom:ok': {'count': 5, 'text': 'ok'},
          'other:1': {'count': 9, 'text': 'z'},
        },
        'days': {'2026-12-21': 3, 'yesterday': 4, '2026-12-20': -1},
        'goal': 'many',
      });
      expect(restored.subject, TasbihSubject.free);
      expect(restored.target, TasbihTarget.thirtyThree);
      expect(restored.counts, {'custom:ok': 5});
      expect(restored.days, {'2026-12-21': 3});
      expect(restored.goal, 0);
    });

    test('the goal is held between none and the largest', () {
      expect(const TasbihState().withGoal(-5).goal, 0);
      expect(const TasbihState().withGoal(10000000).goal, TasbihState.maxGoal);
    });
  });
}
