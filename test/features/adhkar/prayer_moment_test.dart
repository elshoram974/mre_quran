import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhkar/application/prayer_moment.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';

void main() {
  DateTime at(int hour, [int minute = 0]) =>
      DateTime(2026, 10, 8, hour, minute);
  final day = PrayerDay(
    fajr: at(4, 50),
    sunrise: at(6, 15),
    dhuhr: at(11, 45),
    asr: at(15, 5),
    maghrib: at(17, 35),
    isha: at(18, 50),
  );

  test('the prayer just prayed is the last whose time has come', () {
    expect(prayerJustPrayed(day, at(4, 50)), 'fajr');
    expect(prayerJustPrayed(day, at(9)), 'fajr');
    expect(prayerJustPrayed(day, at(12)), 'dhuhr');
    expect(prayerJustPrayed(day, at(15, 5)), 'asr');
    expect(prayerJustPrayed(day, at(17, 40)), 'maghrib');
    expect(prayerJustPrayed(day, at(23)), 'isha');
  });

  test("before Fajr it is the night's Isha", () {
    expect(prayerJustPrayed(day, at(2)), 'isha');
  });
}
