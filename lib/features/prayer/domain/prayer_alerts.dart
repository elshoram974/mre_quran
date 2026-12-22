import 'package:meta/meta.dart';

import 'after_prayer_adhkar_timing.dart';
import 'prayer_times.dart';
import 'prayer_tuning.dart';

/// The prayer choices: the time alerts, the reminder before them, the
/// after-prayer adhkar reminder, and how the times are worked out.
@immutable
class PrayerSettings {
  /// Creates the settings.
  const PrayerSettings({
    this.adhkarReminder = false,
    this.method,
    this.afterMinutes,
    this.alerts = const {},
    this.beforeReminder = true,
    this.beforeMinutes = 15,
    this.beforeCountdown = true,
    this.automaticLocation = true,
    this.offsets = const {},
    this.daylight = DaylightSaving.automatic,
    this.elevation,
    this.hijriShift = 0,
    this.beforeSound = true,
    this.iqamaReminder = false,
    this.iqamaMinutes = const {},
    this.iqamaSound = true,
    this.iqamaOff = const {},
    this.hadithReminder = true,
  });

  /// Reads settings saved by [toJson]. Anything unreadable gives the defaults.
  factory PrayerSettings.fromJson(Object? json) {
    if (json is! Map<String, Object?>) return const PrayerSettings();
    final after = json['after'];
    final alerts = json['alerts'];
    final before = json['before'];
    final offsets = json['offsets'];
    final elevation = json['elevation'];
    final hijriShift = json['hijriShift'];
    final iqama = json['iqamaMinutes'];
    return PrayerSettings(
      adhkarReminder: json['on'] == true,
      method: PrayerMethod.tryParse(json['method']),
      afterMinutes: _readAfter(after, json['afterManual']),
      beforeReminder: json['beforeOn'] != false,
      beforeMinutes: before is int && beforeChoices.contains(before)
          ? before
          : 15,
      beforeCountdown: json['beforeCountdown'] != false,
      // Older settings did not record how the place was chosen. Preserve the
      // saved place until the person explicitly chooses device location again.
      automaticLocation: json['automaticLocation'] == true,
      offsets: {
        if (offsets is Map<String, Object?>)
          for (final prayer in DailyPrayer.values)
            if (offsets[prayer.name] case final int minutes
                when minutes != 0 && minutes.abs() <= PrayerTuning.maxOffset)
              prayer: minutes,
      },
      daylight: DaylightSaving.parse(json['daylight']),
      elevation:
          elevation is int &&
              elevation >= 0 &&
              elevation <= PrayerTuning.maxElevation
          ? elevation
          : null,
      hijriShift: hijriShift is int && hijriShift.abs() <= maxHijriShift
          ? hijriShift
          : 0,
      beforeSound: json['beforeSound'] != false,
      iqamaReminder: json['iqama'] == true,
      iqamaSound: json['iqamaSound'] != false,
      // On unless the person turned it off: settings saved before it existed
      // have no word on it.
      hadithReminder: json['hadith'] != false,
      iqamaOff: {
        if (json['iqamaOff'] case final List<Object?> off)
          for (final name in off)
            for (final prayer in DailyPrayer.values)
              if (prayer.name == name) prayer,
      },
      iqamaMinutes: {
        if (iqama is Map<String, Object?>)
          for (final prayer in DailyPrayer.values)
            if (iqama[prayer.name] case final int minutes
                when minutes >= minIqama &&
                    minutes <= maxIqama &&
                    minutes != defaultIqamaMinutes[prayer])
              prayer: minutes,
      },
      alerts: {
        if (alerts is List<Object?>)
          for (final name in alerts)
            for (final prayer in DailyPrayer.values)
              if (prayer.name == name) prayer,
      },
    );
  }

  /// The delay saved in [after]. A setting saved with `afterManual` says
  /// whether the person chose it; one saved before it did not, and 30 was then
  /// the default every setting carried, so 30 is taken as never chosen (it
  /// follows the smart default) and any other valid delay as the person's own.
  static int? _readAfter(Object? after, Object? manual) {
    if (after is! int || !choices.contains(after)) return null;
    if (manual is bool) return manual ? after : null;
    return after == legacyAfterMinutes ? null : after;
  }

  /// The most days the Hijri date may be moved, either way.
  static const int maxHijriShift = 2;

  /// The fewest and most minutes after the adhan the iqama may be put.
  static const int minIqama = 5;

  /// The most minutes after the adhan the iqama may be put.
  static const int maxIqama = 60;

  /// How long after the adhan the iqama comes, until the person says: the
  /// usual gap in mosques, longer at Fajr and shorter at Maghrib. It is counted
  /// from the prayer's time, when the adhan is called, never from the end of
  /// the adhan's recording, so a long adhan does not move it.
  static const Map<DailyPrayer, int> defaultIqamaMinutes = {
    DailyPrayer.fajr: 20,
    DailyPrayer.dhuhr: 15,
    DailyPrayer.asr: 15,
    DailyPrayer.maghrib: 10,
    DailyPrayer.isha: 15,
  };

  /// What every setting carried before the delay could follow the iqama and
  /// the prayer (D-126): saved as 30, it is taken as never chosen.
  static const int legacyAfterMinutes = 30;

  /// Minutes after the prayer time an adhkar reminder may be put by hand.
  static const List<int> choices = [10, 15, 20, 30, 45, 60];

  /// Minutes before the prayer time its reminder may come.
  static const List<int> beforeChoices = [5, 10, 15, 20, 30, 45];

  /// Whether the after-prayer adhkar reminder is on.
  final bool adhkarReminder;

  /// The method the person chose, or null to follow the place.
  final PrayerMethod? method;

  /// Minutes after each prayer's adhan the person chose for the adhkar
  /// reminder, or null (never chosen): it then comes after the iqama and the
  /// prayer, as [AfterPrayerAdhkarTiming] estimates.
  final int? afterMinutes;

  /// Minutes after [prayer]'s adhan on [day] the adhkar reminder comes by the
  /// estimate (the iqama as set in the app, else the usual gap, plus the length
  /// of the prayer), or the person's own [afterMinutes]. Not clamped before the
  /// next prayer; see [PrayerAlertPlan.compute].
  int afterMinutesFor(DailyPrayer prayer, DateTime day) =>
      afterMinutes ??
      AfterPrayerAdhkarTiming.estimate(
        prayer,
        iqamaDelay: iqamaFor(prayer) ? iqamaAfter(prayer) : null,
        isFriday: prayer.isJumuahOn(day),
      ).inMinutes;

  /// The prayers that alert at their time.
  final Set<DailyPrayer> alerts;

  /// Whether a reminder comes a while before each prayer that alerts:
  /// "اقتربت صلاة الظهر".
  final bool beforeReminder;

  /// Minutes before the prayer time for that reminder.
  final int beforeMinutes;

  /// Whether that reminder counts down to the adhan, to the second, and
  /// stays until it, with a button to take it away (Android).
  final bool beforeCountdown;

  /// Whether a previously granted device location may refresh the place.
  final bool automaticLocation;

  /// Whether the reminder before a prayer makes its sound.
  final bool beforeSound;

  /// Whether a notice comes when the iqama does, for each of the five prayers:
  /// «قد قامت الصلاة».
  final bool iqamaReminder;

  /// The minutes after the adhan the person chose for a prayer's iqama; a
  /// prayer not here keeps its [defaultIqamaMinutes].
  final Map<DailyPrayer, int> iqamaMinutes;

  /// Whether the iqama's notice makes its sound.
  final bool iqamaSound;

  /// The prayers whose iqama the person turned off; the others keep theirs
  /// while [iqamaReminder] is on.
  final Set<DailyPrayer> iqamaOff;

  /// Whether a hadith about the prayer comes, in a notice of its own, for each
  /// prayer that alerts (`docs/PRAYER_HADITH_SOURCES.md`).
  final bool hadithReminder;

  /// Whether [prayer]'s iqama has its notice and its count in the app.
  bool iqamaFor(DailyPrayer prayer) =>
      iqamaReminder && !iqamaOff.contains(prayer);

  /// Whether [prayer] on [day] has its iqama's notice: as [iqamaFor], except
  /// the Friday prayer, whose adhan the sermon follows, not an iqama.
  bool iqamaOn(DailyPrayer prayer, DateTime day) =>
      iqamaFor(prayer) && !prayer.isJumuahOn(day);

  /// Minutes after [prayer]'s adhan the iqama comes.
  int iqamaAfter(DailyPrayer prayer) =>
      iqamaMinutes[prayer] ?? defaultIqamaMinutes[prayer]!;

  /// Minutes the person added to a prayer's time, up to
  /// [PrayerTuning.maxOffset] either way; a prayer not here is not moved.
  final Map<DailyPrayer, int> offsets;

  /// What the person says about summer time.
  final DaylightSaving daylight;

  /// Metres above sea level the person typed, or null to use what the phone's
  /// GPS read for the place.
  final int? elevation;

  /// Days the person moved the Hijri date, because the calendar's tables can
  /// differ from the moon sighting where they are: -2 to 2.
  final int hijriShift;

  /// The height used at [place]: the person's own, else the GPS's, else sea
  /// level.
  int elevationAt(PrayerPlace place) =>
      (elevation ?? place.altitude?.round() ?? 0).clamp(
        0,
        PrayerTuning.maxElevation,
      );

  /// How the times at [place] are moved from the calculation.
  PrayerTuning tuningAt(PrayerPlace place) => PrayerTuning(
    offsets: offsets,
    daylight: daylight,
    elevation: elevationAt(place),
  );

  /// Whether anything needs the prayer times scheduled.
  bool get needsSchedule =>
      adhkarReminder || iqamaReminder || alerts.isNotEmpty;

  /// A copy with the given changes. [automaticMethod] clears [method].
  PrayerSettings copyWith({
    bool? adhkarReminder,
    PrayerMethod? method,
    bool automaticMethod = false,
    int? afterMinutes,
    bool automaticAfter = false,
    Set<DailyPrayer>? alerts,
    bool? beforeReminder,
    int? beforeMinutes,
    bool? beforeCountdown,
    bool? automaticLocation,
    Map<DailyPrayer, int>? offsets,
    DaylightSaving? daylight,
    int? elevation,
    bool automaticElevation = false,
    int? hijriShift,
    bool? beforeSound,
    bool? iqamaReminder,
    Map<DailyPrayer, int>? iqamaMinutes,
    bool? iqamaSound,
    Set<DailyPrayer>? iqamaOff,
    bool? hadithReminder,
  }) => PrayerSettings(
    adhkarReminder: adhkarReminder ?? this.adhkarReminder,
    method: automaticMethod ? null : (method ?? this.method),
    afterMinutes: automaticAfter ? null : (afterMinutes ?? this.afterMinutes),
    alerts: alerts ?? this.alerts,
    beforeReminder: beforeReminder ?? this.beforeReminder,
    beforeMinutes: beforeMinutes ?? this.beforeMinutes,
    beforeCountdown: beforeCountdown ?? this.beforeCountdown,
    automaticLocation: automaticLocation ?? this.automaticLocation,
    offsets: offsets ?? this.offsets,
    daylight: daylight ?? this.daylight,
    elevation: automaticElevation ? null : (elevation ?? this.elevation),
    hijriShift: hijriShift ?? this.hijriShift,
    beforeSound: beforeSound ?? this.beforeSound,
    iqamaReminder: iqamaReminder ?? this.iqamaReminder,
    iqamaMinutes: iqamaMinutes ?? this.iqamaMinutes,
    iqamaSound: iqamaSound ?? this.iqamaSound,
    iqamaOff: iqamaOff ?? this.iqamaOff,
    hadithReminder: hadithReminder ?? this.hadithReminder,
  );

  /// Compact form for storage.
  Map<String, Object?> toJson() => {
    'on': adhkarReminder,
    'method': method?.name,
    'after': ?afterMinutes,
    'afterManual': afterMinutes != null,
    'alerts': [for (final prayer in alerts) prayer.name],
    'beforeOn': beforeReminder,
    'before': beforeMinutes,
    'beforeCountdown': beforeCountdown,
    'automaticLocation': automaticLocation,
    'offsets': {
      for (final MapEntry(:key, :value) in offsets.entries)
        if (value != 0) key.name: value,
    },
    'daylight': daylight.name,
    'elevation': ?elevation,
    'hijriShift': hijriShift,
    'beforeSound': beforeSound,
    'iqama': iqamaReminder,
    'iqamaSound': iqamaSound,
    'hadith': hadithReminder,
    'iqamaOff': [for (final prayer in iqamaOff) prayer.name],
    'iqamaMinutes': {
      for (final MapEntry(:key, :value) in iqamaMinutes.entries)
        key.name: value,
    },
  };
}

/// Why a notification is scheduled.
enum PrayerAlertKind {
  /// At the prayer time.
  atTime,

  /// A while after the prayer, to read the adhkar.
  afterPrayer,

  /// A while before the prayer, so the person can get ready.
  beforePrayer,

  /// When the iqama comes, a set time after the adhan.
  iqama,

  /// At sunrise, when Fajr's time ends: birdsong. Its prayer is Fajr.
  sunrise,

  /// A hadith about the prayer, a while before it (wudu, setting out, the
  /// call to prayer).
  hadithBefore,

  /// A hadith about the prayer, a while after it.
  hadithAfter;

  /// Whether this is one of the two hadith notices.
  bool get isHadith => this == hadithBefore || this == hadithAfter;
}

/// One notification to schedule.
@immutable
class PrayerAlert {
  /// Creates an alert.
  const PrayerAlert({
    required this.id,
    required this.kind,
    required this.prayer,
    required this.at,
    required this.key,
    required this.day,
  });

  /// The day of the prayer it belongs to, at midnight: Isha's alerts after
  /// midnight belong to the day before.
  final DateTime day;

  /// Stable notification id.
  final int id;

  /// Names this alert for its prayer on its day, whatever its time:
  /// `iqama:maghrib:2026-12-01`. Unlike [id], which counts days from the day
  /// the plan was made, it stays the same from plan to plan, so the platform
  /// shows each alert once: a twin of its alarm, or a plan made after it came
  /// with its time moved later, does not show it again.
  final String key;

  /// Why it is scheduled.
  final PrayerAlertKind kind;

  /// The prayer it belongs to.
  final DailyPrayer prayer;

  /// When to show it, in local time.
  final DateTime at;
}

/// Works out the notifications for the coming days.
abstract final class PrayerAlertPlan {
  /// First id of the after-prayer adhkar reminders.
  static const int firstAfterId = 7000000;

  /// First id of the alerts at the prayer time.
  static const int firstAtTimeId = 7001000;

  /// First id of the reminders before the prayer time.
  static const int firstBeforeId = 7002000;

  /// First id of the notices at the iqama. The fasting reminders' ids end below
  /// it.
  static const int firstIqamaId = 7004000;

  /// First id of the notices at sunrise: after the prayer alarms' rings
  /// (`PrayerAlarmPlan.firstId`).
  static const int firstSunriseId = 7006000;

  /// First id of the hadith notices: after the sunrise notices'. One a prayer a
  /// day, so they take the same slots as the kinds above.
  static const int firstHadithId = 7007000;

  /// The id of the notice that says the plan ends and the app is to be
  /// opened, where the phone keeps few notifications (see [within]).
  static const int renewId = firstAtTimeId + 999;

  /// The most days a plan covers. Each day takes one id of each kind per
  /// prayer, and so does the day before the plan's first (see [compute]), so
  /// ids stay below the next kind's first.
  static const int maxDays = 31;

  static int get _perDay => DailyPrayer.values.length;

  /// How many ids of a kind a plan may take.
  static int get _ids => (maxDays + 1) * _perDay;

  /// Whether [id] belongs to a prayer plan, of any kind.
  static bool owns(int id) =>
      (id >= firstAfterId && id < firstAfterId + _ids) ||
      (id >= firstAtTimeId && id < firstAtTimeId + _ids) ||
      (id >= firstBeforeId && id < firstBeforeId + _ids) ||
      (id >= firstIqamaId && id < firstIqamaId + _ids) ||
      (id >= firstSunriseId && id <= firstSunriseId + maxDays) ||
      (id >= firstHadithId && id < firstHadithId + _ids) ||
      id == renewId;

  /// The most of [alerts] (by time) that [limit] notifications hold, the
  /// alerts at the prayer times first: the iPhone keeps 64 notifications, and
  /// taken by time the reminders before, the iqama and the adhkar would use
  /// them up in two or three days, leaving the prayer times after them
  /// silent. So the prayer times come for the whole plan, and the others for
  /// the nearest days the rest holds.
  ///
  /// The hadith notices come last, and the one place where a kind gives way
  /// to another is here: when the rest is too many, the hadith are kept room
  /// for at most [hadithShare] of [limit] (an eighth: the nearest ones),
  /// taken from the furthest of the other reminders, which the next plan
  /// hands over again. Without the room a full plan would never hold one, and
  /// with more the hadith would push the reminders of the near days out.
  static List<PrayerAlert> within(List<PrayerAlert> alerts, int limit) {
    if (alerts.length <= limit) return alerts;
    bool atTime(PrayerAlert alert) => alert.kind == PrayerAlertKind.atTime;
    final kept = alerts.where(atTime).take(limit).toList();
    final hadith = alerts.where((alert) => alert.kind.isHadith).toList();
    final others = alerts
        .where((alert) => !atTime(alert) && !alert.kind.isHadith)
        .toList();
    final room = limit - kept.length;
    final reserved = hadith.length < hadithShare(limit)
        ? hadith.length
        : hadithShare(limit);
    kept.addAll(others.take(room - reserved));
    kept.addAll(hadith.take(limit - kept.length));
    return kept..sort((a, b) => a.at.compareTo(b.at));
  }

  /// How many of [limit] notifications the hadith notices are kept room for
  /// when the rest are too many to hold: an eighth, which on iOS (47 after
  /// the notice to open the app) is five, a day's.
  static int hadithShare(int limit) => limit ~/ 8;

  /// The adhan that follows [prayer]'s on [date]: the next prayer's, or
  /// tomorrow's Fajr after Isha.
  static DateTime _nextAdhan({
    required DailyPrayer prayer,
    required DateTime date,
    required PrayerDay times,
    required PrayerPlace place,
    required PrayerMethod method,
    required PrayerTuning tuning,
  }) {
    final index = prayer.index + 1;
    if (index < DailyPrayer.values.length) {
      return times.of(DailyPrayer.values[index]);
    }
    final tomorrow = DateTime(date.year, date.month, date.day + 1);
    return PrayerDay.compute(place, method, tomorrow, tuning: tuning).fajr;
  }

  /// When the adhkar reminder of [prayer] on [date] comes: the person's own
  /// delay from the adhan, else the estimate of the iqama and the prayer
  /// (`AfterPrayerAdhkarTiming`) held back before the next prayer's adhan.
  static DateTime _afterAt({
    required PrayerSettings settings,
    required DailyPrayer prayer,
    required DateTime date,
    required PrayerDay times,
    required PrayerPlace place,
    required PrayerMethod method,
    required PrayerTuning tuning,
  }) {
    final adhan = times.of(prayer);
    final chosen = settings.afterMinutes;
    if (chosen != null) return adhan.add(Duration(minutes: chosen));
    final next = _nextAdhan(
      prayer: prayer,
      date: date,
      times: times,
      place: place,
      method: method,
      tuning: tuning,
    );
    final iqama = settings.iqamaFor(prayer)
        ? settings.iqamaAfter(prayer)
        : null;
    return AfterPrayerAdhkarTiming.at(
      prayer,
      adhan: adhan,
      nextAdhan: next,
      iqamaDelay: iqama,
      isFriday: prayer.isJumuahOn(date),
    );
  }

  /// The least minutes a hadith notice keeps from any other notice.
  static const int hadithGap = 8;

  /// Minutes before the adhan a hadith notice is tried at, the first that
  /// keeps [hadithGap] from the others: far enough ahead of the reminder
  /// before the prayer (5 to 45 minutes) to be read, and not yet the
  /// reminder's own time.
  static const List<int> hadithBeforeMinutes = [30, 25, 35, 40, 20, 45];

  /// Minutes after the time the prayer ends (the adhkar reminder's, whether
  /// it is on or not) a hadith notice is tried at.
  static const List<int> hadithAfterMinutes = [8, 16, 24, 32];

  /// The last a hadith notice after a prayer may come: this long before the
  /// next adhan.
  static const Duration hadithBeforeNext = Duration(minutes: 25);

  /// Where the hadith notices of [pending] go among the other notices, whose
  /// times are [occupied] (all of them, past ones too, so a plan made later
  /// puts a notice where an earlier one did). A hadith notice never lands
  /// within [hadithGap] minutes of another, of any prayer; one that finds no
  /// such moment is not made. Those before [now] are left out.
  static List<PrayerAlert> _hadithAlerts(
    List<_HadithWish> pending,
    List<DateTime> occupied,
    DateTime now,
  ) {
    pending.sort((a, b) => a.base.compareTo(b.base));
    final placed = <PrayerAlert>[];
    for (final wish in pending) {
      final before = wish.kind == PrayerAlertKind.hadithBefore;
      final candidates = before
          ? [
              for (final minutes in hadithBeforeMinutes)
                wish.base.subtract(Duration(minutes: minutes)),
            ]
          : [
              for (final minutes in hadithAfterMinutes)
                wish.base.add(Duration(minutes: minutes)),
            ];
      for (final at in candidates) {
        final late = wish.limit != null && at.isAfter(wish.limit!);
        final clear = occupied.every(
          (other) => other.difference(at).inMinutes.abs() >= hadithGap,
        );
        if (late || !clear) continue;
        occupied.add(at);
        if (at.isAfter(now)) {
          placed.add(
            PrayerAlert(
              id: firstHadithId + wish.slot,
              kind: wish.kind,
              prayer: wish.prayer,
              key: '${wish.kind.name}:${wish.prayer.name}:${wish.dateKey}',
              day: wish.date,
              at: at,
            ),
          );
        }
        break;
      }
    }
    return placed;
  }

  /// The notifications after [now] at [place], by time, for [days] days.
  /// With [sunrise], a notice at each sunrise too, while Fajr's alert is on.
  static List<PrayerAlert> compute({
    required PrayerPlace place,
    required PrayerSettings settings,
    required DateTime now,
    int days = 7,
    bool sunrise = false,
    HadithMomentOf? hadith,
  }) {
    assert(days >= 1 && days <= maxDays);
    final method = settings.method ?? PrayerMethod.forPlace(place);
    final tuning = settings.tuningAt(place);
    final alerts = <PrayerAlert>[];
    // The times of every notice but the hadith's, past ones too, and the
    // hadith notices still to place among them.
    final occupied = <DateTime>[];
    final wishes = <_HadithWish>[];
    // Yesterday's prayers are looked at too: Isha far north in summer, or
    // its iqama and adhkar, may come after midnight, and a plan made then
    // would drop them.
    for (var day = -1; day < days; day++) {
      final date = DateTime(now.year, now.month, now.day + day);
      final times = PrayerDay.compute(place, method, date, tuning: tuning);
      final dateKey =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';
      final sunriseOn = sunrise && settings.alerts.contains(DailyPrayer.fajr);
      if (sunriseOn) occupied.add(times.sunrise);
      if (sunriseOn && times.sunrise.isAfter(now)) {
        alerts.add(
          PrayerAlert(
            id: firstSunriseId + (day < 0 ? maxDays : day),
            kind: PrayerAlertKind.sunrise,
            prayer: DailyPrayer.fajr,
            key: '${PrayerAlertKind.sunrise.name}:$dateKey',
            day: date,
            at: times.sunrise,
          ),
        );
      }
      for (final prayer in DailyPrayer.values) {
        // Yesterday's take the ids after the month's, so the others keep
        // theirs.
        final slot = (day < 0 ? maxDays : day) * _perDay + prayer.index;
        String key(PrayerAlertKind kind) =>
            '${kind.name}:${prayer.name}:$dateKey';
        final start = times.of(prayer);
        final alerting = settings.alerts.contains(prayer);
        final before = start.subtract(
          Duration(minutes: settings.beforeMinutes),
        );
        if (alerting && settings.beforeReminder) occupied.add(before);
        if (alerting) occupied.add(start);
        if (alerting && settings.beforeReminder && before.isAfter(now)) {
          alerts.add(
            PrayerAlert(
              id: firstBeforeId + slot,
              kind: PrayerAlertKind.beforePrayer,
              prayer: prayer,
              key: key(PrayerAlertKind.beforePrayer),
              day: date,
              at: before,
            ),
          );
        }
        if (alerting && start.isAfter(now)) {
          alerts.add(
            PrayerAlert(
              id: firstAtTimeId + slot,
              kind: PrayerAlertKind.atTime,
              prayer: prayer,
              key: key(PrayerAlertKind.atTime),
              day: date,
              at: start,
            ),
          );
        }
        final iqama = start.add(Duration(minutes: settings.iqamaAfter(prayer)));
        if (settings.iqamaOn(prayer, date)) occupied.add(iqama);
        if (settings.iqamaOn(prayer, date) && iqama.isAfter(now)) {
          alerts.add(
            PrayerAlert(
              id: firstIqamaId + slot,
              kind: PrayerAlertKind.iqama,
              prayer: prayer,
              key: key(PrayerAlertKind.iqama),
              day: date,
              at: iqama,
            ),
          );
        }
        final after = settings.adhkarReminder
            ? _afterAt(
                settings: settings,
                prayer: prayer,
                date: date,
                times: times,
                place: place,
                method: method,
                tuning: tuning,
              )
            : start;
        if (settings.adhkarReminder) occupied.add(after);
        if (settings.adhkarReminder && after.isAfter(now)) {
          alerts.add(
            PrayerAlert(
              id: firstAfterId + slot,
              kind: PrayerAlertKind.afterPrayer,
              prayer: prayer,
              key: key(PrayerAlertKind.afterPrayer),
              day: date,
              at: after,
            ),
          );
        }
        // A hadith comes with a prayer that alerts, when the person wants
        // them and the list has one for the day. Where it goes is settled
        // once every other notice is known.
        final moment = alerting && settings.hadithReminder
            ? hadith?.call(prayer, date)
            : null;
        if (moment != null) {
          final before = moment == PrayerAlertKind.hadithBefore;
          final next = _nextAdhan(
            prayer: prayer,
            date: date,
            times: times,
            place: place,
            method: method,
            tuning: tuning,
          );
          wishes.add(
            _HadithWish(
              kind: moment,
              prayer: prayer,
              date: date,
              dateKey: dateKey,
              slot: slot,
              base: before
                  ? start
                  : _afterAt(
                      settings: settings,
                      prayer: prayer,
                      date: date,
                      times: times,
                      place: place,
                      method: method,
                      tuning: tuning,
                    ),
              limit: before ? null : next.subtract(hadithBeforeNext),
            ),
          );
        }
      }
    }
    alerts.addAll(_hadithAlerts(wishes, occupied, now));
    alerts.sort((a, b) => a.at.compareTo(b.at));
    return alerts;
  }
}

/// Which hadith notice, if any, [prayer] on [day] has: before the prayer, after
/// it, or none. The caller chooses the hadith, from the date.
typedef HadithMomentOf = PrayerAlertKind? Function(
  DailyPrayer prayer,
  DateTime day,
);

/// A hadith notice that is wanted and not yet placed.
class _HadithWish {
  const _HadithWish({
    required this.kind,
    required this.prayer,
    required this.date,
    required this.dateKey,
    required this.slot,
    required this.base,
    required this.limit,
  });

  final PrayerAlertKind kind;
  final DailyPrayer prayer;
  final DateTime date;
  final String dateKey;
  final int slot;

  /// The adhan (before) or the time the prayer ends (after).
  final DateTime base;

  /// The last moment it may come, or null.
  final DateTime? limit;
}

/// The iqama being waited for: a prayer's adhan has been called and its iqama
/// has not come yet.
@immutable
class IqamaWait {
  /// Creates the wait.
  const IqamaWait({
    required this.prayer,
    required this.adhan,
    required this.at,
  });

  /// The prayer.
  final DailyPrayer prayer;

  /// When its adhan was called.
  final DateTime adhan;

  /// When its iqama comes.
  final DateTime at;

  // Compared by value, so working it out again as the clock ticks rebuilds
  // nothing until the wait changes.
  @override
  bool operator ==(Object other) =>
      other is IqamaWait &&
      other.prayer == prayer &&
      other.adhan == adhan &&
      other.at == at;

  @override
  int get hashCode => Object.hash(prayer, adhan, at);
}

/// Which iqama, if any, is being waited for at a moment.
abstract final class IqamaClock {
  /// The iqama [now] falls before, with its adhan already called, at [place]:
  /// null when the iqama's notice is off, or when no prayer is between its
  /// adhan and its iqama. The window of yesterday's Isha is looked at too, for
  /// one that ends after midnight.
  static IqamaWait? waiting({
    required PrayerPlace place,
    required PrayerMethod method,
    required PrayerSettings settings,
    required DateTime now,
  }) {
    if (!settings.iqamaReminder) return null;
    final tuning = settings.tuningAt(place);
    for (final offset in const [-1, 0]) {
      final date = DateTime(now.year, now.month, now.day + offset);
      final times = PrayerDay.compute(place, method, date, tuning: tuning);
      for (final prayer in DailyPrayer.values) {
        if (!settings.iqamaOn(prayer, date)) continue;
        final adhan = times.of(prayer);
        final at = adhan.add(Duration(minutes: settings.iqamaAfter(prayer)));
        if (!now.isBefore(adhan) && now.isBefore(at)) {
          return IqamaWait(prayer: prayer, adhan: adhan, at: at);
        }
      }
    }
    return null;
  }
}
