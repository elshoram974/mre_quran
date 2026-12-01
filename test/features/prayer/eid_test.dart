import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/eid.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';

void main() {
  // By the Umm al-Qura calendar: Eid al-Fitr 1448 is Tuesday 9 March 2027,
  // the first of Dhul-Hijjah Friday 7 May, Eid al-Adha Sunday 16 May.
  final fitr = DateTime(2027, 3, 9);
  final tenDays = DateTime(2027, 5, 7);
  final adha = DateTime(2027, 5, 16);
  DateTime day(DateTime from, int days) =>
      DateTime(from.year, from.month, from.day + days);

  test('the Eids fall on their Hijri dates, moved by the Hijri shift', () {
    expect(Eid.on(fitr), Eid.fitr);
    expect(Eid.on(adha), Eid.adha);
    expect(Eid.on(day(fitr, -1)), isNull);
    expect(Eid.on(day(adha, 1)), isNull);
    // A calendar a day ahead of the moon: Eid comes a day later.
    expect(Eid.on(fitr, shift: -1), isNull);
    expect(Eid.on(day(fitr, 1), shift: -1), Eid.fitr);
  });

  test('the Eid prayer is about twenty minutes after sunrise', () {
    final cairo = PrayerPlace(30.0444, 31.2357);
    final times = PrayerDay.compute(cairo, PrayerMethod.egyptian, fitr);
    expect(
      Eid.prayerTime(times),
      times.sunrise.add(const Duration(minutes: 20)),
    );
  });

  test('the takbeer of Eid al-Fitr is said from the sunset before it', () {
    expect(Takbeer.fitrEve(day(fitr, -1)), isTrue);
    expect(Takbeer.fitrEve(fitr), isFalse);
    expect(Takbeer.fitrEve(day(fitr, -2)), isFalse);
  });

  test('the takbeer after the prayers runs from Fajr of Arafah to Asr of '
      'the thirteenth', () {
    final arafah = day(adha, -1);
    expect(Takbeer.afterPrayer(DailyPrayer.isha, day(arafah, -1)), isFalse);
    expect(Takbeer.afterPrayer(DailyPrayer.fajr, arafah), isTrue);
    expect(Takbeer.afterPrayer(DailyPrayer.isha, day(adha, 2)), isTrue);
    final last = day(adha, 3);
    expect(Takbeer.afterPrayer(DailyPrayer.asr, last), isTrue);
    expect(Takbeer.afterPrayer(DailyPrayer.maghrib, last), isFalse);
    expect(Takbeer.afterPrayer(DailyPrayer.fajr, day(last, 1)), isFalse);
  });

  test('the ten days of Dhul-Hijjah begin on its first', () {
    expect(Takbeer.tenDaysBegin(tenDays), isTrue);
    expect(Takbeer.tenDaysBegin(day(tenDays, 1)), isFalse);
    expect(Takbeer.tenDaysBegin(day(tenDays, -1)), isFalse);
  });
}
