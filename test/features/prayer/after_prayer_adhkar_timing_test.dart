import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/after_prayer_adhkar_timing.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';

final _cairo = PrayerPlace(30.0444, 31.2357);
// A Thursday, so the next day is a Friday.
final _thursday = DateTime(2026, 10, 8, 3);
final _wednesday = DateTime(2026, 10, 7, 3);

int _minutes(DailyPrayer prayer, {int? iqama, bool friday = false}) =>
    AfterPrayerAdhkarTiming.estimate(
      prayer,
      iqamaDelay: iqama,
      isFriday: friday,
    ).inMinutes;

void main() {
  group('estimate', () {
    test('without an iqama set it is the usual gap plus the prayer', () {
      expect(_minutes(DailyPrayer.fajr), 26);
      expect(_minutes(DailyPrayer.dhuhr), 27);
      expect(_minutes(DailyPrayer.asr), 25);
      expect(_minutes(DailyPrayer.maghrib), 17);
      expect(_minutes(DailyPrayer.isha), 27);
    });

    test('the usual gap is the one the iqama page starts from', () {
      for (final prayer in DailyPrayer.values) {
        expect(
          _minutes(prayer),
          PrayerSettings.defaultIqamaMinutes[prayer]! +
              AfterPrayerAdhkarTiming.prayerMinutes[prayer]!,
        );
      }
    });

    test('with the iqama set it is the person\'s gap plus the prayer', () {
      expect(_minutes(DailyPrayer.fajr, iqama: 30), 36);
      expect(_minutes(DailyPrayer.maghrib, iqama: 5), 12);
      expect(_minutes(DailyPrayer.isha, iqama: 40), 52);
    });

    test('the Friday prayer replaces Dhuhr whatever the iqama says', () {
      expect(_minutes(DailyPrayer.dhuhr, friday: true), 35);
      expect(_minutes(DailyPrayer.dhuhr, iqama: 50, friday: true), 35);
      // Other prayers on a Friday are as usual.
      expect(_minutes(DailyPrayer.asr, friday: true), 25);
    });
  });

  group('at', () {
    final adhan = DateTime(2026, 10, 8, 12);

    test('is the estimate after the adhan when the next prayer is far', () {
      expect(
        AfterPrayerAdhkarTiming.at(
          DailyPrayer.dhuhr,
          adhan: adhan,
          nextAdhan: DateTime(2026, 10, 8, 15),
        ),
        DateTime(2026, 10, 8, 12, 27),
      );
    });

    test('is held ten minutes before the next adhan', () {
      expect(
        AfterPrayerAdhkarTiming.at(
          DailyPrayer.dhuhr,
          adhan: adhan,
          nextAdhan: DateTime(2026, 10, 8, 12, 30),
        ),
        DateTime(2026, 10, 8, 12, 20),
      );
    });

    test('never comes before the adhan, however close the next one', () {
      expect(
        AfterPrayerAdhkarTiming.at(
          DailyPrayer.dhuhr,
          adhan: adhan,
          nextAdhan: DateTime(2026, 10, 8, 12, 5),
        ),
        adhan,
      );
    });

    test('has no limit without a next prayer', () {
      expect(
        AfterPrayerAdhkarTiming.at(
          DailyPrayer.fajr,
          adhan: adhan,
          nextAdhan: null,
          iqamaDelay: 20,
        ),
        DateTime(2026, 10, 8, 12, 26),
      );
    });
  });

  group('PrayerSettings and the plan', () {
    List<PrayerAlert> plan(PrayerSettings settings, DateTime now) =>
        PrayerAlertPlan.compute(
          place: _cairo,
          settings: settings,
          now: now,
        ).where((a) => a.kind == PrayerAlertKind.afterPrayer).toList();

    PrayerDay day(DateTime date) =>
        PrayerDay.compute(_cairo, PrayerMethod.egyptian, date);

    test('without a chosen delay the reminder follows the estimate', () {
      const settings = PrayerSettings(adhkarReminder: true);
      expect(settings.afterMinutes, isNull);
      final alerts = plan(settings, _wednesday);
      final today = day(DateTime(2026, 10, 7));
      DateTime at(DailyPrayer p) =>
          alerts.firstWhere((a) => a.prayer == p && a.day.day == 7).at;
      expect(at(DailyPrayer.fajr), today.fajr.add(const Duration(minutes: 26)));
      expect(
        at(DailyPrayer.maghrib),
        today.maghrib.add(const Duration(minutes: 17)),
      );
      expect(at(DailyPrayer.isha), today.isha.add(const Duration(minutes: 27)));
    });

    test('the iqama the person set is the gap counted', () {
      final settings = PrayerSettings(
        adhkarReminder: true,
        iqamaReminder: true,
        iqamaMinutes: const {DailyPrayer.asr: 25},
        iqamaOff: const {DailyPrayer.maghrib},
      );
      final alerts = plan(settings, _wednesday);
      final today = day(DateTime(2026, 10, 7));
      DateTime at(DailyPrayer p) =>
          alerts.firstWhere((a) => a.prayer == p && a.day.day == 7).at;
      expect(at(DailyPrayer.asr), today.asr.add(const Duration(minutes: 35)));
      // An iqama turned off for a prayer falls back to the usual gap.
      expect(
        at(DailyPrayer.maghrib),
        today.maghrib.add(const Duration(minutes: 17)),
      );
      // An iqama left at its default counts that default.
      expect(at(DailyPrayer.fajr), today.fajr.add(const Duration(minutes: 26)));
    });

    test('on a Friday the Friday prayer sets the time of Dhuhr', () {
      final alerts = plan(
        const PrayerSettings(adhkarReminder: true),
        _thursday,
      );
      final friday = day(DateTime(2026, 10, 9));
      final dhuhr = alerts.firstWhere(
        (a) => a.prayer == DailyPrayer.dhuhr && a.day.day == 9,
      );
      expect(dhuhr.at, friday.dhuhr.add(const Duration(minutes: 35)));
      final thursday = alerts.firstWhere(
        (a) => a.prayer == DailyPrayer.dhuhr && a.day.day == 8,
      );
      expect(
        thursday.at,
        day(DateTime(2026, 10, 8)).dhuhr.add(const Duration(minutes: 27)),
      );
    });

    test('a chosen delay always wins, from the adhan', () {
      final alerts = plan(
        const PrayerSettings(
          adhkarReminder: true,
          afterMinutes: 10,
          iqamaReminder: true,
        ),
        _thursday,
      );
      final friday = day(DateTime(2026, 10, 9));
      final dhuhr = alerts.firstWhere(
        (a) => a.prayer == DailyPrayer.dhuhr && a.day.day == 9,
      );
      expect(dhuhr.at, friday.dhuhr.add(const Duration(minutes: 10)));
    });

    test('with the longest iqama it still comes ten minutes before the next '
        'adhan at the latest, Isha counting tomorrow\'s Fajr', () {
      final alerts = PrayerAlertPlan.compute(
        place: _cairo,
        settings: PrayerSettings(
          adhkarReminder: true,
          iqamaReminder: true,
          iqamaMinutes: {
            for (final prayer in DailyPrayer.values)
              prayer: PrayerSettings.maxIqama,
          },
        ),
        now: _wednesday,
      ).where((a) => a.kind == PrayerAlertKind.afterPrayer);
      for (final alert in alerts) {
        final times = day(alert.day);
        final index = alert.prayer.index + 1;
        final next = index < DailyPrayer.values.length
            ? times.of(DailyPrayer.values[index])
            : day(alert.day.add(const Duration(days: 1, hours: 1))).fajr;
        expect(
          alert.at.isAfter(next.subtract(const Duration(minutes: 10))),
          isFalse,
          reason: '${alert.prayer} on ${alert.day}',
        );
        expect(alert.at.isBefore(times.of(alert.prayer)), isFalse);
      }
    });

    test('the plan keeps its ids and count', () {
      final alerts = plan(
        const PrayerSettings(adhkarReminder: true),
        _wednesday,
      );
      expect(alerts, hasLength(35));
      expect(alerts.map((a) => a.id).toSet(), hasLength(35));
      expect(alerts.every((a) => PrayerAlertPlan.owns(a.id)), isTrue);
    });
  });

  group('storage', () {
    test('a smart setting is saved without a delay and loads as smart', () {
      const settings = PrayerSettings(adhkarReminder: true);
      final json = settings.toJson();
      expect(json.containsKey('after'), isFalse);
      expect(json['afterManual'], isFalse);
      expect(PrayerSettings.fromJson(json).afterMinutes, isNull);
    });

    test('a chosen delay, even 30, stays chosen', () {
      for (final minutes in PrayerSettings.choices) {
        final back = PrayerSettings.fromJson(
          PrayerSettings(afterMinutes: minutes).toJson(),
        );
        expect(back.afterMinutes, minutes);
      }
    });

    test('settings saved before: 30 was the default, so it follows the '
        'estimate; another delay is the person\'s', () {
      expect(
        PrayerSettings.fromJson(const {'on': true, 'after': 30}).afterMinutes,
        isNull,
      );
      expect(
        PrayerSettings.fromJson(const {'on': true, 'after': 15}).afterMinutes,
        15,
      );
      expect(PrayerSettings.fromJson(const {'on': true}).afterMinutes, isNull);
      expect(
        PrayerSettings.fromJson(const {'on': true, 'after': 7}).afterMinutes,
        isNull,
      );
    });

    test('copyWith can go back to the estimate', () {
      const chosen = PrayerSettings(afterMinutes: 20);
      expect(chosen.copyWith(automaticAfter: true).afterMinutes, isNull);
      expect(chosen.copyWith(beforeMinutes: 5).afterMinutes, 20);
    });
  });
}
