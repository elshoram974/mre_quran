import 'package:flutter/foundation.dart';

import 'prayer_alerts.dart';
import 'prayer_times.dart';

/// One prayer's count down on the lock screen: to its adhan from the reminder
/// before it, and on from the adhan to its iqama, each only when the person
/// wants it. The two are one where the first ends and the second starts.
@immutable
class PrayerCountdown {
  /// Creates the count down.
  const PrayerCountdown({
    required this.prayer,
    required this.day,
    required this.adhan,
    this.before,
    this.iqama,
  }) : assert(before != null || iqama != null, 'Nothing to count');

  /// The prayer.
  final DailyPrayer prayer;

  /// The day it belongs to.
  final DateTime day;

  /// When the count to the adhan starts; null without it.
  final DateTime? before;

  /// When the adhan is.
  final DateTime adhan;

  /// When the count to the iqama ends; null without it.
  final DateTime? iqama;

  /// When it starts to show.
  DateTime get start => before ?? adhan;

  /// When what it counts first ends: the adhan, or the iqama when only that
  /// is counted.
  DateTime get turn => before == null ? iqama! : adhan;

  /// When there is nothing left to count.
  DateTime get end => iqama ?? adhan;

  /// Names it: a prayer on its day.
  String get key =>
      '${prayer.name}:${day.year}-${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  /// The count downs of [settings] at [place] not over at [now], soonest
  /// first, for [days] days. One already running is among them.
  static List<PrayerCountdown> compute({
    required PrayerPlace place,
    required PrayerSettings settings,
    required DateTime now,
    int days = 3,
  }) {
    final method = settings.method ?? PrayerMethod.forPlace(place);
    final tuning = settings.tuningAt(place);
    final countdowns = <PrayerCountdown>[];
    // Yesterday's too: Isha far north in summer, or its iqama, may come
    // after midnight.
    for (var offset = -1; offset < days; offset++) {
      final date = DateTime(now.year, now.month, now.day + offset);
      final times = PrayerDay.compute(place, method, date, tuning: tuning);
      for (final prayer in DailyPrayer.values) {
        final adhan = times.of(prayer);
        final before =
            settings.beforeCountdown &&
                settings.beforeReminder &&
                settings.alerts.contains(prayer)
            ? adhan.subtract(Duration(minutes: settings.beforeMinutes))
            : null;
        final iqama = settings.iqamaCountdown && settings.iqamaOn(prayer, date)
            ? adhan.add(Duration(minutes: settings.iqamaAfter(prayer)))
            : null;
        if (before == null && iqama == null) continue;
        final countdown = PrayerCountdown(
          prayer: prayer,
          day: date,
          before: before,
          adhan: adhan,
          iqama: iqama,
        );
        if (countdown.end.isAfter(now)) countdowns.add(countdown);
      }
    }
    return countdowns..sort((a, b) => a.start.compareTo(b.start));
  }
}
