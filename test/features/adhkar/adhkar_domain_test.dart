import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_progress.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/features/adhkar/domain/reminder_setting.dart';

import '../../helpers/adhkar_fixtures.dart';

final _t = DateTime(2026, 10, 8, 9);

void main() {
  final catalog = fixtureCatalog();
  final morning = catalog.byId('morning')!;
  final evening = catalog.byId('evening')!;

  group('AdhkarProgress', () {
    test('counts up to the repeat count and no further', () {
      var progress = const AdhkarProgress(day: '2026-10-08');
      final second = morning.entries[1]; // repeat 3
      for (var i = 0; i < 5; i++) {
        progress = progress.increment(morning, second, now: _t);
      }
      expect(progress.countOf(morning, second), 3);
      expect(progress.isDone(morning, second), isTrue);
      expect(progress.isComplete(morning), isFalse);
    });

    test('finishing every entry completes the collection', () {
      var progress = const AdhkarProgress(day: '2026-10-08');
      for (final entry in morning.entries) {
        for (var i = 0; i < entry.repeat; i++) {
          progress = progress.increment(morning, entry, now: _t);
        }
      }
      expect(progress.isComplete(morning), isTrue);
      expect(progress.doneRepeats(morning), morning.requiredRepeats());
    });

    test('the list last stopped in is the one counted most recently, not '
        'finished', () {
      final all = catalog.collections;
      var progress = const AdhkarProgress(day: '2026-10-08');
      expect(progress.lastInProgress(all), isNull);
      progress = progress.increment(morning, morning.entries.first, now: _t);
      expect(progress.lastInProgress(all), morning);
      // Counted later, so it is where the person is now.
      progress = progress.increment(
        evening,
        evening.entries.first,
        now: _t.add(const Duration(minutes: 5)),
      );
      expect(progress.lastInProgress(all), evening);
      // A list that is finished is not one to go back to.
      for (final entry in evening.entries) {
        for (var i = 0; i < entry.repeat; i++) {
          progress = progress.increment(
            evening,
            entry,
            now: _t.add(const Duration(minutes: 6)),
          );
        }
      }
      expect(progress.lastInProgress(all), morning);
    });

    group('a dhikr said only after some prayers', () {
      final after = AdhkarCollection(
        id: 'after_prayer',
        titles: const {'ar': 'بعد الصلاة'},
        icon: AdhkarIcon.prayer,
        group: kPrayer,
        entries: [
          dhikr(1, repeat: 2),
          dhikr(2, repeat: 3, onlyAfter: {'maghrib'}),
          dhikr(3),
        ],
      );
      AdhkarProgress said(Iterable<(int, int)> counts) {
        var progress = const AdhkarProgress(day: '2026-10-08');
        for (final (index, times) in counts) {
          for (var i = 0; i < times; i++) {
            progress = progress.increment(after, after.entries[index], now: _t);
          }
        }
        return progress;
      }

      test('is waited for after a prayer it names, and not after another', () {
        final others = said([(0, 2), (2, 1)]);
        expect(others.isComplete(after, afterPrayer: 'dhuhr'), isTrue);
        expect(others.isComplete(after, afterPrayer: 'maghrib'), isFalse);
        expect(
          said([(0, 2), (1, 3), (2, 1)])
              .isComplete(after, afterPrayer: 'maghrib'),
          isTrue,
        );
      });

      test('is optional while the prayer is not known', () {
        final progress = said([(0, 2), (2, 1)]);
        expect(progress.isComplete(after), isTrue);
        expect(after.entries[1].isExcludedAfter(null), isFalse);
        expect(after.entries[1].isExcludedAfter('asr'), isTrue);
        expect(after.entries[1].isExcludedAfter('maghrib'), isFalse);
      });

      test('counts only what the list waits for in the numbers', () {
        // Two of the first, none of the Maghrib one, none of the last.
        final progress = said([(0, 2)]);
        expect(after.requiredRepeats(afterPrayer: 'isha'), 3);
        expect(after.requiredRepeats(afterPrayer: 'maghrib'), 6);
        expect(progress.doneRepeats(after, afterPrayer: 'isha'), 2);
        expect(progress.doneEntries(after, afterPrayer: 'isha'), 1);
        expect(progress.doneEntries(after, afterPrayer: 'maghrib'), 1);
        // Saying it anyway is allowed but does not move the numbers.
        final extra = said([(0, 2), (1, 3)]);
        expect(extra.doneRepeats(after, afterPrayer: 'isha'), 2);
      });

      test('a list finished after Isha is not "in progress"', () {
        final progress = said([(0, 2), (2, 1)]);
        expect(progress.lastInProgress([after], afterPrayer: 'isha'), isNull);
        expect(progress.lastInProgress([after], afterPrayer: 'maghrib'), after);
      });
    });

    test('undo takes one back and never goes below zero', () {
      final entry = morning.entries[1];
      var progress = const AdhkarProgress(day: '2026-10-08')
          .increment(morning, entry, now: _t)
          .increment(morning, entry, now: _t);
      progress = progress.decrement(morning, entry, now: _t);
      expect(progress.countOf(morning, entry), 1);
      progress = progress
          .decrement(morning, entry, now: _t)
          .decrement(morning, entry, now: _t);
      expect(progress.countOf(morning, entry), 0);
      expect(progress.counts, isEmpty);
    });

    test('reset clears one collection and keeps the other', () {
      final progress = const AdhkarProgress(day: '2026-10-08')
          .increment(morning, morning.entries.first, now: _t)
          .increment(evening, evening.entries.first, now: _t);
      final cleared = progress.reset(morning);
      expect(cleared.countOf(morning, morning.entries.first), 0);
      expect(cleared.countOf(evening, evening.entries.first), 1);
    });

    test('resetting one dhikr leaves the other counts intact', () {
      final progress = const AdhkarProgress(day: '2026-10-08')
          .increment(morning, morning.entries.first, now: _t)
          .increment(morning, morning.entries[1], now: _t)
          .increment(evening, evening.entries.first, now: _t);
      final cleared = progress.resetDhikr(morning, morning.entries.first);
      expect(cleared.countOf(morning, morning.entries.first), 0);
      expect(cleared.countOf(morning, morning.entries[1]), 1);
      expect(cleared.countOf(evening, evening.entries.first), 1);
      expect(cleared.touched[morning.id], progress.touched[morning.id]);
    });

    test('the same order in two collections is counted apart', () {
      final progress = const AdhkarProgress(day: '2026-10-08')
          .increment(morning, morning.entries.first, now: _t);
      expect(progress.countOf(evening, evening.entries.first), 0);
    });

    test('saved counts from another day are dropped', () {
      final json = const AdhkarProgress(
        day: '2026-10-07',
        counts: {'morning:1': 1},
      ).toJson();
      expect(AdhkarProgress.fromJson(json, day: '2026-10-08').counts, isEmpty);
      expect(AdhkarProgress.fromJson(json, day: '2026-10-07').counts, {
        'morning:1': 1,
      });
      expect(
        AdhkarProgress.fromJson('junk', day: '2026-10-08').counts,
        isEmpty,
      );
    });

    test('formats the day with zero padding', () {
      expect(AdhkarProgress.dayOf(DateTime(2026, 1, 5)), '2026-01-05');
    });
  });

  group('prayer window', () {
    final prayer = fixtureCatalogWithPrayer().byId('after_prayer')!;
    final start = DateTime(2026, 10, 8, 13);

    test('counts survive inside the window and clear after it', () {
      final progress = const AdhkarProgress(day: '2026-10-08')
          .increment(prayer, prayer.entries.first, now: start);
      expect(progress.isSessionActive(prayer, start), isTrue);
      expect(
        progress
            .settle([prayer], start.add(const Duration(minutes: 29)))
            .countOf(prayer, prayer.entries.first),
        1,
      );
      final later = start.add(const Duration(minutes: 31));
      expect(progress.isSessionActive(prayer, later), isFalse);
      expect(
        progress.settle([prayer], later).countOf(prayer, prayer.entries.first),
        0,
      );
    });

    test('each tap extends the window', () {
      var progress = const AdhkarProgress(day: '2026-10-08')
          .increment(prayer, prayer.entries.first, now: start);
      progress = progress.increment(
        prayer,
        prayer.entries.first,
        now: start.add(const Duration(minutes: 25)),
      );
      final later = start.add(const Duration(minutes: 50));
      expect(progress.isSessionActive(prayer, later), isTrue);
      // A clock set back by days ends the session too.
      expect(
        progress.isSessionActive(
          prayer,
          start.subtract(const Duration(days: 2)),
        ),
        isFalse,
      );
      expect(
        progress.settle([prayer], later).countOf(prayer, prayer.entries.first),
        2,
      );
    });

    test('a whole-day list is never cleared by the clock', () {
      final progress = const AdhkarProgress(day: '2026-10-08')
          .increment(morning, morning.entries.first, now: start);
      expect(
        progress
            .settle([morning], start.add(const Duration(hours: 9)))
            .countOf(morning, morning.entries.first),
        1,
      );
    });

    test('the touch times are saved and read back', () {
      final progress = const AdhkarProgress(day: '2026-10-08')
          .increment(prayer, prayer.entries.first, now: start);
      final back = AdhkarProgress.fromJson(
        progress.toJson(),
        day: '2026-10-08',
      );
      expect(back.touched, progress.touched);
      expect(back.isSessionActive(prayer, start), isTrue);
    });
  });

  group('suggestedAt', () {
    test('leads with the collection whose time is nearest', () {
      expect(catalog.suggestedAt(8 * 60)!.id, 'morning');
      expect(catalog.suggestedAt(13 * 60)!.id, 'evening');
      expect(catalog.suggestedAt(22 * 60)!.id, 'evening');
      expect(catalog.suggestedAt(2 * 60)!.id, 'morning');
    });

    group('between the prayers', () {
      final day = DateTime(2026, 10, 8);
      DateTime at(int hour, [int minute = 0]) =>
          DateTime(day.year, day.month, day.day, hour, minute);
      final full = AdhkarCatalog([
        ...catalog.collections,
        AdhkarCollection(
          id: 'sleep',
          titles: const {'ar': 'النوم'},
          icon: AdhkarIcon.sleep,
          group: kDaily,
          reminderMinutes: 1350,
          entries: [dhikr(1)],
        ),
      ]);

      String? suggested(AdhkarCatalog from, DateTime now) => from
          .suggestedBetweenPrayers(
            now: now,
            fajr: at(4, 50),
            dhuhr: at(11, 45),
            isha: at(19, 15),
          )
          ?.id;

      test('the morning list runs from Fajr until Dhuhr', () {
        expect(suggested(full, at(4, 50)), 'morning');
        expect(suggested(full, at(11, 30)), 'morning');
      });

      test('the evening list is not offered before noon, but from Dhuhr', () {
        // By the clock alone it is offered from 11:31.
        expect(full.suggestedAt(11 * 60 + 31)!.id, 'evening');
        expect(suggested(full, at(11, 44)), 'morning');
        expect(suggested(full, at(11, 45)), 'evening');
        expect(suggested(full, at(19, 14)), 'evening');
      });

      test('the sleep list runs from Isha until Fajr', () {
        expect(suggested(full, at(19, 15)), 'sleep');
        expect(suggested(full, at(1)), 'sleep');
        expect(suggested(full, at(4, 49)), 'sleep');
      });

      test('a catalog without the list falls back to the nearest time', () {
        expect(suggested(catalog, at(21)), 'evening');
        expect(suggested(catalog, at(2)), 'morning');
      });
    });

    test('is the first collection when none has a time, null when empty', () {
      final plain = AdhkarCatalog([
        AdhkarCollection(
          id: 'a',
          titles: const {'ar': 'أ'},
          icon: AdhkarIcon.generic,
          group: kDaily,
          entries: [dhikr(1)],
        ),
      ]);
      expect(plain.suggestedAt(600)!.id, 'a');
      expect(const AdhkarCatalog([]).suggestedAt(600), isNull);
    });
  });

  group('reminders', () {
    test('a setting round-trips and unreadable data is ignored', () {
      const setting = ReminderSetting(enabled: true, minutes: 330);
      expect(ReminderSetting.tryFromJson(setting.toJson()), setting);
      expect(setting.hour, 5);
      expect(setting.minute, 30);
      expect(ReminderSetting.tryFromJson({'on': true, 'm': 1440}), isNull);
      expect(ReminderSetting.tryFromJson({'on': 'yes', 'm': 1}), isNull);
      expect(ReminderSetting.tryFromJson(null), isNull);
    });

    test('reads HH:mm only', () {
      expect(ReminderSetting.parseClock('05:30'), 330);
      expect(ReminderSetting.parseClock('23:59'), 1439);
      expect(ReminderSetting.parseClock('24:00'), isNull);
      expect(ReminderSetting.parseClock('5:30'), isNull);
      expect(ReminderSetting.parseClock(530), isNull);
    });

    test('payloads carry the collection id and ids are stable', () {
      final payload = ReminderPayload.forCollection('morning');
      expect(ReminderPayload.collectionId(payload), 'morning');
      expect(ReminderPayload.collectionId('other:1'), isNull);
      expect(ReminderPayload.collectionId('adhkar:'), isNull);
      expect(
        ReminderPayload.notificationId('morning'),
        ReminderPayload.notificationId('morning'),
      );
      expect(
        ReminderPayload.notificationId('morning'),
        isNot(ReminderPayload.notificationId('evening')),
      );
      expect(ReminderPayload.notificationId('morning'), lessThan(1 << 31));
    });
  });
}
