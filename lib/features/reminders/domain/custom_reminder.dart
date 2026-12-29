import 'package:meta/meta.dart';

import '../../adhkar/domain/adhkar_reminder_plan.dart';
import '../../adhkar/domain/reminder_setting.dart';
import '../../prayer/domain/prayer_times.dart';
import '../../prayer/domain/prayer_tuning.dart';
import 'reminder_voice.dart';

/// How often a reminder the person made comes.
enum ReminderRepeat {
  /// Every day.
  daily,

  /// On the chosen days of the week.
  weekly,

  /// On one day of every month.
  monthly;

  /// Reads a saved name, or null for anything else.
  static ReminderRepeat? tryParse(Object? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

/// One moment a reminder comes at: a time of day, on a day of the week for a
/// weekly one, or on a day of the month for a monthly one.
@immutable
class ReminderSlot {
  /// Creates a moment.
  const ReminderSlot({required this.minutes, this.weekday, this.dayOfMonth});

  /// Minutes after midnight.
  final int minutes;

  /// 1 Monday to 7 Sunday, for a weekly reminder.
  final int? weekday;

  /// 1 to 28, for a monthly reminder.
  final int? dayOfMonth;
}

/// A reminder the person made for themselves, with their own words.
///
/// It repeats daily, on chosen days of the week, or on a day of the month,
/// and may come at several times of the day. A daily or weekly one may instead
/// follow a prayer: [offset] minutes from its time ([prayer]), planned from the
/// prayer times of the person's place; [times] are then the fixed times it
/// falls back on while no place is known. A daily one may instead come again
/// and again, [every] so many minutes from the first of [times] to [until].
///
/// It may be heard as a [voice] of its own.
@immutable
class CustomReminder {
  /// Creates a reminder. Prefer [normalized] for what the person typed.
  const CustomReminder({
    required this.id,
    required this.title,
    required this.times,
    this.note = '',
    this.repeat = ReminderRepeat.daily,
    this.weekdays = const {},
    this.dayOfMonth = 1,
    this.prayer,
    this.offset = 0,
    this.enabled = true,
    this.every = 0,
    this.until = 0,
    this.voice,
  });

  /// Reads a reminder saved by [toJson]. Returns null for anything unreadable
  /// or out of range, so one bad entry does not stop the rest.
  static CustomReminder? tryFromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final id = json['id'];
    final title = json['title'];
    final times = json['times'];
    final repeat = ReminderRepeat.tryParse(json['repeat']);
    if (id is! String ||
        id.isEmpty ||
        title is! String ||
        title.trim().isEmpty ||
        times is! List<Object?> ||
        repeat == null) {
      return null;
    }
    final weekdays = json['weekdays'];
    final prayerName = json['p'];
    final reminder = CustomReminder(
      id: id,
      title: title,
      note: json['note'] is String ? json['note']! as String : '',
      repeat: repeat,
      times: [
        for (final time in times)
          if (time is int && time >= 0 && time < 1440) time,
      ],
      weekdays: {
        if (weekdays is List<Object?>)
          for (final day in weekdays)
            if (day is int && day >= DateTime.monday && day <= DateTime.sunday)
              day,
      },
      dayOfMonth: json['day'] is int ? json['day']! as int : 1,
      prayer: DailyPrayer.values
          .where((value) => value.name == prayerName)
          .firstOrNull,
      offset: json['o'] is int ? json['o']! as int : 0,
      enabled: json['on'] != false,
      every: json['every'] is int ? json['every']! as int : 0,
      until: json['until'] is int ? json['until']! as int : 0,
      voice: ReminderVoice.tryFromJson(json['voice']),
    ).normalized();
    return reminder.problem == null ? reminder : null;
  }

  /// The most reminders a person may make: each is kept by the system, which
  /// holds only so many (iOS 64, shared with the prayer alerts).
  static const int maxReminders = 20;

  /// The most times of the day one reminder may have.
  static const int maxTimes = 6;

  /// The most moments one reminder may have: its times, over its days.
  static const int maxSlots = 14;

  /// The most moments of one that comes [every] so often. Each is one of the
  /// 64 an iPhone holds.
  static const int maxRepeats = 36;

  /// The most daily moments all of the reminders at fixed times may come to
  /// on an iPhone, which keeps 64 notifications: the rest are the prayers'.
  static const int maxDailyOnIphone = 32;

  /// Whether [candidate], on beside [all], asks an iPhone for more than its
  /// share. Only where one comes every so often, which is what can.
  static bool overIphoneShare(
    Iterable<CustomReminder> all,
    CustomReminder candidate,
  ) {
    final on = [
      for (final reminder in all)
        if (reminder.id != candidate.id && reminder.enabled) reminder,
      candidate,
    ].where((reminder) => reminder.prayer == null).toList();
    return on.any((reminder) => reminder.every > 0) &&
        on.fold(0, (sum, reminder) => sum + reminder.slots.length) >
            maxDailyOnIphone;
  }

  /// How often one may come again, in minutes.
  static const List<int> intervals = [30, 60, 120, 180];

  /// The longest title.
  static const int maxTitle = 60;

  /// The longest note.
  static const int maxNote = 200;

  /// The last day of the month a monthly reminder may be on: every month has
  /// it.
  static const int maxDayOfMonth = 28;

  /// A name that stays the same for the reminder's life.
  final String id;

  /// What the notification's title says.
  final String title;

  /// What it says under the title; empty for a line the app words itself.
  final String note;

  /// How often it comes.
  final ReminderRepeat repeat;

  /// The days of the week of a weekly reminder, 1 Monday to 7 Sunday.
  final Set<int> weekdays;

  /// The day of the month of a monthly reminder, 1 to [maxDayOfMonth].
  final int dayOfMonth;

  /// Times of the day, minutes after midnight, earliest first. For one that
  /// follows a [prayer], the times it comes at while no place is known.
  final List<int> times;

  /// The prayer a daily or weekly reminder follows, or null for fixed times.
  final DailyPrayer? prayer;

  /// Minutes after [prayer]'s time, negative for before it, within
  /// `-ReminderSetting.maxOffset` to `ReminderSetting.maxOffset`.
  final int offset;

  /// Whether it comes.
  final bool enabled;

  /// The minutes between one coming and the next, or 0 to come at [times].
  final int every;

  /// The last minute of the day it may come again at, after midnight when it
  /// is earlier than the first.
  final int until;

  /// What it is heard as, or null for the phone's notification sound.
  final ReminderVoice? voice;

  /// A copy cleaned of what a form lets through: texts trimmed and cut to
  /// their length, times sorted and without repeats, days in range.
  CustomReminder normalized() {
    String clip(String text, int length) {
      final trimmed = text.trim();
      return trimmed.length <= length
          ? trimmed
          : trimmed.substring(0, length).trimRight();
    }

    // Only a daily one at fixed times comes again and again, from one time.
    final repeating =
        every > 0 && repeat == ReminderRepeat.daily && prayer == null;
    final sorted = {...times}.where((time) => time >= 0 && time < 1440).toList()
      ..sort();
    return CustomReminder(
      id: id,
      title: clip(title, maxTitle),
      note: clip(note, maxNote),
      repeat: repeat,
      weekdays: {
        for (final day in weekdays)
          if (day >= DateTime.monday && day <= DateTime.sunday) day,
      },
      dayOfMonth: dayOfMonth.clamp(1, maxDayOfMonth),
      // A day of the month has no prayer to follow.
      prayer: repeat == ReminderRepeat.monthly ? null : prayer,
      offset: offset.clamp(
        -ReminderSetting.maxOffset,
        ReminderSetting.maxOffset,
      ),
      // The first given is where it starts from, not the earliest of them.
      times: repeating
          ? times.where((time) => time >= 0 && time < 1440).take(1).toList()
          : sorted,
      enabled: enabled,
      every: repeating ? every : 0,
      until: repeating ? until.clamp(0, 1439) : 0,
      voice: voice,
    );
  }

  /// What stops this being saved, or null when it can be.
  ReminderProblem? get problem {
    if (title.trim().isEmpty) return ReminderProblem.noTitle;
    if (times.isEmpty) return ReminderProblem.noTime;
    if (times.length > maxTimes) return ReminderProblem.tooManyTimes;
    if (repeat == ReminderRepeat.weekly && weekdays.isEmpty) {
      return ReminderProblem.noDay;
    }
    if (every > 0) {
      return slots.length > maxRepeats ? ReminderProblem.tooManyRepeats : null;
    }
    if (slots.length > maxSlots) return ReminderProblem.tooManyMoments;
    return null;
  }

  /// Where the prayer times come from: the moments of a reminder that follows
  /// a prayer on the days after [now], for [days] days from today, one a day
  /// (see [AdhkarReminderPlan.compute]). The days of a weekly one are those of
  /// the day its prayer belongs to. Empty when it follows no prayer.
  List<PlannedReminder> planFromPrayer({
    required PrayerPlace place,
    required PrayerMethod method,
    required PrayerTuning tuning,
    required DateTime now,
    required int days,
  }) {
    final prayer = this.prayer;
    if (prayer == null) return const [];
    final planned = AdhkarReminderPlan.compute(
      setting: ReminderSetting(
        enabled: true,
        minutes: 0,
        prayer: prayer,
        offset: offset,
      ),
      place: place,
      method: method,
      tuning: tuning,
      now: now,
      days: days,
    );
    if (repeat != ReminderRepeat.weekly) return planned;
    return [
      for (final moment in planned)
        if (weekdays.contains(
          DateTime(now.year, now.month, now.day + moment.dayOffset).weekday,
        ))
          moment,
    ];
  }

  /// The times of day of one that comes [every] so often: from the first of
  /// [times] to [until], over midnight when that is earlier.
  List<int> get _repeats {
    final from = times.first;
    final span = (until - from) % 1440;
    return [for (var at = 0; at <= span; at += every) (from + at) % 1440];
  }

  /// Every moment it comes at, which the system is given one by one.
  List<ReminderSlot> get slots => switch (repeat) {
    ReminderRepeat.daily => [
      for (final time in every > 0 && times.isNotEmpty ? _repeats : times)
        ReminderSlot(minutes: time),
    ],
    ReminderRepeat.weekly => [
      for (final day in (weekdays.toList()..sort()))
        for (final time in times) ReminderSlot(minutes: time, weekday: day),
    ],
    ReminderRepeat.monthly => [
      for (final time in times)
        ReminderSlot(minutes: time, dayOfMonth: dayOfMonth),
    ],
  };

  /// When it first comes after [now], or null when it has no moment yet.
  DateTime? nextAfter(DateTime now) {
    DateTime? first;
    for (final slot in slots) {
      final at = _next(slot, now);
      if (first == null || at.isBefore(first)) first = at;
    }
    return first;
  }

  static DateTime _next(ReminderSlot slot, DateTime now) {
    DateTime on(DateTime day) => DateTime(
      day.year,
      day.month,
      day.day,
      slot.minutes ~/ 60,
      slot.minutes % 60,
    );
    final dayOfMonth = slot.dayOfMonth;
    if (dayOfMonth != null) {
      final thisMonth = on(DateTime(now.year, now.month, dayOfMonth));
      return thisMonth.isAfter(now)
          ? thisMonth
          : on(DateTime(now.year, now.month + 1, dayOfMonth));
    }
    var day = DateTime(now.year, now.month, now.day);
    // At most a week and a day: a daily one comes today or tomorrow, a weekly
    // one on the next day that is its weekday.
    for (var step = 0; step < 8; step++) {
      final at = on(day);
      if (at.isAfter(now) &&
          (slot.weekday == null || at.weekday == slot.weekday)) {
        return at;
      }
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return on(day);
  }

  /// A copy with the given changes.
  CustomReminder copyWith({
    String? title,
    String? note,
    ReminderRepeat? repeat,
    Set<int>? weekdays,
    int? dayOfMonth,
    List<int>? times,
    DailyPrayer? prayer,
    int? offset,
    bool? enabled,
    int? every,
    int? until,
    ReminderVoice? voice,
  }) => CustomReminder(
    id: id,
    title: title ?? this.title,
    note: note ?? this.note,
    repeat: repeat ?? this.repeat,
    weekdays: weekdays ?? this.weekdays,
    dayOfMonth: dayOfMonth ?? this.dayOfMonth,
    times: times ?? this.times,
    prayer: prayer ?? this.prayer,
    offset: offset ?? this.offset,
    enabled: enabled ?? this.enabled,
    every: every ?? this.every,
    until: until ?? this.until,
    voice: voice ?? this.voice,
  );

  /// Compact form for storage.
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    if (note.isNotEmpty) 'note': note,
    'repeat': repeat.name,
    if (repeat == ReminderRepeat.weekly) 'weekdays': weekdays.toList()..sort(),
    if (repeat == ReminderRepeat.monthly) 'day': dayOfMonth,
    'times': times,
    if (prayer != null) ...{'p': prayer!.name, 'o': offset},
    if (every > 0) ...{'every': every, 'until': until},
    if (voice != null) 'voice': voice!.toJson(),
    'on': enabled,
  };
}

/// Why a reminder cannot be saved yet.
enum ReminderProblem {
  /// It has no title.
  noTitle,

  /// It has no time of day.
  noTime,

  /// It has more times of the day than are allowed.
  tooManyTimes,

  /// A weekly reminder has no day chosen.
  noDay,

  /// Its times over its days come to more moments than are allowed.
  tooManyMoments,

  /// Coming so often for so long is more than a phone holds.
  tooManyRepeats,
}

/// Reads the saved reminders, skipping any that cannot be read.
List<CustomReminder> parseCustomReminders(Object? json) {
  if (json is! List<Object?>) return const [];
  final seen = <String>{};
  return [
    for (final entry in json)
      if (CustomReminder.tryFromJson(entry) case final reminder?)
        if (seen.add(reminder.id)) reminder,
  ].take(CustomReminder.maxReminders).toList();
}
