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
    this.tone = AlarmTone.takbir,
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
      tone: AlarmTone.tryFromJson(json['tone']) ?? AlarmTone.takbir,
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
  /// its prayer; empty for every day (see [effectiveWeekdays]).
  final Set<int> weekdays;

  /// The days it really rings on: [weekdays], or all seven when none are
  /// chosen. The one place that says what an empty choice means; the phone's
  /// alarm clocks are handed dated rings, so they never see it.
  Set<int> get effectiveWeekdays => weekdays.isEmpty ? allWeekdays : weekdays;

  /// Whether it rings every day of the week: none chosen, or all seven.
  bool get everyDay => effectiveWeekdays.length == allWeekdays.length;

  /// Whether it rings for a prayer on a day of the week [weekday], 1 to 7.
  bool ringsOn(int weekday) => effectiveWeekdays.contains(weekday);

  /// Monday to Sunday, as `DateTime.weekday` numbers them.
  static const Set<int> allWeekdays = {1, 2, 3, 4, 5, 6, 7};

  /// What it says when it rings; empty for words the app chooses.
  final String label;

  /// Whether it rings.
  final bool enabled;

  /// The sound it rings with.
  final AlarmTone tone;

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
    AlarmTone? tone,
  }) => PrayerAlarm(
    id: id,
    anchor: anchor ?? this.anchor,
    before: before ?? this.before,
    hours: (hours ?? this.hours).clamp(0, maxHours),
    minutes: (minutes ?? this.minutes).clamp(0, 59),
    weekdays: weekdays ?? this.weekdays,
    label: _clip(label ?? this.label),
    enabled: enabled ?? this.enabled,
    tone: tone ?? this.tone,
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
    'tone': tone.toJson(),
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
      other.enabled == enabled &&
      other.tone == tone;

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
    tone,
  );

  static String _clip(String text) {
    final trimmed = text.trim();
    return trimmed.length <= maxLabel
        ? trimmed
        : trimmed.substring(0, maxLabel);
  }
}

/// Where an alarm's sound comes from.
enum AlarmToneSource {
  /// The takbir the app carries: a voice, without music. The default.
  takbir,

  /// The app's quick beeps.
  beeps,

  /// The app's slow, soft tone.
  soft,

  /// The phone's own default alarm sound, whatever it is set to.
  phoneDefault,

  /// One of the phone's sounds the person picked.
  phone,

  /// A sound file the person brought, copied into the app.
  file;

  /// Whether it is one the person chose, with an address and a name.
  bool get chosen => this == phone || this == file;

  /// Whether an app installed before it was added cannot ring it.
  bool get added => this == beeps || this == soft || this == file;
}

/// The sound an alarm rings with.
@immutable
class AlarmTone {
  /// Creates a tone. A phone's sound or a file needs its [uri].
  const AlarmTone({required this.source, this.uri = '', this.name = ''})
    : assert(
        (source != AlarmToneSource.phone && source != AlarmToneSource.file) ||
            uri != '',
      );

  /// The takbir the app carries.
  static const AlarmTone takbir = AlarmTone(source: AlarmToneSource.takbir);

  /// The phone's default alarm sound.
  static const AlarmTone phoneDefault = AlarmTone(
    source: AlarmToneSource.phoneDefault,
  );

  /// Reads a tone saved by [toJson], or null when it cannot be read.
  static AlarmTone? tryFromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final source = AlarmToneSource.values
        .where((value) => value.name == json['source'])
        .firstOrNull;
    final uri = json['uri'];
    final name = json['name'];
    return switch (source) {
      null => null,
      _ when source.chosen && (uri is! String || uri.isEmpty) => null,
      _ when source.chosen => AlarmTone(
        source: source,
        uri: uri! as String,
        name: name is String ? name : '',
      ),
      _ => AlarmTone(source: source),
    };
  }

  /// Where the sound comes from.
  final AlarmToneSource source;

  /// The phone's address of the sound picked, or the saved name of the file
  /// brought; empty for the others.
  final String uri;

  /// The name of the sound picked or the file brought, to show it.
  final String name;

  /// The form [tryFromJson] reads, and the platform too.
  Map<String, Object> toJson() => {
    'source': source.name,
    if (source.chosen) ...{'uri': uri, 'name': name},
  };

  @override
  bool operator ==(Object other) =>
      other is AlarmTone &&
      other.source == source &&
      other.uri == uri &&
      other.name == name;

  @override
  int get hashCode => Object.hash(source, uri, name);
}

/// What the volume buttons do while an alarm rings.
enum AlarmVolumeKeys {
  /// Put it off for the snooze length.
  snooze,

  /// Stop it.
  stop,

  /// Nothing: they change the volume, as usual.
  none,
}

/// The choices every prayer alarm shares, as an alarm clock's settings.
@immutable
class PrayerAlarmOptions {
  /// Creates the options.
  const PrayerAlarmOptions({
    this.snoozeMinutes = 10,
    this.volumeKeys = AlarmVolumeKeys.snooze,
    this.vibrate = true,
    this.upcomingMinutes = defaultUpcomingMinutes,
    this.volume = 0,
    this.riseSeconds = 0,
    this.ringMinutes = 10,
  });

  /// The volumes offered, in percent of the loudest; 0 leaves the phone's.
  static const List<int> volumeChoices = [0, 50, 75, 100];

  /// The seconds offered for the sound to rise from quiet; 0 starts loud.
  static const List<int> riseChoices = [0, 15, 30, 60];

  /// How many minutes an unanswered ring may last before it is put off.
  static const List<int> ringChoices = [5, 10, 15, 30];

  /// The snooze lengths offered, in minutes.
  static const List<int> snoozeChoices = [5, 10, 15, 20, 30];

  /// How long before an alarm its quiet notice may come, in minutes: 0 for
  /// none.
  static const List<int> upcomingChoices = [0, 10, 30, 60, 120];

  /// The lead the notice has until the person changes it: an hour.
  static const int defaultUpcomingMinutes = 60;

  /// The default an earlier version had, saved along with the other choices
  /// whether the person picked it or not: read as never chosen.
  static const int _oldDefaultUpcomingMinutes = 30;

  /// Reads options saved by [toJson]; anything unreadable takes its default.
  factory PrayerAlarmOptions.fromJson(Object? json) {
    if (json is! Map<String, Object?>) return const PrayerAlarmOptions();
    final snooze = json['snoozeMinutes'];
    int chosen(String name, List<int> choices, int otherwise) {
      final value = json[name];
      return value is int && choices.contains(value) ? value : otherwise;
    }

    return PrayerAlarmOptions(
      volume: chosen('volume', volumeChoices, 0),
      riseSeconds: chosen('riseSeconds', riseChoices, 0),
      ringMinutes: chosen('ringMinutes', ringChoices, 10),
      snoozeMinutes: snooze is int && snoozeChoices.contains(snooze)
          ? snooze
          : 10,
      volumeKeys:
          AlarmVolumeKeys.values
              .where((value) => value.name == json['volumeKeys'])
              .firstOrNull ??
          AlarmVolumeKeys.snooze,
      vibrate: json['vibrate'] != false,
      upcomingMinutes: switch ((
        json['noticeMinutes'],
        json['upcomingMinutes'],
      )) {
        (final int minutes, _) when upcomingChoices.contains(minutes) =>
          minutes,
        (null, final int old)
            when old != _oldDefaultUpcomingMinutes &&
                upcomingChoices.contains(old) =>
          old,
        _ => defaultUpcomingMinutes,
      },
    );
  }

  /// How long the snooze puts an alarm off, one of [snoozeChoices].
  final int snoozeMinutes;

  /// What the volume buttons do while it rings.
  final AlarmVolumeKeys volumeKeys;

  /// Whether the phone vibrates while it rings.
  final bool vibrate;

  /// How many minutes before an alarm rings the quiet «upcoming alarm»
  /// notice comes, one of [upcomingChoices]; 0 for none.
  final int upcomingMinutes;

  /// The alarm's volume while it rings, one of [volumeChoices].
  final int volume;

  /// How long the sound takes to rise, one of [riseChoices].
  final int riseSeconds;

  /// How long an unanswered ring lasts, one of [ringChoices].
  final int ringMinutes;

  /// A copy with the given fields replaced.
  PrayerAlarmOptions copyWith({
    int? snoozeMinutes,
    AlarmVolumeKeys? volumeKeys,
    bool? vibrate,
    int? upcomingMinutes,
    int? volume,
    int? riseSeconds,
    int? ringMinutes,
  }) => PrayerAlarmOptions(
    volume: volume ?? this.volume,
    riseSeconds: riseSeconds ?? this.riseSeconds,
    ringMinutes: ringMinutes ?? this.ringMinutes,
    snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
    volumeKeys: volumeKeys ?? this.volumeKeys,
    vibrate: vibrate ?? this.vibrate,
    upcomingMinutes: upcomingMinutes ?? this.upcomingMinutes,
  );

  /// The form [PrayerAlarmOptions.fromJson] reads.
  Map<String, Object> toJson() => {
    'snoozeMinutes': snoozeMinutes,
    'volumeKeys': volumeKeys.name,
    'vibrate': vibrate,
    'noticeMinutes': upcomingMinutes,
    'volume': volume,
    'riseSeconds': riseSeconds,
    'ringMinutes': ringMinutes,
  };

  @override
  bool operator ==(Object other) =>
      other is PrayerAlarmOptions &&
      other.snoozeMinutes == snoozeMinutes &&
      other.volumeKeys == volumeKeys &&
      other.vibrate == vibrate &&
      other.upcomingMinutes == upcomingMinutes &&
      other.volume == volume &&
      other.riseSeconds == riseSeconds &&
      other.ringMinutes == ringMinutes;

  @override
  int get hashCode => Object.hash(
    snoozeMinutes,
    volumeKeys,
    vibrate,
    upcomingMinutes,
    volume,
    riseSeconds,
    ringMinutes,
  );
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
  /// rings once (see `PrayerAlert.key`) and a dismissed one stays dismissed.
  /// It holds the alarm's prayer and distance too: one set to another time is
  /// another ring, while the prayer's own time moving a little is not.
  final String key;

  /// When it rings.
  final DateTime at;

  /// The alarm it belongs to.
  final PrayerAlarm alarm;

  /// When its prayer (or moment) is.
  final DateTime prayerAt;

  /// When the quiet «upcoming alarm» notice comes, [lead] minutes before the
  /// ring (through midnight too); null for a [lead] of 0. It may be already
  /// past: the ring is sooner than the lead.
  DateTime? noticeAt(int lead) =>
      lead <= 0 ? null : at.subtract(Duration(minutes: lead));

  /// What the [key] of every ring of the alarm [alarmId] starts with.
  static String keyPrefix(String alarmId) => 'alarm:$alarmId:';
}

/// Works out when the alarms ring.
abstract final class PrayerAlarmPlan {
  /// The first id of the alarms' rings: after the prayer alerts' (which end
  /// below `PrayerAlertPlan.firstIqamaId` and its 160 ids).
  static const int firstId = 7005000;

  /// The ids each alarm may take: one for each day of the longest plan, and
  /// the day before it.
  static const int _perAlarm = PrayerAlertPlan.maxDays + 1;

  /// The ids of the rings' notices (iOS): the same shape, after the rings'.
  static const int firstNoticeId = firstId + PrayerAlarm.maxAlarms * _perAlarm;

  /// Whether [id] belongs to an alarm's ring or to its «upcoming» notice.
  static bool owns(int id) =>
      id >= firstId && id < firstNoticeId + PrayerAlarm.maxAlarms * _perAlarm;

  /// The id of the «upcoming» notice (iOS) of the ring [ring].
  static int noticeId(AlarmRing ring) => ring.id + (firstNoticeId - firstId);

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
        if (!alarm.ringsOn(date.weekday)) continue;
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
            key:
                '${AlarmRing.keyPrefix(alarm.id)}$dateKey:'
                '${alarm.anchor.name}:${alarm.offset.inMinutes}',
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
