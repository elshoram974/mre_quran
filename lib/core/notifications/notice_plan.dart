import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'reminder_scheduler.dart';

/// How much a notification matters when the phone's room for them runs out,
/// first (most important) to last. The order is the one the owner asked for:
/// what rings or calls to prayer comes before what only reminds.
enum NoticePriority {
  /// A prayer alarm the person set.
  alarm,

  /// The alert at a prayer time (the adhan).
  adhan,

  /// The reminder a while before a prayer.
  beforePrayer,

  /// The notice at the iqama.
  iqama,

  /// The adhkar reminders: morning, evening, sleep, after a prayer, weekly.
  adhkar,

  /// The reminders the person made.
  custom,

  /// The notice at sunrise.
  sunrise,

  /// The evening-before reminders of sunnah fasts.
  fasting;

  /// The priority of a notification in [channel].
  static NoticePriority of(ReminderChannel channel) => switch (channel) {
    ReminderChannel.alarm => alarm,
    ReminderChannel.prayer => adhan,
    ReminderChannel.iqama => iqama,
    ReminderChannel.adhkar => adhkar,
    ReminderChannel.custom => custom,
    ReminderChannel.sunrise => sunrise,
    ReminderChannel.fasting || ReminderChannel.occasions => fasting,
    _ => beforePrayer,
  };
}

/// One notification the app wants: when, what it says and how it comes, all
/// that is needed to hand it to the phone later, even from a new process.
@immutable
class NoticeEntry {
  /// A notification shown once at [at].
  // A DateTime is never constant.
  // ignore: prefer_const_constructors_in_immutables
  NoticeEntry.once({
    required this.id,
    required DateTime this.at,
    required this.title,
    required this.body,
    required this.channel,
    required this.channelName,
    required this.payload,
    this.exact = false,
    this.iosSound,
    this.silent = false,
    this.settingsLabel,
    this.voice,
  }) : minutes = null,
       weekday = null,
       dayOfMonth = null;

  /// A notification that repeats: every day at [minutes] after midnight, or
  /// on a [weekday], or on a [dayOfMonth].
  const NoticeEntry.repeating({
    required this.id,
    required int this.minutes,
    required this.title,
    required this.body,
    required this.channel,
    required this.channelName,
    required this.payload,
    this.weekday,
    this.dayOfMonth,
    this.settingsLabel,
    this.voice,
  }) : at = null,
       exact = false,
       iosSound = null,
       silent = false;

  /// Reads an entry saved by [toJson].
  factory NoticeEntry.fromJson(Map<String, Object?> json) {
    final at = json['at'] as int?;
    final channel = ReminderChannel.values.byName(json['channel']! as String);
    if (at != null) {
      return NoticeEntry.once(
        id: json['id']! as int,
        at: DateTime.fromMillisecondsSinceEpoch(at),
        title: json['title']! as String,
        body: json['body']! as String,
        channel: channel,
        channelName: json['channelName']! as String,
        payload: json['payload']! as String,
        exact: json['exact'] == true,
        iosSound: json['iosSound'] as String?,
        silent: json['silent'] == true,
        settingsLabel: json['settingsLabel'] as String?,
        voice: json['voice'] as String?,
      );
    }
    return NoticeEntry.repeating(
      id: json['id']! as int,
      minutes: json['minutes']! as int,
      weekday: json['weekday'] as int?,
      dayOfMonth: json['dayOfMonth'] as int?,
      title: json['title']! as String,
      body: json['body']! as String,
      channel: channel,
      channelName: json['channelName']! as String,
      payload: json['payload']! as String,
      settingsLabel: json['settingsLabel'] as String?,
      voice: json['voice'] as String?,
    );
  }

  /// The id the phone knows it by; the same entry always has the same one,
  /// so planning again replaces it, never doubles it.
  final int id;

  /// When a one-time notification fires, or null for a repeating one.
  final DateTime? at;

  /// Minutes after midnight of a repeating one.
  final int? minutes;

  /// The weekday (1 Monday to 7 Sunday) of a weekly one.
  final int? weekday;

  /// The day of the month (1 to 28) of a monthly one.
  final int? dayOfMonth;

  /// The notice's title.
  final String title;

  /// The notice's text.
  final String body;

  /// The channel it comes in; its priority follows.
  final ReminderChannel channel;

  /// The channel's name in the person's language.
  final String channelName;

  /// What a tap opens.
  final String payload;

  /// Whether it must fire on the minute.
  final bool exact;

  /// The iOS sound it plays.
  final String? iosSound;

  /// Whether it makes no sound.
  final bool silent;

  /// The name of its settings button, if it has one.
  final String? settingsLabel;

  /// The phone's name for the sound of its own it plays (see
  /// `ReminderVoice.sound`), or null for its channel's.
  final String? voice;

  /// Whether it repeats.
  bool get repeats => at == null;

  /// How much it matters (see [NoticePriority]).
  NoticePriority get priority => NoticePriority.of(channel);

  /// When it next fires after [now]: its time, or for a repeating one the
  /// next day, weekday or month day that has its time.
  DateTime? nextAfter(DateTime now) {
    final once = at;
    if (once != null) return once.isAfter(now) ? once : null;
    final hour = minutes! ~/ 60;
    final minute = minutes! % 60;
    // A day at a time, on the calendar: the day the clocks change keeps the
    // time.
    for (var day = 0; day <= 62; day++) {
      final candidate = DateTime(
        now.year,
        now.month,
        now.day + day,
        hour,
        minute,
      );
      if (!candidate.isAfter(now)) continue;
      if (weekday != null && candidate.weekday != weekday) continue;
      if (dayOfMonth != null && candidate.day != dayOfMonth) continue;
      return candidate;
    }
    return null;
  }

  /// This entry as saved.
  Map<String, Object?> toJson() => {
    'id': id,
    'at': at?.millisecondsSinceEpoch,
    'minutes': minutes,
    'weekday': weekday,
    'dayOfMonth': dayOfMonth,
    'title': title,
    'body': body,
    'channel': channel.name,
    'channelName': channelName,
    'payload': payload,
    'exact': exact,
    'iosSound': iosSound,
    'silent': silent,
    'settingsLabel': settingsLabel,
    // Only when set, so what the phone holds already keeps its stamp.
    'voice': ?voice,
  };

  /// A short stamp of everything that makes the phone's copy different: the
  /// same stamp means the phone already holds this entry as it is.
  String get stamp {
    var hash = 0x811c9dc5;
    // The channel's id too: a notice the phone holds for a channel since
    // replaced would bring the old one back.
    for (final unit in jsonEncode({
      ...toJson(),
      'channelId': channel.id,
    }).codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash.toRadixString(36);
  }

  /// Copy with another firing time, for one-time entries.
  NoticeEntry movedTo(DateTime time) => NoticeEntry.once(
    id: id,
    at: time,
    title: title,
    body: body,
    channel: channel,
    channelName: channelName,
    payload: payload,
    exact: exact,
    iosSound: iosSound,
    silent: silent,
    settingsLabel: settingsLabel,
    voice: voice,
  );
}

/// How many notifications the phone may be asked to keep at once.
@immutable
class NoticeBudget {
  /// A budget of [limit] notifications.
  const NoticeBudget(this.limit);

  /// The budget on [platform]: iOS keeps at most 64 pending local
  /// notifications and drops the rest without a word; Android has no such
  /// small limit, so its budget only keeps the count sane (its alarms and
  /// the notification plugin's own list are rewritten on each change).
  factory NoticeBudget.forPlatform(TargetPlatform platform) =>
      platform == TargetPlatform.iOS ? iosBudget : androidBudget;

  /// What iOS allows.
  static const NoticeBudget iosBudget = NoticeBudget(64);

  /// What the app asks of Android.
  static const NoticeBudget androidBudget = NoticeBudget(300);

  /// The most pending notifications.
  final int limit;
}

/// Picks which of the wanted notifications the phone is given.
abstract final class NoticePlan {
  /// How far ahead everything counts alike (by priority, then time), so a
  /// low-priority notice due tomorrow morning is not pushed out by a
  /// high-priority one due in six days.
  static const Duration nearWindow = Duration(hours: 24);

  /// The entries of [wanted] to give the phone, at most [budget]: those due
  /// in the [nearWindow] first, then the rest, each by priority and then
  /// time. The occasions' come before all of them: there are only a handful,
  /// weeks apart, and held from the start they come by themselves, without the
  /// app having to run near their day (D-248). One that is past is never kept.
  /// The rest are not lost: they stay
  /// wanted, and a later plan, when earlier ones have fired, takes them.
  /// Returned soonest first.
  static List<NoticeEntry> select(
    Iterable<NoticeEntry> wanted, {
    required DateTime now,
    required int budget,
  }) {
    final due = <NoticeEntry, DateTime>{};
    for (final entry in wanted) {
      final next = entry.nextAfter(now);
      if (next != null) due[entry] = next;
    }
    int byPriority(NoticeEntry a, NoticeEntry b) {
      final byRank = a.priority.index.compareTo(b.priority.index);
      if (byRank != 0) return byRank;
      final byTime = due[a]!.compareTo(due[b]!);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    }

    final edge = now.add(nearWindow);
    // The reminders of one's own that repeat stay for good: past half the
    // budget they wait behind the prayers of the days to come.
    final own = [
      for (final entry in due.keys)
        if (entry.channel == ReminderChannel.custom && entry.at == null) entry,
    ]..sort(byPriority);
    final beyond = own.skip(budget ~/ 2).toSet();
    final reserved = [
      for (final entry in due.keys)
        if (entry.channel == ReminderChannel.occasions) entry,
    ]..sort(byPriority);
    final near = [
      for (final entry in due.keys)
        if (entry.channel != ReminderChannel.occasions &&
            !beyond.contains(entry) &&
            !due[entry]!.isAfter(edge))
          entry,
    ]..sort(byPriority);
    final far = [
      for (final entry in due.keys)
        if (entry.channel != ReminderChannel.occasions &&
            !beyond.contains(entry) &&
            due[entry]!.isAfter(edge))
          entry,
    ]..sort(byPriority);
    final kept = [...reserved, ...near, ...far, ...beyond].take(budget).toList()
      ..sort((a, b) {
        final byTime = due[a]!.compareTo(due[b]!);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    return kept;
  }
}
