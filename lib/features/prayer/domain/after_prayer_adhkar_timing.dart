import 'prayer_alerts.dart';
import 'prayer_times.dart';

/// When the adhkar said after a prayer are reminded, when the person did not
/// choose a delay (D-126).
///
/// The adhkar come after the prayer is finished, so the reminder is worked out
/// as the adhan, plus the wait for the iqama, plus the length of the prayer.
/// A fixed offset from the adhan would arrive in the middle of the prayer at
/// Fajr and long after it at Maghrib.
///
/// Every number is an estimate for a typical mosque and is the app's own, not a
/// rule: the iqama gap is the person's when the iqama is set in the app, and
/// [PrayerSettings.defaultIqamaMinutes] otherwise (the same usual gaps the
/// iqama page starts from), so the two never disagree.
abstract final class AfterPrayerAdhkarTiming {
  /// Minutes the congregational prayer lasts, from the iqama to the salam,
  /// with the sunnah that is prayed right after it in congregation: Fajr 2
  /// rak'ahs at a long recitation, Dhuhr 4 plus 2 after, Asr 4, Maghrib 3 plus
  /// 2, Isha 4 plus 2 (the witr is not counted). The fard rak'ahs take about
  /// 2 minutes each, the sunnah after them about 1 to 2 minutes each; Fajr's
  /// two sunnah rak'ahs are prayed before the iqama, so they are not added.
  /// Asr has no sunnah after it.
  static const Map<DailyPrayer, int> prayerMinutes = {
    DailyPrayer.fajr: 6,
    DailyPrayer.dhuhr: 12,
    DailyPrayer.asr: 10,
    DailyPrayer.maghrib: 7,
    DailyPrayer.isha: 12,
  };

  /// Minutes from the adhan to the end of the Friday prayer: the sermons begin
  /// when the adhan is called (there is no iqama gap as on other days) and the
  /// prayer ends 30 to 40 minutes after it in most mosques.
  static const int jumuahMinutes = 35;

  /// The reminder never comes within this many minutes of the next prayer's
  /// adhan.
  static const int marginBeforeNext = 10;

  /// How long after [prayer]'s adhan the reminder comes: the wait for the
  /// iqama ([iqamaDelay] minutes when the person has it set, else the usual
  /// gap) plus the length of the prayer. On Friday ([isFriday]) the Friday
  /// prayer replaces Dhuhr and the estimate is [jumuahMinutes] whatever
  /// [iqamaDelay] is. Ramadan changes nothing: Maghrib's gap and length stay.
  static Duration estimate(
    DailyPrayer prayer, {
    int? iqamaDelay,
    bool isFriday = false,
  }) {
    if (isFriday && prayer == DailyPrayer.dhuhr) {
      return const Duration(minutes: jumuahMinutes);
    }
    final wait = iqamaDelay ?? PrayerSettings.defaultIqamaMinutes[prayer]!;
    return Duration(minutes: wait + prayerMinutes[prayer]!);
  }

  /// When the reminder for the prayer called at [adhan] comes: [estimate]
  /// after it, but no later than [marginBeforeNext] minutes before [nextAdhan]
  /// (and never before the adhan itself). A null [nextAdhan] is no limit.
  static DateTime at(
    DailyPrayer prayer, {
    required DateTime adhan,
    required DateTime? nextAdhan,
    int? iqamaDelay,
    bool isFriday = false,
  }) {
    final wanted = adhan.add(
      estimate(prayer, iqamaDelay: iqamaDelay, isFriday: isFriday),
    );
    if (nextAdhan == null) return wanted;
    final limit = nextAdhan.subtract(const Duration(minutes: marginBeforeNext));
    if (!wanted.isAfter(limit)) return wanted;
    return limit.isAfter(adhan) ? limit : adhan;
  }
}
