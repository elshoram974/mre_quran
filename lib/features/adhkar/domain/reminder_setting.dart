import 'package:meta/meta.dart';

import '../../prayer/domain/prayer_times.dart';

/// A daily reminder for one collection.
///
/// It comes at a fixed time of day ([minutes]), or, when [prayer] is set, at
/// that prayer's time moved by [offset] minutes. [usesDefault] says the person
/// never chose when: the collection's own default applies (see
/// `AdhkarReminderDefaults`), and a later change of the default reaches them.
@immutable
class ReminderSetting {
  /// Creates a setting that fires at [minutes] after midnight when [enabled],
  /// or [offset] minutes from [prayer]'s time when [prayer] is set (then
  /// [minutes] is the time to fall back on while the prayer times are not
  /// known).
  const ReminderSetting({
    required this.enabled,
    required this.minutes,
    this.prayer,
    this.offset = 0,
    this.usesDefault = false,
    this.legacy = false,
  });

  /// Reads a setting saved by [toJson]. Returns null for anything unreadable.
  static ReminderSetting? tryFromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final enabled = json['on'];
    final minutes = json['m'];
    if (enabled is! bool || minutes is! int || !isValidMinutes(minutes)) {
      return null;
    }
    final prayerName = json['p'];
    final prayer = DailyPrayer.values
        .where((value) => value.name == prayerName)
        .firstOrNull;
    final offset = json['o'];
    final chosen = json['d'];
    return ReminderSetting(
      enabled: enabled,
      minutes: minutes,
      prayer: prayer,
      offset: offset is int && offset.abs() <= maxOffset ? offset : 0,
      usesDefault: chosen is bool && chosen,
      legacy: chosen is! bool,
    );
  }

  /// The furthest a reminder may be from its prayer, either way, in minutes.
  static const int maxOffset = 180;

  /// Whether the reminder is on.
  final bool enabled;

  /// Time of day as minutes after midnight, 0 to 1439: the time it comes at,
  /// or, for a reminder tied to a [prayer], the one used while the prayer
  /// times are not known.
  final int minutes;

  /// The prayer the reminder follows, or null for a fixed time of day.
  final DailyPrayer? prayer;

  /// Minutes after [prayer]'s time (negative: before it).
  final int offset;

  /// Whether the person never chose the time, so the default applies.
  final bool usesDefault;

  /// Whether it was read from a store that did not say [usesDefault] (before
  /// reminders could follow a prayer). Not saved, and not part of equality.
  final bool legacy;

  /// Hour part of [minutes].
  int get hour => minutes ~/ 60;

  /// Minute part of [minutes].
  int get minute => minutes % 60;

  /// Whether [minutes] is a time of day.
  static bool isValidMinutes(int minutes) => minutes >= 0 && minutes < 1440;

  /// Reads `HH:mm`. Returns null for anything else.
  static int? parseClock(Object? value) {
    if (value is! String) return null;
    final match = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(value);
    if (match == null) return null;
    return int.parse(match[1]!) * 60 + int.parse(match[2]!);
  }

  /// A copy with the given changes.
  ReminderSetting copyWith({bool? enabled, int? minutes}) => ReminderSetting(
    enabled: enabled ?? this.enabled,
    minutes: minutes ?? this.minutes,
    prayer: prayer,
    offset: offset,
    usesDefault: usesDefault,
  );

  /// A copy that comes at the fixed time [minutes], by the person's choice.
  ReminderSetting atFixedTime(int minutes) =>
      ReminderSetting(enabled: enabled, minutes: minutes);

  /// A copy that comes [offset] minutes from [prayer]'s time, by the person's
  /// choice. The fixed time is kept for when the prayer times are unknown.
  ReminderSetting afterPrayer(DailyPrayer prayer, int offset) =>
      ReminderSetting(
        enabled: enabled,
        minutes: minutes,
        prayer: prayer,
        offset: offset.clamp(-maxOffset, maxOffset),
      );

  /// A copy that follows the default [prayer] and [offset], as set by nobody,
  /// with [fallback] as the time to use while the prayer times are unknown.
  ReminderSetting asDefault(DailyPrayer prayer, int offset, int fallback) =>
      ReminderSetting(
        enabled: enabled,
        minutes: fallback,
        prayer: prayer,
        offset: offset,
        usesDefault: true,
      );

  /// Compact form for storage.
  Map<String, Object?> toJson() => {
    'on': enabled,
    'm': minutes,
    'd': usesDefault,
    if (prayer != null && !usesDefault) ...{'p': prayer!.name, 'o': offset},
  };

  @override
  bool operator ==(Object other) =>
      other is ReminderSetting &&
      other.enabled == enabled &&
      other.minutes == minutes &&
      other.prayer == prayer &&
      other.offset == offset &&
      other.usesDefault == usesDefault;

  @override
  int get hashCode =>
      Object.hash(enabled, minutes, prayer, offset, usesDefault);
}
