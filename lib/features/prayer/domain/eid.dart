import 'hijri_date.dart';
import 'prayer_times.dart';

/// The two Eids, by the Hijri calendar (moved by the person's Hijri shift).
enum Eid {
  /// Eid al-Fitr, the first of Shawwal.
  fitr,

  /// Eid al-Adha, the tenth of Dhul-Hijjah.
  adha;

  /// The Eid that falls on [day], or null on any other day.
  static Eid? on(DateTime day, {int shift = 0}) {
    final hijri = HijriDate.of(_noon(day), shift: shift);
    if (hijri.month == 10 && hijri.day == 1) return fitr;
    if (hijri.month == 12 && hijri.day == 10) return adha;
    return null;
  }

  /// How long after sunrise the Eid prayer's time is taken to begin: once
  /// the sun has risen a spear's length. Mosques differ, so the app says
  /// "about".
  static const Duration afterSunrise = Duration(minutes: 20);

  /// About when the Eid prayer begins on [day].
  static DateTime prayerTime(PrayerDay day) => day.sunrise.add(afterSunrise);
}

/// When the takbeer of the Eids is said.
abstract final class Takbeer {
  /// Whether the night after [day] is Eid al-Fitr's: the takbeer is said
  /// from its sunset until the Eid prayer.
  static bool fitrEve(DateTime day, {int shift = 0}) =>
      Eid.on(DateTime(day.year, day.month, day.day + 1), shift: shift) ==
      Eid.fitr;

  /// Whether the takbeer is said after [prayer] on [day]: from Fajr of the
  /// day of Arafah, the ninth of Dhul-Hijjah, to Asr of the thirteenth, the
  /// last of the days of Tashreeq.
  static bool afterPrayer(DailyPrayer prayer, DateTime day, {int shift = 0}) {
    final hijri = HijriDate.of(_noon(day), shift: shift);
    if (hijri.month != 12) return false;
    if (hijri.day >= 9 && hijri.day <= 12) return true;
    return hijri.day == 13 && prayer.index <= DailyPrayer.asr.index;
  }

  /// Whether [day] is the first of Dhul-Hijjah, when its ten days begin.
  static bool tenDaysBegin(DateTime day, {int shift = 0}) {
    final hijri = HijriDate.of(_noon(day), shift: shift);
    return hijri.month == 12 && hijri.day == 1;
  }
}

/// [day] at noon, so the hour never moves the date.
DateTime _noon(DateTime day) => DateTime(day.year, day.month, day.day, 12);
