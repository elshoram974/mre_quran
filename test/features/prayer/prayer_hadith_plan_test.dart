import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer_hadith/domain/prayer_hadith.dart';

import '../../helpers/prayer_hadith_fixtures.dart';

/// The hadith notices among the prayer alerts: where they come, that they
/// never crowd another notice, and that a plan made again puts them back
/// where they were.
void main() {
  final cairo = PrayerPlace(30.0444, 31.2357);
  final now = DateTime(2026, 12, 21, 3);
  late PrayerHadithBook book;

  setUpAll(() => book = DiskPrayerHadithSource.book());

  PrayerAlertKind? momentOf(DailyPrayer prayer, DateTime day) =>
      switch (book.forPrayer(prayer, day)?.moment) {
        HadithMoment.before => PrayerAlertKind.hadithBefore,
        HadithMoment.after => PrayerAlertKind.hadithAfter,
        null => null,
      };

  List<PrayerAlert> plan({
    PrayerSettings? settings,
    DateTime? at,
    int days = PrayerAlertPlan.maxDays,
    bool withHadith = true,
  }) => PrayerAlertPlan.compute(
    place: cairo,
    settings:
        settings ??
        PrayerSettings(
          alerts: DailyPrayer.values.toSet(),
          iqamaReminder: true,
          adhkarReminder: true,
        ),
    now: at ?? now,
    days: days,
    sunrise: true,
    hadith: withHadith ? momentOf : null,
  );

  Iterable<PrayerAlert> hadithOf(List<PrayerAlert> alerts) =>
      alerts.where((alert) => alert.kind.isHadith);

  Iterable<PrayerAlert> othersOf(List<PrayerAlert> alerts) =>
      alerts.where((alert) => !alert.kind.isHadith);

  group('the hadith notices', () {
    test('are one for each prayer that alerts each day, with ids and keys '
        'of their own', () {
      final alerts = plan();
      final hadith = hadithOf(alerts).toList();
      // Today's prayers that are over by 03:00 are none, but yesterday's
      // Isha, which is not over, is looked at too.
      expect(hadith.length, greaterThanOrEqualTo(5 * 30));
      expect(hadith.map((a) => a.id).toSet(), hasLength(hadith.length));
      expect(hadith.map((a) => a.key).toSet(), hasLength(hadith.length));
      for (final alert in hadith) {
        expect(alert.id, greaterThanOrEqualTo(PrayerAlertPlan.firstHadithId));
        expect(alert.id, lessThan(PrayerAlertPlan.firstHadithId + 160));
        expect(PrayerAlertPlan.owns(alert.id), isTrue);
        expect(
          alert.key,
          startsWith('${alert.kind.name}:${alert.prayer.name}:'),
        );
      }
      // No id of any kind comes twice.
      expect(alerts.map((a) => a.id).toSet(), hasLength(alerts.length));
      expect(
        PrayerAlertPlan.firstHadithId,
        greaterThan(PrayerAlertPlan.firstSunriseId + PrayerAlertPlan.maxDays),
      );
      expect(PrayerAlertPlan.firstHadithId + 160, lessThan(7009998));
    });

    test('change none of the other notices', () {
      final without = plan(withHadith: false);
      final with_ = plan();
      expect(hadithOf(without), isEmpty);
      expect(
        othersOf(with_).map((a) => '${a.key}@${a.at}#${a.id}').toList(),
        without.map((a) => '${a.key}@${a.at}#${a.id}').toList(),
      );
    });

    test('are before the prayer when the hadith suits being read before it '
        'and after it when it suits after', () {
      final alerts = plan();
      DateTime adhan(PrayerAlert alert) => alerts
          .firstWhere(
            (a) =>
                a.kind == PrayerAlertKind.atTime &&
                a.prayer == alert.prayer &&
                a.day == alert.day,
          )
          .at;
      var checked = 0;
      for (final alert in hadithOf(alerts)) {
        final start = adhan(alert);
        if (alert.kind == PrayerAlertKind.hadithBefore) {
          expect(
            start.difference(alert.at).inMinutes,
            inInclusiveRange(20, 45),
            reason: alert.key,
          );
        } else {
          expect(alert.at.isAfter(start), isTrue, reason: alert.key);
        }
        checked++;
      }
      expect(checked, greaterThan(100));
    });

    test('never land within eight minutes of another notice, whatever the '
        'reminder before, the iqama and the adhkar are set to', () {
      // What there is room for when nothing else is near.
      final wished = hadithOf(
        plan(
          settings: PrayerSettings(
            alerts: DailyPrayer.values.toSet(),
            beforeReminder: false,
          ),
        ),
      ).length;
      expect(wished, greaterThanOrEqualTo(5 * 30));
      for (final before in PrayerSettings.beforeChoices) {
        for (final after in [null, ...PrayerSettings.choices]) {
          final settings = PrayerSettings(
            alerts: DailyPrayer.values.toSet(),
            beforeMinutes: before,
            iqamaReminder: true,
            iqamaMinutes: {DailyPrayer.fajr: 25, DailyPrayer.isha: 12},
            adhkarReminder: true,
            afterMinutes: after,
          );
          final alerts = plan(settings: settings);
          final hadith = hadithOf(alerts).toList();
          // None is left out for want of room unless the adhkar reminder is
          // put late (45 or 60 minutes after the adhan, so Maghrib's after
          // notice has no moment left before Isha), and then a day or two in
          // ten at the most.
          expect(
            hadith.length,
            after == null || after <= 30
                ? wished
                : greaterThanOrEqualTo(wished * 9 ~/ 10),
            reason: 'before $before, after $after',
          );
          final times = [for (final a in alerts) (a.at, a)];
          for (final alert in hadith) {
            for (final (at, other) in times) {
              if (identical(other, alert)) continue;
              expect(
                at.difference(alert.at).inMinutes.abs(),
                greaterThanOrEqualTo(PrayerAlertPlan.hadithGap),
                reason: '${alert.key} ${alert.at} and ${other.key} $at',
              );
            }
          }
        }
      }
    });

    test('keep clear of the reminder that comes the minutes before the prayer '
        'that the person chose', () {
      for (final minutes in PrayerSettings.beforeChoices) {
        final alerts = plan(
          settings: PrayerSettings(
            alerts: DailyPrayer.values.toSet(),
            beforeMinutes: minutes,
          ),
        );
        for (final alert in hadithOf(
          alerts,
        ).where((a) => a.kind == PrayerAlertKind.hadithBefore)) {
          final reminder = alerts.firstWhere(
            (a) =>
                a.kind == PrayerAlertKind.beforePrayer &&
                a.prayer == alert.prayer &&
                a.day == alert.day,
            orElse: () => alert,
          );
          if (identical(reminder, alert)) continue;
          expect(
            reminder.at.difference(alert.at).inMinutes.abs(),
            greaterThanOrEqualTo(8),
            reason: '${alert.key} with $minutes',
          );
        }
      }
    });

    test('after a prayer come after the adhkar reminder, and before the '
        'next prayer\'s notices', () {
      final alerts = plan();
      var checked = 0;
      for (final alert in hadithOf(
        alerts,
      ).where((a) => a.kind == PrayerAlertKind.hadithAfter)) {
        final adhkar = alerts.firstWhere(
          (a) =>
              a.kind == PrayerAlertKind.afterPrayer &&
              a.prayer == alert.prayer &&
              a.day == alert.day,
          orElse: () => alert,
        );
        if (!identical(adhkar, alert)) {
          expect(alert.at.isAfter(adhkar.at), isTrue, reason: alert.key);
        }
        final nextIndex = (alert.prayer.index + 1) % 5;
        final nextDay = nextIndex == 0
            ? DateTime(alert.day.year, alert.day.month, alert.day.day + 1)
            : alert.day;
        final next = alerts.where(
          (a) =>
              a.kind == PrayerAlertKind.atTime &&
              a.prayer == DailyPrayer.values[nextIndex] &&
              a.day == nextDay,
        );
        if (next.isNotEmpty) {
          expect(
            next.first.at.difference(alert.at).inMinutes,
            greaterThanOrEqualTo(25),
            reason: alert.key,
          );
        }
        checked++;
      }
      expect(checked, greaterThan(20));
    });

    test('are where an earlier plan put them when the plan is made again '
        'later in the day, or on another day', () {
      final morning = {for (final a in hadithOf(plan())) a.key: a.at};
      final evening = {
        for (final a in hadithOf(plan(at: DateTime(2026, 12, 21, 18))))
          a.key: a.at,
      };
      final nextDay = {
        for (final a in hadithOf(plan(at: DateTime(2026, 12, 22, 3))))
          a.key: a.at,
      };
      for (final other in [evening, nextDay]) {
        for (final MapEntry(:key, :value) in other.entries) {
          if (morning.containsKey(key)) {
            expect(value, morning[key], reason: key);
          }
        }
      }
      expect(evening.keys.where(morning.containsKey), isNotEmpty);
      // A plan made in the middle of a prayer's before-hours does not move
      // its notice to the next try: it keeps its time, or is past.
      final adhanToday = plan()
          .firstWhere(
            (a) =>
                a.kind == PrayerAlertKind.atTime &&
                a.prayer == DailyPrayer.dhuhr &&
                a.day == DateTime(2026, 12, 21),
          )
          .at;
      for (var minutes = 50; minutes >= 0; minutes -= 5) {
        final later = {
          for (final a in hadithOf(
            plan(at: adhanToday.subtract(Duration(minutes: minutes))),
          ))
            a.key: a.at,
        };
        for (final MapEntry(:key, :value) in later.entries) {
          if (morning.containsKey(key)) {
            expect(value, morning[key], reason: key);
          }
        }
      }
    });

    test('follow the switch and the prayers that alert', () {
      expect(
        hadithOf(
          plan(
            settings: PrayerSettings(
              alerts: DailyPrayer.values.toSet(),
              hadithReminder: false,
            ),
          ),
        ),
        isEmpty,
      );
      expect(hadithOf(plan(withHadith: false)), isEmpty);
      final some = hadithOf(
        plan(
          settings: const PrayerSettings(
            alerts: {DailyPrayer.fajr, DailyPrayer.isha},
            hadithReminder: true,
          ),
        ),
      );
      expect(some, isNotEmpty);
      expect(some.map((a) => a.prayer).toSet(), {
        DailyPrayer.fajr,
        DailyPrayer.isha,
      });
      // With no prayer alerting, the adhkar reminder alone brings no hadith.
      expect(
        hadithOf(plan(settings: const PrayerSettings(adhkarReminder: true))),
        isEmpty,
      );
    });

    test('take the Friday prayer\'s hadith on Fridays and none of the daily '
        'ones', () {
      final alerts = plan();
      final fridays = hadithOf(alerts).where(
        (a) =>
            a.prayer == DailyPrayer.dhuhr && a.day.weekday == DateTime.friday,
      );
      expect(fridays, isNotEmpty);
      for (final alert in fridays) {
        expect(
          book.forPrayer(alert.prayer, alert.day)!.slot,
          HadithSlot.jumuah,
        );
      }
    });
  });

  group('the room an iPhone has', () {
    test('keeps every adhan alert and at most an eighth of the rest for '
        'hadith', () {
      final alerts = plan(days: 7);
      expect(
        hadithOf(alerts).length,
        greaterThan(PrayerAlertPlan.hadithShare(47)),
      );
      final kept = PrayerAlertPlan.within(alerts, 47);
      expect(kept, hasLength(47));
      expect(
        kept.where((a) => a.kind == PrayerAlertKind.atTime),
        hasLength(alerts.where((a) => a.kind == PrayerAlertKind.atTime).length),
      );
      expect(hadithOf(kept).length, PrayerAlertPlan.hadithShare(47));
      expect(PrayerAlertPlan.hadithShare(47), 5);
      // They are the nearest, sorted by time like the rest.
      expect(
        kept.map((a) => a.at).toList(),
        [...kept.map((a) => a.at)]..sort(),
      );
    });

    test('are all kept when everything fits', () {
      final alerts = plan(days: 1);
      expect(PrayerAlertPlan.within(alerts, 300), alerts);
    });

    test('give way to the reminders before a prayer when there is no room, '
        'and take what the others leave', () {
      final alerts = plan(
        days: 7,
        settings: const PrayerSettings(alerts: {DailyPrayer.fajr}),
      );
      // One prayer alerts: seven alerts at the time, seven before, up to
      // seven hadith: 21 or so, and room for 20 of them.
      final kept = PrayerAlertPlan.within(alerts, 20);
      expect(kept, hasLength(20));
      expect(kept.where((a) => a.kind == PrayerAlertKind.atTime), hasLength(7));
      expect(hadithOf(kept).length, PrayerAlertPlan.hadithShare(20));
    });
  });
}
