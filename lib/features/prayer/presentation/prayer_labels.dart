import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/hijri_date.dart';
import '../domain/prayer_times.dart';
import '../domain/qibla.dart';

/// Keeps a signed coordinate readable inside either an Arabic or English line.
String formatPrayerCoordinate(double value, String Function(String) digits) =>
    '\u2066${digits(value.toStringAsFixed(4))}\u2069';

/// A latitude to one decimal, like "48.5°", kept readable inside either an
/// Arabic or English line.
String formatPrayerDegrees(double value, String Function(String) digits) =>
    '\u2066${digits(value.toStringAsFixed(1))}°\u2069';

/// The name of a calculation method.
String prayerMethodLabel(AppLocalizations l10n, PrayerMethod method) =>
    switch (method) {
      PrayerMethod.egyptian => l10n.methodEgyptian,
      PrayerMethod.muslimWorldLeague => l10n.methodMuslimWorldLeague,
      PrayerMethod.ummAlQura => l10n.methodUmmAlQura,
      PrayerMethod.karachi => l10n.methodKarachi,
      PrayerMethod.northAmerica => l10n.methodNorthAmerica,
      PrayerMethod.dubai => l10n.methodDubai,
      PrayerMethod.kuwait => l10n.methodKuwait,
      PrayerMethod.qatar => l10n.methodQatar,
      PrayerMethod.turkey => l10n.methodTurkey,
      PrayerMethod.singapore => l10n.methodSingapore,
    };

/// A time of day as the device formats it: on the 24-hour clock when the
/// phone is set to it, as the time pickers are.
String formatPrayerTime(
  BuildContext context,
  DateTime time,
  String Function(String) formatDigits,
) => formatDigits(
  MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay(hour: time.hour, minute: time.minute),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  ),
);

/// How long until [at], like "2 h 15 min" or "40 min".
String formatUntil(
  AppLocalizations l10n,
  Duration until,
  String Function(int) digits,
) {
  final minutes = until.inMinutes < 1 ? 1 : until.inMinutes;
  return minutes < 60
      ? l10n.prayerDurationMinutes(digits(minutes))
      : l10n.prayerDuration(digits(minutes ~/ 60), digits(minutes % 60));
}

/// The name of a compass point, like "north-east".
String compassPointName(AppLocalizations l10n, CompassPoint point) =>
    switch (point) {
      CompassPoint.north => l10n.compassNorth,
      CompassPoint.northEast => l10n.compassNorthEast,
      CompassPoint.east => l10n.compassEast,
      CompassPoint.southEast => l10n.compassSouthEast,
      CompassPoint.south => l10n.compassSouth,
      CompassPoint.southWest => l10n.compassSouthWest,
      CompassPoint.west => l10n.compassWest,
      CompassPoint.northWest => l10n.compassNorthWest,
    };

/// A Hijri date like "27 Rabi' al-Thani 1448 AH".
String hijriLabel(
  AppLocalizations l10n,
  HijriDate date,
  String Function(String) digits,
) => l10n.hijriDateLine(
  digits('${date.day}'),
  hijriMonthName(l10n, date.month),
  digits('${date.year}'),
);

/// The name of Hijri month [month], 1 to 12.
String hijriMonthName(AppLocalizations l10n, int month) => switch (month) {
  1 => l10n.hijriMonth1,
  2 => l10n.hijriMonth2,
  3 => l10n.hijriMonth3,
  4 => l10n.hijriMonth4,
  5 => l10n.hijriMonth5,
  6 => l10n.hijriMonth6,
  7 => l10n.hijriMonth7,
  8 => l10n.hijriMonth8,
  9 => l10n.hijriMonth9,
  10 => l10n.hijriMonth10,
  11 => l10n.hijriMonth11,
  _ => l10n.hijriMonth12,
};

/// The glyph for [prayer], following the sun through the day.
IconData prayerIcon(DailyPrayer prayer) => switch (prayer) {
  DailyPrayer.fajr => Icons.wb_twilight_rounded,
  DailyPrayer.dhuhr => Icons.light_mode_outlined,
  DailyPrayer.asr => Icons.wb_sunny_outlined,
  DailyPrayer.maghrib => Icons.nights_stay_outlined,
  DailyPrayer.isha => Icons.bedtime_outlined,
};

/// The glyph for sunrise, which is listed with the prayers but is not one.
const IconData sunriseIcon = Icons.wb_sunny_rounded;

/// The icon of an Eid's prayer.
const IconData eidIcon = Icons.celebration_rounded;
