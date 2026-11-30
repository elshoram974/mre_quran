import '../../prayer/domain/prayer_times.dart';

/// The prayer whose time came last at [now]: the name used by
/// `Dhikr.onlyAfter` (`fajr` … `isha`). Before Fajr it is the previous night's
/// Isha. [day] is the day [now] falls in.
String prayerJustPrayed(PrayerDay day, DateTime now) {
  for (final prayer in DailyPrayer.values.reversed) {
    if (!now.isBefore(day.of(prayer))) return prayer.name;
  }
  return DailyPrayer.isha.name;
}
