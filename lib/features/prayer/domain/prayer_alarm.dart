import 'package:meta/meta.dart';

import 'eid.dart';
import 'prayer_alerts.dart';
import 'prayer_times.dart';

/// The moment of the day a prayer alarm is set by.
enum AlarmAnchor {
  /// Fajr's time.
  fajr,

  /// Sunrise, when Fajr's time ends.
  sunrise,

  /// Dhuhr's time, every day.
  dhuhr,

  /// The Friday prayer: Dhuhr's time on Fridays only.
  jumuah,

  /// Asr's time.
  asr,

  /// Maghrib's time.
  maghrib,

  /// Isha's time.
  isha,

  /// The Eid prayer, about when it begins: on the two Eids only.
  eid;

  /// Reads a saved name, or null for anything else.
  static AlarmAnchor? tryParse(Object? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }

  /// Its moment on [day], or null when it has none that day (the Friday
  /// prayer on another day, the Eid prayer on a day not an Eid).
  DateTime? on(PrayerDay day, DateTime date, {int hijriShift = 0}) =>
      switch (this) {
        fajr => day.fajr,
        sunrise => day.sunrise,
        dhuhr => day.dhuhr,
        jumuah => date.weekday == DateTime.friday ? day.dhuhr : null,
        asr => day.asr,
        maghrib => day.maghrib,
        isha => day.isha,
        eid =>
          Eid.on(date, shift: hijriShift) == null ? null : Eid.prayerTime(day),
      };
}

/// An alarm the person set a while before or after a prayer, which rings
/// like an alarm clock until it is stopped.
@immutable
class PrayerAlarm {
  /// Creates an alarm.
  const PrayerAlarm({
    required this.id,
    required this.anchor,
    this.before = true,
    this.hours = 0,
    this.minutes = 30,
    this.weekdays = const {},
    this.label = '',
    this.enabled = true,
  });

  /// Reads an alarm saved by [toJson], or null for anything unreadable or out
  /// of range, so one bad entry does not stop the rest.
  static PrayerAlarm? tryFromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final id = json['id'];
    final anchor = AlarmAnchor.tryParse(json['anchor']);
    final hours = json['hours'];
    final minutes = json['minutes'];
    if (id is! String ||
        id.isEmpty ||
        anchor == null ||
        hours is! int ||
        minutes is! int ||
        hours < 0 ||
        hours > maxHours ||
        minutes < 0 ||
        minutes > 59) {
      return null;
    }
    final weekdays = json['weekdays'];
    final label = json['label'];
    return PrayerAlarm(
      id: id,
      anchor: anchor,
      before: json['before'] != false,
      hours: hours,
      minutes: minutes,
      weekdays: {
        if (weekdays is List<Object?>)
          for (final day in weekdays)
            if (day is int && day >= DateTime.monday && day <= DateTime.sunday)
              day,
      },
      label: label is String ? _clip(label) : '',
      enabled: json['on'] != false,
    );
  }

  /// The most alarms a person may set.
  static const int maxAlarms = 10;

  /// The most hours before or after its prayer an alarm may be.
  static const int maxHours = 12;

  /// The longest label.
  static const int maxLabel = 60;

  /// A name that stays the same for the alarm's life.
  final String id;

  /// The prayer (or moment) it is set by.
  final AlarmAnchor anchor;

  /// Whether it rings before [anchor]; else after it.
  final bool before;

  /// Hours before or after, 0 to [maxHours].
  final int hours;

  /// Minutes before or after, besides [hours], 0 to 59.
  final int minutes;

  /// The days of the week it rings on, 1 Monday to 7 Sunday, by the day of
  /// its prayer; empty for every day.
  final Set<int> weekdays;

  /// What it says when it rings; empty for words the app chooses.
  final String label;

  /// Whether it rings.
  final bool enabled;

  /// How far from its prayer it rings: negative before, positive after.
  Duration get offset {
    final length = Duration(hours: hours, minutes: minutes);
    return before ? -length : length;
  }

  /// A copy with the given fields replaced.
  PrayerAlarm copyWith({
    AlarmAnchor? anchor,
    bool? before,
    int? hours,
    int? minutes,
    Set<int>? weekdays,
    String? label,
    bool? enabled,
  }) => PrayerAlarm(
    id: id,
    anchor: anchor ?? this.anchor,
    before: before ?? this.before,
    hours: (hours ?? this.hours).clamp(0, maxHours),
    minutes: (minutes ?? this.minutes).clamp(0, 59),
    weekdays: weekdays ?? this.weekdays,
    label: _clip(label ?? this.label),
    enabled: enabled ?? this.enabled,
  );

  /// The form [tryFromJson] reads.
  Map<String, Object> toJson() => {
    'id': id,
    'anchor': anchor.name,
    'before': before,
    'hours': hours,
    'minutes': minutes,
    'weekdays': [...weekdays.toList()..sort()],
    'label': label,
    'on': enabled,
  };

  @override
  bool operator ==(Object other) =>
      other is PrayerAlarm &&
      other.id == id &&
      other.anchor == anchor &&
      other.before == before &&
      other.hours == hours &&
      other.minutes == minutes &&
      other.weekdays.length == weekdays.length &&
      other.weekdays.containsAll(weekdays) &&
      other.label == label &&
      other.enabled == enabled;

  @override
  int get hashCode => Object.hash(
    id,
    anchor,
    before,
    hours,
    minutes,
    Object.hashAllUnordered(weekdays),
    label,
    enabled,
  );

  static String _clip(String text) {
    final trimmed = text.trim();
    return trimmed.length <= maxLabel
        ? trimmed
        : trimmed.substring(0, maxLabel);
  }
}

/// Reads a saved list of alarms, skipping what cannot be read.
List<PrayerAlarm> parsePrayerAlarms(Object? json) => [
  if (json is List<Object?>)
    for (final entry in json) ?PrayerAlarm.tryFromJson(entry),
];

/// One time an alarm rings.
@immutable
class AlarmRing {
  /// Creates a ring.
  const AlarmRing({
    required this.id,
    required this.key,
    required this.at,
    required this.alarm,
    required this.prayerAt,
  });

  /// The id the platform knows it by, stable for an alarm and a day of the
  /// plan.
  final int id;

  /// Names it for its alarm on its prayer's day, from plan to plan, so it
  /// rings once (see `PrayerAlert.key`).
  final String key;

  /// When it rings.
  final DateTime at;

  /// The alarm it belongs to.
  final PrayerAlarm alarm;

  /// When its prayer (or moment) is.
  final DateTime prayerAt;
}

/// Works out when the alarms ring.
abstract final class PrayerAlarmPlan {
  /// The first id of the alarms' rings: after the prayer alerts' (which end
  /// below `PrayerAlertPlan.firstIqamaId` and its 160 ids).
  static const int firstId = 7005000;

  /// The ids each alarm may take: one for each day of the longest plan, and
  /// the day before it.
  static const int _perAlarm = PrayerAlertPlan.maxDays + 1;

  /// Whether [id] belongs to an alarm's ring.
  static bool owns(int id) =>
      id >= firstId && id < firstId + PrayerAlarm.maxAlarms * _perAlarm;

  /// The rings of the [alarms] that are on, after [now], at [place], for
  /// [days] days, by time. The day before is looked at too: an alarm hours
  /// after Isha may ring after midnight.
  static List<AlarmRing> compute({
    required List<PrayerAlarm> alarms,
    required PrayerPlace place,
    required PrayerSettings settings,
    required DateTime now,
    int days = 7,
  }) {
    assert(days >= 1 && days <= PrayerAlertPlan.maxDays);
    final on = [
      for (final (index, alarm) in alarms.indexed)
        if (alarm.enabled && index < PrayerAlarm.maxAlarms) (index, alarm),
    ];
    if (on.isEmpty) return const [];
    final method = settings.method ?? PrayerMethod.forPlace(place);
    final tuning = settings.tuningAt(place);
    final rings = <AlarmRing>[];
    for (var day = -1; day < days; day++) {
      final date = DateTime(now.year, now.month, now.day + day);
      final times = PrayerDay.compute(place, method, date, tuning: tuning);
      final dateKey =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';
      for (final (index, alarm) in on) {
        if (alarm.weekdays.isNotEmpty &&
            !alarm.weekdays.contains(date.weekday)) {
          continue;
        }
        final prayerAt = alarm.anchor.on(
          times,
          date,
          hijriShift: settings.hijriShift,
        );
        if (prayerAt == null) continue;
        final at = prayerAt.add(alarm.offset);
        if (!at.isAfter(now)) continue;
        rings.add(
          AlarmRing(
            id:
                firstId +
                index * _perAlarm +
                (day < 0 ? PrayerAlertPlan.maxDays : day),
            key: 'alarm:${alarm.id}:$dateKey',
            at: at,
            alarm: alarm,
            prayerAt: prayerAt,
          ),
        );
      }
    }
    return rings..sort((a, b) => a.at.compareTo(b.at));
  }
}
