import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tzdata.initializeTimeZones();

  final cairo = tz.getLocation('Africa/Cairo');
  final berlin = tz.getLocation('Europe/Berlin');

  tz.TZDateTime first(
    tz.TZDateTime now,
    int minutes, {
    int? weekday,
    int? dayOfMonth,
  }) => LocalReminderScheduler.firstFiring(
    now,
    minutes: minutes,
    weekday: weekday,
    dayOfMonth: dayOfMonth,
  );

  /// The local date and time of [at], to compare at a glance.
  (int, int, int, int, int) local(tz.TZDateTime at) =>
      (at.year, at.month, at.day, at.hour, at.minute);

  group('the first firing keeps the time across a clock change', () {
    test('Cairo: summer time starts the next night', () {
      // The clocks go from midnight to one on Friday 24 April 2026.
      final now = tz.TZDateTime(cairo, 2026, 4, 23, 22);
      expect(
        tz.TZDateTime(cairo, 2026, 4, 24, 12).timeZoneOffset,
        isNot(now.timeZoneOffset),
        reason: 'the database knows the change',
      );
      expect(local(first(now, 21 * 60)), (2026, 4, 24, 21, 0));
    });

    test('Cairo: a weekly reminder planned days before the change', () {
      // Monday 20 April; the reminder is for Fridays at nine.
      final now = tz.TZDateTime(cairo, 2026, 4, 20, 10);
      final at = first(now, 9 * 60, weekday: DateTime.friday);
      expect(local(at), (2026, 4, 24, 9, 0));
      expect(at.weekday, DateTime.friday);
    });

    test('Cairo: summer time ends the next night', () {
      // The clocks go from midnight back to eleven at the end of Thursday
      // 29 October 2026.
      final now = tz.TZDateTime(cairo, 2026, 10, 29, 9);
      expect(local(first(now, 8 * 60)), (2026, 10, 30, 8, 0));
    });

    test('Berlin: summer time starts', () {
      // The clocks go from two to three on Sunday 29 March 2026.
      final now = tz.TZDateTime(berlin, 2026, 3, 28, 22);
      expect(local(first(now, 21 * 60)), (2026, 3, 29, 21, 0));
    });

    test('Berlin: a weekly reminder over the end of summer time', () {
      // Wednesday 21 October; the clocks go back on Sunday 25 October.
      final now = tz.TZDateTime(berlin, 2026, 10, 21, 12);
      final at = first(now, 7 * 60 + 30, weekday: DateTime.monday);
      expect(local(at), (2026, 10, 26, 7, 30));
    });

    test('Berlin: a monthly reminder over the change', () {
      final now = tz.TZDateTime(berlin, 2026, 3, 20, 12);
      expect(local(first(now, 9 * 60, dayOfMonth: 15)), (2026, 4, 15, 9, 0));
    });

    test('a time that does not exist that day waits for the next day', () {
      // Half past two is skipped in Berlin on 29 March 2026.
      final now = tz.TZDateTime(berlin, 2026, 3, 28, 3);
      expect(local(first(now, 2 * 60 + 30)), (2026, 3, 30, 2, 30));
    });
  });

  group('the first firing on ordinary days', () {
    final now = tz.TZDateTime(cairo, 2026, 11, 30, 10); // A Monday.

    test('a daily time still to come is today', () {
      expect(local(first(now, 11 * 60)), (2026, 11, 30, 11, 0));
    });

    test('a daily time already gone is tomorrow', () {
      expect(local(first(now, 10 * 60)), (2026, 12, 1, 10, 0));
    });

    test('a weekly time on today\'s weekday, already gone, is in a week', () {
      expect(local(first(now, 9 * 60, weekday: DateTime.monday)), (
        2026,
        12,
        7,
        9,
        0,
      ));
    });

    test('a monthly day already gone this month is next month', () {
      expect(local(first(now, 9 * 60, dayOfMonth: 28)), (2026, 12, 28, 9, 0));
      expect(
        local(first(tz.TZDateTime(cairo, 2026, 12, 29), 60, dayOfMonth: 3)),
        (2027, 1, 3, 1, 0),
      );
    });
  });

  test('a one-time notice is handed the moment itself, whatever the zone', () {
    for (final at in [
      DateTime(2026, 4, 24, 12),
      DateTime.utc(2026, 11, 5, 3, 30),
      tz.TZDateTime(berlin, 2026, 3, 29, 9),
    ]) {
      final moment = LocalReminderScheduler.momentOf(at);
      expect(moment.location.name, tz.UTC.name);
      expect(moment.millisecondsSinceEpoch, at.millisecondsSinceEpoch);
    }
  });

  test('the zones the phones of the Gulf and Asia name are known', () {
    for (final name in [
      'Asia/Kuwait',
      'Asia/Bahrain',
      'Asia/Muscat',
      'Asia/Kuala_Lumpur',
      'Europe/Copenhagen',
    ]) {
      expect(tz.getLocation(name).name, name);
    }
  });

  group('when the device cannot say its time zone', () {
    Duration cairoOffset(DateTime moment) =>
        tz.TZDateTime.from(moment, cairo).timeZoneOffset;
    final now = DateTime.utc(2026, 11, 30, 10);

    test('the last zone read is kept while the offsets are the same', () {
      expect(
        LocalReminderScheduler.zoneLike(
          now,
          last: cairo,
          offsetAt: cairoOffset,
        ),
        same(cairo),
      );
    });

    test('a zone with the device\'s offsets all year stands in, never UTC', () {
      for (final last in [null, berlin]) {
        final zone = LocalReminderScheduler.zoneLike(
          now,
          last: last,
          offsetAt: cairoOffset,
        );
        expect(zone.name, isNot('UTC'));
        expect(zone, isNot(same(berlin)));
        for (var day = 0; day < 365; day += 5) {
          final moment = now.add(Duration(days: day));
          expect(
            zone.timeZone(moment.millisecondsSinceEpoch).offset,
            cairoOffset(moment),
            reason: '${zone.name} on day $day',
          );
        }
      }
    });
  });
}
