import 'package:meta/meta.dart';

import '../../prayer/domain/prayer_times.dart';
import '../../prayer/domain/prayer_tuning.dart';
import 'reminder_setting.dart';

/// Where a reminder falls by default: [offset] minutes after [prayer].
typedef ReminderAnchor = ({DailyPrayer prayer, int offset});

/// When each daily adhkar reminder comes if the person never chose.
///
/// The morning adhkar come about half an hour after Fajr, the evening adhkar
/// about half an hour after Asr (their time begins then, and ends at sunset,
/// so after Maghrib would be late), and the sleep adhkar an hour after Isha.
/// Half an hour is the adhan, the usual wait for the iqama and the prayer
/// itself: the person has prayed, and the reminder still meets the time of the
/// adhkar.
abstract final class AdhkarReminderDefaults {
  /// Minutes after Fajr for the morning adhkar.
  static const int morningAfterFajr = 30;

  /// Minutes after Asr for the evening adhkar.
  static const int eveningAfterAsr = 30;

  /// Minutes after Isha for the sleep adhkar.
  static const int sleepAfterIsha = 60;

  /// The offsets (minutes, negative for before) the person may choose.
  static const List<int> offsets = [
    -120,
    -90,
    -60,
    -45,
    -30,
    -20,
    -15,
    -10,
    -5,
    0,
    5,
    10,
    15,
    20,
    30,
    45,
    60,
    90,
    120,
  ];

  /// The default of the collection [id], or null when it has none and so
  /// comes at its fixed time.
  static ReminderAnchor? of(String id) => switch (id) {
    'morning' => (prayer: DailyPrayer.fajr, offset: morningAfterFajr),
    'evening' => (prayer: DailyPrayer.asr, offset: eveningAfterAsr),
    'sleep' => (prayer: DailyPrayer.isha, offset: sleepAfterIsha),
    _ => null,
  };

  /// [saved] as it stands for the collection [id], whose fixed time is
  /// [fallbackMinutes]: a setting the person never changed follows the
  /// default; one saved before reminders could follow a prayer is taken as
  /// never changed when its time is still [fallbackMinutes] (the time every
  /// reminder then began with) and as the person's own fixed time otherwise.
  /// Null [saved] is a reminder that is off, at the default.
  static ReminderSetting resolve(
    String id,
    int fallbackMinutes,
    ReminderSetting? saved,
  ) {
    final anchor = of(id);
    final base =
        saved ?? ReminderSetting(enabled: false, minutes: fallbackMinutes);
    if (anchor == null) return base;
    final untouched =
        saved == null ||
        saved.usesDefault ||
        (saved.legacy &&
            saved.prayer == null &&
            saved.minutes == fallbackMinutes);
    return untouched
        ? base.asDefault(anchor.prayer, anchor.offset, fallbackMinutes)
        : base;
  }
}

/// One reminder to show: a day's moment.
@immutable
class PlannedReminder {
  /// Creates a moment on the day [dayOffset] days from today.
  const PlannedReminder({required this.dayOffset, required this.at});

  /// Days from the day the plan was made: 0 today, 1 tomorrow, -1 yesterday
  /// (a time past midnight belongs to the day before it).
  final int dayOffset;

  /// When it comes, local time.
  final DateTime at;
}

/// Works out when a prayer-tied reminder comes on the coming days, from the
/// real prayer times of the person's place.
abstract final class AdhkarReminderPlan {
  /// The most days a plan covers.
  static const int maxDays = 14;

  /// The moments after [now] of [setting], which must follow a prayer, for
  /// [days] days from today, by time. Yesterday's prayers are looked at too:
  /// an hour after Isha may fall after midnight.
  static List<PlannedReminder> compute({
    required ReminderSetting setting,
    required PrayerPlace place,
    required PrayerMethod method,
    required PrayerTuning tuning,
    required DateTime now,
    int days = 7,
  }) {
    final prayer = setting.prayer;
    assert(prayer != null, 'A fixed time has no plan: it repeats daily.');
    assert(days >= 1 && days <= maxDays);
    if (prayer == null) return const [];
    final planned = <PlannedReminder>[];
    for (var day = -1; day < days; day++) {
      final date = DateTime(now.year, now.month, now.day + day);
      final times = PrayerDay.compute(place, method, date, tuning: tuning);
      final at = times.of(prayer).add(Duration(minutes: setting.offset));
      if (at.isAfter(now)) {
        planned.add(PlannedReminder(dayOffset: day, at: at));
      }
    }
    return planned..sort((a, b) => a.at.compareTo(b.at));
  }
}
