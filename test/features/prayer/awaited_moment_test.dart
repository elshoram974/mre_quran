import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/awaited_moment.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';

final _cairo = PrayerPlace(30.04, 31.24);
const _method = PrayerMethod.egyptian;
const _iqama = PrayerSettings(iqamaReminder: true);
const _second = Duration(seconds: 1);

/// Thursday; the day after is a Friday.
final _day = PrayerDay.compute(_cairo, _method, DateTime(2026, 10, 8));

AwaitedMoment _at(DateTime now, {PrayerSettings settings = _iqama}) =>
    AwaitedMoment.of(
      next: nextPrayer(_cairo, _method, now),
      marks: DayMarks.at(_cairo, _method, now),
      iqama: IqamaClock.waiting(
        place: _cairo,
        method: _method,
        settings: settings,
        now: now,
      ),
    )!;

void main() {
  test('the iqama comes first, then sunrise, then the next prayer', () {
    expect(_at(_day.fajr.subtract(_second)).kind, AwaitedKind.prayer);
    final waiting = _at(_day.fajr.add(_second));
    expect(waiting.kind, AwaitedKind.iqama);
    expect(waiting.day, _day.fajr);
    expect(_at(waiting.at).kind, AwaitedKind.sunrise);
    expect(_at(_day.sunrise.subtract(_second)).at, _day.sunrise);
    final after = _at(_day.sunrise);
    expect(after.kind, AwaitedKind.prayer);
    expect(after.prayer, DailyPrayer.dhuhr);
  });

  test('with the iqama off, sunrise follows Fajr at once', () {
    final moment = _at(
      _day.fajr.add(_second),
      settings: const PrayerSettings(),
    );
    expect(moment.kind, AwaitedKind.sunrise);
  });

  test('on Friday no iqama is waited for after Dhuhr\'s adhan', () {
    final friday = PrayerDay.compute(_cairo, _method, DateTime(2026, 10, 9));
    final moment = _at(friday.dhuhr.add(_second));
    expect(moment.kind, AwaitedKind.prayer);
    expect(moment.prayer, DailyPrayer.asr);
  });

  test('late at night, tomorrow\'s Fajr', () {
    final moment = _at(_day.isha.add(const Duration(hours: 2)));
    expect(moment.kind, AwaitedKind.prayer);
    expect(moment.prayer, DailyPrayer.fajr);
    expect(moment.at.day, 9);
  });

  test('nothing while nothing is known', () {
    expect(AwaitedMoment.of(), isNull);
  });
}
