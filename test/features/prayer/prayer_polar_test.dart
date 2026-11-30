import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';

/// Tromso, Norway: the sun does not set in midsummer or rise in midwinter.
final _tromso = PrayerPlace(69.6492, 18.9553);
final _midsummer = DateTime(2026, 6, 21, 12);
final _midwinter = DateTime(2026, 12, 21, 12);
const _method = PrayerMethod.muslimWorldLeague;

void main() {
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
