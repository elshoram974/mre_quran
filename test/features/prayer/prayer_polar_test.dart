import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer/domain/prayer_tuning.dart';

/// Tromso, Norway: the sun does not set in midsummer or rise in midwinter.
final _tromso = PrayerPlace(69.6492, 18.9553);
final _midsummer = DateTime(2026, 6, 21, 12);
final _midwinter = DateTime(2026, 12, 21, 12);
const _method = PrayerMethod.muslimWorldLeague;

void main() {
  group('the day and the order of the times, all year', () {
    void eachDay(
      PrayerPlace place,
      void Function(DateTime date, PrayerDay day) check, {
      PrayerTuning tuning = PrayerTuning.none,
    }) {
      for (var i = 1; i <= 365; i++) {
        final date = DateTime(2026, 1, i, 12);
        check(
          date,
          PrayerDay.compute(
            place,
            PrayerMethod.forPlace(place),
            date,
            tuning: tuning,
          ),
        );
      }
    }

    List<DateTime> order(PrayerDay day) => [
      day.fajr,
      day.sunrise,
      day.dhuhr,
      day.asr,
      day.maghrib,
      day.isha,
    ];

    for (final (name, place) in [
      // Beside the date line, where the library's noon wraps to the next day.
      ('Fiji', PrayerPlace(-18.1333, 178.4167)),
      ('Midway', PrayerPlace(28.2167, -177.3667)),
      // Far from the phone's zone, noon falls after midnight there.
      ('Apia', PrayerPlace(-13.8333, -171.7333)),
      // Near the pole, the afternoon can fall after sunset.
      ('Resolute', PrayerPlace(74.6956, -94.8292)),
      ('Inuvik', PrayerPlace(68.3497, -133.7167)),
    ]) {
      test('$name: Dhuhr on the day asked and the times in order', () {
        eachDay(place, (date, day) {
          expect(
            (day.dhuhr.month, day.dhuhr.day),
            (date.month, date.day),
            reason: '$date',
          );
          final times = order(day);
          for (var i = 1; i < times.length; i++) {
            expect(
              times[i].isAfter(times[i - 1]),
              isTrue,
              reason: '$date $times',
            );
          }
        });
      });
    }

    test('beside the date line the times are the place’s own', () {
      eachDay(PrayerPlace(-18.1333, 178.4167), (date, day) {
        expect(day.estimated, isFalse, reason: '$date');
      });
    });

    test('the person’s own minutes never make a day estimated', () {
      eachDay(
        PrayerPlace(30.0444, 31.2357),
        (date, day) => expect(day.estimated, isFalse, reason: '$date'),
        tuning: const PrayerTuning(
          offsets: {
            DailyPrayer.fajr: PrayerTuning.maxOffset,
            DailyPrayer.maghrib: -PrayerTuning.maxOffset,
            DailyPrayer.isha: -PrayerTuning.maxOffset,
          },
        ),
      );
    });
  });

  group('where the sun neither rises nor sets', () {
    for (final (name, day) in [
      ('midnight sun', _midsummer),
      ('polar night', _midwinter),
    ]) {
      test('$name still gives a day of times, said to be estimated', () {
        final times = PrayerDay.compute(_tromso, _method, day);
        expect(times.estimated, isTrue);
        final ordered = [
          times.fajr,
          times.sunrise,
          times.dhuhr,
          times.asr,
          times.maghrib,
          times.isha,
        ];
        for (var i = 1; i < ordered.length; i++) {
          expect(ordered[i].isAfter(ordered[i - 1]), isTrue, reason: '$i');
        }
      });

      test('$name uses the times of the fallback latitude, same longitude', () {
        final times = PrayerDay.compute(_tromso, _method, day);
        final fallback = PrayerDay.compute(
          PrayerPlace(PrayerDay.polarFallbackLatitude, _tromso.longitude),
          _method,
          day,
        );
        expect(fallback.estimated, isFalse);
        expect(times.fajr, fallback.fajr);
        expect(times.dhuhr, fallback.dhuhr);
        expect(times.isha, fallback.isha);
      });
    }

    test('the southern polar regions fall back to the south', () {
      final base = PrayerPlace(-77.85, 166.67);
      final times = PrayerDay.compute(base, _method, _midwinter);
      final fallback = PrayerDay.compute(
        PrayerPlace(-PrayerDay.polarFallbackLatitude, base.longitude),
        _method,
        _midwinter,
      );
      expect(times.estimated, isTrue);
      expect(times.dhuhr, fallback.dhuhr);
    });

    test('a place with a sunrise and a sunset is not estimated', () {
      final cairo = PrayerPlace(30.0444, 31.2357);
      expect(PrayerDay.compute(cairo, _method, _midsummer).estimated, isFalse);
      // Far north, but the sun still rises and sets in March.
      expect(
        PrayerDay.compute(
          _tromso,
          _method,
          DateTime(2026, 3, 20, 12),
        ).estimated,
        isFalse,
      );
    });

    test('the next prayer and the moments of the night can be worked out', () {
      expect(
        nextPrayer(_tromso, _method, _midsummer).at.isAfter(_midsummer),
        isTrue,
      );
      expect(DayMarks.at(_tromso, _method, _midwinter), isA<DayMarks>());
    });

    test('a plan of alerts covers the days around the polar summer', () {
      final alerts = PrayerAlertPlan.compute(
        place: _tromso,
        settings: const PrayerSettings(alerts: {DailyPrayer.fajr}),
        now: DateTime(2026, 5, 20),
        days: 31,
      );
      expect(
        alerts.where((alert) => alert.kind == PrayerAlertKind.atTime),
        hasLength(31),
      );
    });
  });
}
