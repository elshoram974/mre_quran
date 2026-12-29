import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/hijri_date.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer/domain/prayer_tuning.dart';

final _cairo = PrayerPlace(30.0444, 31.2357);
final _day = DateTime(2026, 10, 8);

int _minutes(DateTime later, DateTime earlier) =>
    later.difference(earlier).inMinutes;

void main() {
  group('minutes added to a prayer', () {
    final plain = PrayerDay.compute(_cairo, PrayerMethod.egyptian, _day);

    test('move that prayer only, either way', () {
      final moved = PrayerDay.compute(
        _cairo,
        PrayerMethod.egyptian,
        _day,
        tuning: const PrayerTuning(
          offsets: {DailyPrayer.dhuhr: 5, DailyPrayer.isha: -3},
        ),
      );
      expect(_minutes(moved.dhuhr, plain.dhuhr), 5);
      expect(_minutes(moved.isha, plain.isha), -3);
      expect(moved.fajr, plain.fajr);
      expect(moved.asr, plain.asr);
      expect(moved.maghrib, plain.maghrib);
      expect(moved.sunrise, plain.sunrise);
    });

    test('no tuning is the calculation itself', () {
      final same = PrayerDay.compute(
        _cairo,
        PrayerMethod.egyptian,
        _day,
        tuning: const PrayerTuning(),
      );
      expect(same.fajr, plain.fajr);
      expect(same.isha, plain.isha);
      expect(PrayerTuning.none.isNone, isTrue);
    });
  });

  group('height above sea level', () {
    final plain = PrayerDay.compute(_cairo, PrayerMethod.egyptian, _day);
    PrayerDay at(int metres) => PrayerDay.compute(
      _cairo,
      PrayerMethod.egyptian,
      _day,
      tuning: PrayerTuning(elevation: metres),
    );

    test('brings sunrise forward and Maghrib back, and nothing else', () {
      final high = at(400);
      expect(high.sunrise.isBefore(plain.sunrise), isTrue);
      expect(high.maghrib.isAfter(plain.maghrib), isTrue);
      expect(high.fajr, plain.fajr);
      expect(high.dhuhr, plain.dhuhr);
      expect(high.asr, plain.asr);
      expect(high.isha, plain.isha);
    });

    test('moves them about the same, and more from higher up', () {
      final early = _minutes(plain.sunrise, at(400).sunrise);
      final late = _minutes(at(400).maghrib, plain.maghrib);
      // 400 m: the horizon dips about 0.7 degrees, some three minutes at
      // Cairo's latitude in October.
      expect(early, inInclusiveRange(2, 4));
      expect(late, inInclusiveRange(2, 4));
      expect(_minutes(at(2000).maghrib, plain.maghrib), greaterThan(late));
    });

    test('sea level, and a height below it, change nothing', () {
      expect(at(0).maghrib, plain.maghrib);
      expect(PrayerElevation.shift(_cairo, _day, -50), (sunrise: 0, sunset: 0));
    });

    test('where the sun does not set, nothing is moved', () {
      // Midsummer inside the Arctic Circle.
      final arctic = PrayerPlace(80, 15);
      expect(PrayerElevation.shift(arctic, DateTime(2026, 6, 21), 500), (
        sunrise: 0,
        sunset: 0,
      ));
    });

    test('a tenth of a kilometre is only a minute or two', () {
      final shift = PrayerElevation.shift(_cairo, _day, 100);
      expect(shift.sunset, inInclusiveRange(1, 2));
      expect(shift.sunrise, -shift.sunset);
    });

    test('a typed height is read as whole metres in range', () {
      expect(PrayerTuning.parseElevation('12'), 12);
      expect(PrayerTuning.parseElevation(' 12.0 '), 12);
      expect(PrayerTuning.parseElevation('0'), 0);
      expect(PrayerTuning.parseElevation('${PrayerTuning.maxElevation}'), 9000);
      expect(PrayerTuning.parseElevation(''), isNull);
      expect(PrayerTuning.parseElevation('12.5'), isNull);
      expect(PrayerTuning.parseElevation('-1'), isNull);
      expect(PrayerTuning.parseElevation('9001'), isNull);
      expect(PrayerTuning.parseElevation('abc'), isNull);
    });
  });

  group('summer time', () {
    test('automatic leaves the phone\'s clock alone', () {
      expect(DaylightSaving.automatic.shift(deviceOnSummer: true), 0);
      expect(DaylightSaving.automatic.shift(deviceOnSummer: false), 0);
    });

    test('summer adds an hour only where the phone is not on it already', () {
      expect(DaylightSaving.summer.shift(deviceOnSummer: false), 60);
      expect(DaylightSaving.summer.shift(deviceOnSummer: true), 0);
    });

    test('winter takes an hour off only where the phone is on summer time', () {
      expect(DaylightSaving.winter.shift(deviceOnSummer: true), -60);
      expect(DaylightSaving.winter.shift(deviceOnSummer: false), 0);
    });

    test('the times move by that hour, whatever the phone\'s zone', () {
      final plain = PrayerDay.compute(_cairo, PrayerMethod.egyptian, _day);
      final onSummer = DaylightSaving.deviceOnSummerTime(
        DateTime(_day.year, _day.month, _day.day, 12),
      );
      final forced = PrayerDay.compute(
        _cairo,
        PrayerMethod.egyptian,
        _day,
        tuning: PrayerTuning(
          daylight: onSummer ? DaylightSaving.winter : DaylightSaving.summer,
        ),
      );
      expect(_minutes(forced.fajr, plain.fajr), onSummer ? -60 : 60);
      expect(_minutes(forced.isha, plain.isha), onSummer ? -60 : 60);
      expect(_minutes(forced.sunrise, plain.sunrise), onSummer ? -60 : 60);
    });

    test('names that are not known mean automatic', () {
      expect(DaylightSaving.parse('summer'), DaylightSaving.summer);
      expect(DaylightSaving.parse('?'), DaylightSaving.automatic);
      expect(DaylightSaving.parse(null), DaylightSaving.automatic);
    });
  });

  group('the Hijri date', () {
    test('moves by the days the person says', () {
      final plain = HijriDate.of(DateTime(2026, 10, 8));
      final later = HijriDate.of(DateTime(2026, 10, 8), shift: 1);
      final earlier = HijriDate.of(DateTime(2026, 10, 8), shift: -2);
      expect(plain.day, 27);
      expect(later.day, 28);
      expect(earlier.day, 25);
    });

    test('carries over a month end', () {
      // 1 Ramadan 1447 fell on 18 February 2026: a day back is the end of
      // Sha'ban.
      final ramadan = HijriDate.of(DateTime(2026, 2, 18));
      final before = HijriDate.of(DateTime(2026, 2, 18), shift: -1);
      expect((ramadan.month, ramadan.day), (9, 1));
      expect(before.month, 8);
      expect(before.day, greaterThanOrEqualTo(29));
    });
  });

  group('the saved choices', () {
    test('survive being saved and read', () {
      const settings = PrayerSettings(
        offsets: {DailyPrayer.fajr: -2, DailyPrayer.maghrib: 4},
        daylight: DaylightSaving.summer,
        elevation: 120,
        hijriShift: -1,
      );
      final back = PrayerSettings.fromJson(settings.toJson());
      expect(back.offsets, {DailyPrayer.fajr: -2, DailyPrayer.maghrib: 4});
      expect(back.daylight, DaylightSaving.summer);
      expect(back.elevation, 120);
      expect(back.hijriShift, -1);
    });

    test('older settings, and nonsense, mean no change', () {
      final old = PrayerSettings.fromJson({'on': true});
      expect(old.offsets, isEmpty);
      expect(old.daylight, DaylightSaving.automatic);
      expect(old.elevation, isNull);
      expect(old.hijriShift, 0);
      final odd = PrayerSettings.fromJson({
        'offsets': {'fajr': 90, 'isha': 'x', 'asr': 0},
        'elevation': -5,
        'hijriShift': 9,
      });
      expect(odd.offsets, isEmpty);
      expect(odd.elevation, isNull);
      expect(odd.hijriShift, 0);
    });

    test('the height is the person\'s, else the GPS\'s when they chose it, '
        'else sea level', () {
      final gps = PrayerPlace(30.0444, 31.2357, altitude: 23.4);
      const device = PrayerSettings(deviceElevation: true);
      const typed = PrayerSettings(elevation: 80);
      expect(const PrayerSettings().elevationAt(gps), 0);
      expect(const PrayerSettings().elevationSource, ElevationSource.off);
      expect(device.elevationAt(gps), 23);
      expect(device.elevationAt(_cairo), 0);
      expect(device.elevationSource, ElevationSource.device);
      expect(typed.elevationAt(gps), 80);
      expect(typed.elevationSource, ElevationSource.manual);
      // A change of anything else keeps the choice; a new height replaces it.
      expect(typed.copyWith(hijriShift: 1).elevation, 80);
      expect(device.copyWith(hijriShift: 1).deviceElevation, isTrue);
      expect(
        typed.copyWith(height: (typed: null, device: true)).elevationSource,
        ElevationSource.device,
      );
      expect(
        device.copyWith(height: (typed: null, device: false)).elevationSource,
        ElevationSource.off,
      );
    });

    test('the choice of height survives being saved, and settings saved when '
        'the GPS was the default count none', () {
      for (final settings in const [
        PrayerSettings(),
        PrayerSettings(deviceElevation: true),
        PrayerSettings(elevation: 80),
      ]) {
        expect(
          PrayerSettings.fromJson(settings.toJson()).elevationSource,
          settings.elevationSource,
        );
      }
      final old = PrayerSettings.fromJson({'on': true, 'beforeOn': true});
      expect(old.elevationSource, ElevationSource.off);
      expect(old.iqamaCountdown, isFalse);
    });

    test('where Isha is counted from Maghrib, the height moves it too', () {
      final high = PrayerPlace(21.42, 39.83);
      final date = DateTime(2026, 12, 21);
      PrayerDay day(PrayerMethod method, int metres) => PrayerDay.compute(
        high,
        method,
        date,
        tuning: PrayerTuning(elevation: metres),
      );
      for (final method in [PrayerMethod.ummAlQura, PrayerMethod.qatar]) {
        final flat = day(method, 0);
        final raised = day(method, 600);
        expect(raised.maghrib.isAfter(flat.maghrib), isTrue);
        expect(
          raised.isha.difference(raised.maghrib),
          const Duration(minutes: 90),
          reason: method.name,
        );
      }
      // An Isha by the twilight's angle does not look at the horizon.
      expect(
        day(PrayerMethod.egyptian, 600).isha,
        day(PrayerMethod.egyptian, 0).isha,
      );
    });

    test('the count down to the iqama comes at the adhan, only where the '
        'phone keeps one and the person asked', () {
      const on = PrayerSettings(
        iqamaReminder: true,
        iqamaCountdown: true,
        iqamaOff: {DailyPrayer.asr},
      );
      // A Friday, so its Dhuhr has no iqama.
      final friday = DateTime(2026, 1, 2, 0, 30);
      List<PrayerAlert> plan(
        PrayerSettings settings, {
        bool countdown = true,
      }) => PrayerAlertPlan.compute(
        place: _cairo,
        settings: settings,
        now: friday,
        days: 1,
        countdown: countdown,
      );
      final countdowns = plan(on)
          .where((a) => a.kind == PrayerAlertKind.iqamaCountdown)
          .toList();
      expect(countdowns.map((a) => a.prayer), [
        DailyPrayer.fajr,
        DailyPrayer.maghrib,
        DailyPrayer.isha,
      ]);
      final times = PrayerDay.compute(_cairo, PrayerMethod.egyptian, friday);
      for (final alert in countdowns) {
        expect(alert.at, times.of(alert.prayer));
        expect(PrayerAlertPlan.owns(alert.id), isTrue);
      }
      for (final none in [
        plan(on, countdown: false),
        plan(on.copyWith(iqamaCountdown: false)),
        plan(on.copyWith(iqamaReminder: false)),
      ]) {
        expect(
          none.where((a) => a.kind == PrayerAlertKind.iqamaCountdown),
          isEmpty,
        );
      }
    });

    test('a place keeps its height through naming, storing and moving', () {
      final place = PrayerPlace(
        30.0444,
        31.2357,
        name: 'Cairo',
        altitude: 23.6,
      );
      expect(place.altitude, 24);
      expect(place.withName('Giza').altitude, 24);
      expect(PrayerPlace.tryFromJson(place.toJson())!.altitude, 24);
      expect(
        PrayerPlace.tryFromJson({'lat': 30.0, 'lng': 31.0})!.altitude,
        isNull,
      );
      // The height is not what makes a place the same one.
      expect(place, PrayerPlace(30.0444, 31.2357));
      expect(place.distanceKm(PrayerPlace(30.0444, 31.2357)), 0);
      expect(place.distanceKm(PrayerPlace(31.2001, 29.9187)), closeTo(179, 3));
    });
  });

  group('the iqama', () {
    final now = DateTime(2026, 10, 8, 3);
    List<PrayerAlert> plan(PrayerSettings settings) => PrayerAlertPlan.compute(
      place: _cairo,
      settings: settings,
      now: now,
      days: 1,
    ).where((alert) => alert.kind == PrayerAlertKind.iqama).toList();

    test('is off until the person turns it on', () {
      expect(plan(const PrayerSettings(alerts: {DailyPrayer.fajr})), isEmpty);
      expect(const PrayerSettings().needsSchedule, isFalse);
      expect(const PrayerSettings(iqamaReminder: true).needsSchedule, isTrue);
    });

    test('comes for the five prayers, the usual gap after each adhan', () {
      final iqamas = plan(const PrayerSettings(iqamaReminder: true));
      final day = PrayerDay.compute(_cairo, PrayerMethod.egyptian, now);
      expect(iqamas.map((alert) => alert.prayer), DailyPrayer.values);
      for (final alert in iqamas) {
        expect(
          _minutes(alert.at, day.of(alert.prayer)),
          PrayerSettings.defaultIqamaMinutes[alert.prayer],
        );
      }
      expect(iqamas.map((alert) => alert.id), [
        for (var i = 0; i < 5; i++) PrayerAlertPlan.firstIqamaId + i,
      ]);
      expect(iqamas.every((alert) => PrayerAlertPlan.owns(alert.id)), isTrue);
    });

    test('follows the gap the person chose, and the minutes they moved '
        'the prayer by', () {
      const settings = PrayerSettings(
        iqamaReminder: true,
        iqamaMinutes: {DailyPrayer.dhuhr: 25},
        offsets: {DailyPrayer.dhuhr: 3},
      );
      final day = PrayerDay.compute(
        _cairo,
        PrayerMethod.egyptian,
        now,
        tuning: settings.tuningAt(_cairo),
      );
      final dhuhr = plan(settings)
          .firstWhere((alert) => alert.prayer == DailyPrayer.dhuhr);
      expect(_minutes(dhuhr.at, day.dhuhr), 25);
      expect(settings.iqamaAfter(DailyPrayer.asr), 15);
    });

    test('the usual gaps are per prayer, counted from the adhan', () {
      expect(PrayerSettings.defaultIqamaMinutes, {
        DailyPrayer.fajr: 20,
        DailyPrayer.dhuhr: 15,
        DailyPrayer.asr: 15,
        DailyPrayer.maghrib: 10,
        DailyPrayer.isha: 15,
      });
    });

    test('Friday has no Dhuhr iqama, the other prayers keep theirs', () {
      final friday = DateTime(2026, 10, 9, 3);
      final iqamas = PrayerAlertPlan.compute(
        place: _cairo,
        settings: const PrayerSettings(iqamaReminder: true),
        now: friday,
        days: 1,
      ).where((alert) => alert.kind == PrayerAlertKind.iqama);
      expect(iqamas.map((alert) => alert.prayer), [
        DailyPrayer.fajr,
        DailyPrayer.asr,
        DailyPrayer.maghrib,
        DailyPrayer.isha,
      ]);
    });

    test('the wait runs from the adhan to the iqama, and ends there', () {
      const settings = PrayerSettings(iqamaReminder: true);
      final day = PrayerDay.compute(_cairo, PrayerMethod.egyptian, _day);
      IqamaWait? at(DateTime now) => IqamaClock.waiting(
        place: _cairo,
        method: PrayerMethod.egyptian,
        settings: settings,
        now: now,
      );
      expect(at(day.fajr.subtract(const Duration(seconds: 1))), isNull);
      final wait = at(day.fajr)!;
      expect(wait.adhan, day.fajr);
      expect(wait.at, day.fajr.add(const Duration(minutes: 20)));
      expect(at(wait.at.subtract(const Duration(seconds: 1))), isNotNull);
      expect(at(wait.at), isNull);
    });

    test('an iqama after midnight still belongs to the evening before', () {
      // In Moscow in June Isha is called after midnight.
      final moscow = PrayerPlace(55.75, 37.6);
      const settings = PrayerSettings(iqamaReminder: true);
      final eve = DateTime(2026, 6, 21);
      final isha = PrayerDay.compute(
        moscow,
        PrayerMethod.forPlace(moscow),
        eve,
      ).isha;
      expect(isha.day, 22);
      final wait = IqamaClock.waiting(
        place: moscow,
        method: PrayerMethod.forPlace(moscow),
        settings: settings,
        now: isha.add(const Duration(minutes: 1)),
      );
      expect(wait?.prayer, DailyPrayer.isha);
      expect(wait?.at, isha.add(const Duration(minutes: 15)));
    });

    test('a gap already past is not planned', () {
      final late = PrayerAlertPlan.compute(
        place: _cairo,
        settings: const PrayerSettings(iqamaReminder: true),
        now: DateTime(2026, 10, 8, 23, 59),
        days: 1,
      );
      expect(late.where((a) => a.kind == PrayerAlertKind.iqama), isEmpty);
    });

    test('is saved with the sounds, and nonsense means the usual', () {
      const settings = PrayerSettings(
        iqamaReminder: true,
        iqamaSound: false,
        beforeSound: false,
        iqamaMinutes: {DailyPrayer.fajr: 30, DailyPrayer.isha: 15},
      );
      final back = PrayerSettings.fromJson(settings.toJson());
      expect(back.iqamaReminder, isTrue);
      expect(back.iqamaSound, isFalse);
      expect(back.beforeSound, isFalse);
      // Isha's 15 is the usual, so it is not kept.
      expect(back.iqamaMinutes, {DailyPrayer.fajr: 30});
      final odd = PrayerSettings.fromJson({
        'iqamaMinutes': {'fajr': 2, 'dhuhr': 600, 'asr': 'x'},
      });
      expect(odd.iqamaMinutes, isEmpty);
      expect(odd.iqamaReminder, isFalse);
      expect(odd.iqamaSound, isTrue);
      expect(odd.beforeSound, isTrue);
    });
  });

  group('waiting for the iqama', () {
    final day = PrayerDay.compute(_cairo, PrayerMethod.egyptian, _day);
    IqamaWait? at(DateTime now, {PrayerSettings? settings}) =>
        IqamaClock.waiting(
          place: _cairo,
          method: PrayerMethod.egyptian,
          settings: settings ?? const PrayerSettings(iqamaReminder: true),
          now: now,
        );

    test('from the adhan until the iqama, for that prayer', () {
      final wait = at(day.dhuhr.add(const Duration(minutes: 3)))!;
      expect(wait.prayer, DailyPrayer.dhuhr);
      expect(wait.adhan, day.dhuhr);
      expect(wait.at, day.dhuhr.add(const Duration(minutes: 15)));
      // The first instant of the adhan counts; the instant of the iqama does not.
      expect(at(day.dhuhr)?.prayer, DailyPrayer.dhuhr);
      expect(at(wait.at), isNull);
      expect(at(wait.at.subtract(const Duration(seconds: 1))), isNotNull);
    });

    test('at no other time, and never with the notice off', () {
      expect(at(day.dhuhr.subtract(const Duration(minutes: 1))), isNull);
      expect(at(day.dhuhr.add(const Duration(minutes: 40))), isNull);
      expect(
        at(
          day.dhuhr.add(const Duration(minutes: 3)),
          settings: const PrayerSettings(),
        ),
        isNull,
      );
    });

    test('follows the gap the person chose and the minutes they moved', () {
      const settings = PrayerSettings(
        iqamaReminder: true,
        iqamaMinutes: {DailyPrayer.asr: 40},
        offsets: {DailyPrayer.asr: 5},
      );
      final moved = PrayerDay.compute(
        _cairo,
        PrayerMethod.egyptian,
        _day,
        tuning: settings.tuningAt(_cairo),
      );
      final wait = at(
        moved.asr.add(const Duration(minutes: 30)),
        settings: settings,
      )!;
      expect(wait.prayer, DailyPrayer.asr);
      expect(wait.at, moved.asr.add(const Duration(minutes: 40)));
    });

    test('an Isha whose iqama is after midnight is still waited for', () {
      // 15 minutes after an Isha that is called at 23:50.
      final late = PrayerSettings(
        iqamaReminder: true,
        offsets: {
          DailyPrayer.isha: DateTime(2026, 10, 8, 23, 50)
              .difference(day.isha)
              .inMinutes
              .clamp(-PrayerTuning.maxOffset, PrayerTuning.maxOffset),
        },
      );
      final isha = PrayerDay.compute(
        _cairo,
        PrayerMethod.egyptian,
        _day,
        tuning: late.tuningAt(_cairo),
      ).isha;
      final wait = at(isha.add(const Duration(minutes: 10)), settings: late);
      expect(wait?.prayer, DailyPrayer.isha);
    });
  });

  test('the alerts follow the minutes the person added', () {
    final now = DateTime(2026, 10, 8, 3);
    List<PrayerAlert> plan(PrayerSettings settings) => PrayerAlertPlan.compute(
      place: _cairo,
      settings: settings,
      now: now,
      days: 1,
    ).where((alert) => alert.kind == PrayerAlertKind.atTime).toList();
    const base = PrayerSettings(alerts: {DailyPrayer.dhuhr});
    final plain = plan(base);
    final moved = plan(base.copyWith(offsets: {DailyPrayer.dhuhr: 7}));
    expect(plain, hasLength(1));
    expect(_minutes(moved.single.at, plain.single.at), 7);
  });

  test('an iqama turned off for one prayer is neither noticed nor counted', () {
    const settings = PrayerSettings(
      iqamaReminder: true,
      iqamaOff: {DailyPrayer.dhuhr},
    );
    expect(settings.iqamaFor(DailyPrayer.dhuhr), isFalse);
    expect(settings.iqamaFor(DailyPrayer.asr), isTrue);
    final back = PrayerSettings.fromJson(settings.toJson());
    expect(back.iqamaOff, {DailyPrayer.dhuhr});
    expect(const PrayerSettings().iqamaOff, isEmpty);
  });
}
