import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:shared_preferences/shared_preferences.dart';

import '../diagnostics/app_logger.dart';
import 'notice_plan.dart';
import 'reminder_scheduler.dart';

/// Where the plan is kept between runs of the app.
abstract interface class NoticeStore {
  /// What was last written, or null.
  Future<String?> read();

  /// Keeps [value].
  Future<void> write(String value);
}

/// [NoticeStore] in the app's preferences.
class PreferencesNoticeStore implements NoticeStore {
  /// Creates the store.
  PreferencesNoticeStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  /// The key the plan is kept under.
  static const String key = 'notifications.plan.v1';

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read() => _preferences.getString(key);

  @override
  Future<void> write(String value) => _preferences.setString(key, value);
}

/// The one planner every scheduled notification of the app goes through.
///
/// Features ask it, as they would the phone, to show a notification at a time
/// or every day; it keeps everything asked for (the *wanted* list, saved), and
/// gives the phone only the best [budget] of it by [NoticePlan.select]: iOS
/// keeps 64 pending notifications and drops the rest silently, so what comes
/// first and matters most is kept, and nothing is lost: what did not fit
/// stays wanted and is handed over by a later [replan] once earlier
/// notifications have fired (the app starting or coming back, the background
/// task, a changed clock or time zone, any settings change that plans again).
///
/// - A one-time notification whose time has passed is dropped, never planned
///   again: no old re-fires after a re-plan, a restart or a restore.
/// - Each entry keeps its id; a change replaces the phone's copy by that id
///   and an unchanged one is not touched.
/// - What is saved: the wanted list, what the phone was given (by id and
///   stamp), when the plan ends and the offset from UTC it was made in, so a
///   killed app, a restarted phone or a moved clock loses and doubles nothing.
///
/// [renewalIds] are the notices that tell the person to open the app because
/// the plan ends (iOS plans no further by itself); one slot is kept for each,
/// and while some notifications are held back it comes right after the last
/// one the phone was given.
class PlannedReminderScheduler implements ReminderScheduler {
  /// Plans over [inner], keeping its state in [store].
  PlannedReminderScheduler({
    required this._inner,
    required this._store,
    required this._budget,
    this._renewalIds = const {},
    this._now = DateTime.now,
  });

  /// The planner of this phone over [inner]: the platform's budget, the plan
  /// kept in the app's preferences.
  factory PlannedReminderScheduler.forDevice(
    ReminderScheduler inner, {
    Set<int> renewalIds = const {},
  }) => PlannedReminderScheduler(
    inner: inner,
    store: PreferencesNoticeStore(),
    budget: NoticeBudget.forPlatform(defaultTargetPlatform),
    renewalIds: renewalIds,
  );

  final ReminderScheduler _inner;
  final NoticeStore _store;
  final NoticeBudget _budget;
  final Set<int> _renewalIds;
  final DateTime Function() _now;

  /// Everything wanted, by id.
  final Map<int, NoticeEntry> _wanted = {};

  /// What the phone holds, by id: the stamp of the entry it was given.
  final Map<int, String> _held = {};

  /// The offset from UTC the plan was made in, in minutes.
  int? _offset;

  /// The time the last notification given to the phone is due, or null when
  /// everything wanted fits.
  DateTime? _plannedUntil;

  bool _loaded = false;
  Future<void> _turn = Future.value();
  Future<void> _write = Future.value();

  /// When the phone's last notification is due, or null when every wanted
  /// one is planned.
  DateTime? get plannedUntil => _plannedUntil;

  /// The ids wanted and the ids the phone holds, for diagnostics and tests.
  ({Set<int> wanted, Set<int> held}) get state =>
      (wanted: _wanted.keys.toSet(), held: _held.keys.toSet());

  @override
  String? get launchPayload => _inner.launchPayload;

  @override
  Stream<String> get taps => _inner.taps;

  @override
  Future<bool> requestPermission() => _inner.requestPermission();

  @override
  Future<bool> isAllowed() => _inner.isAllowed();

  @override
  Future<bool> canScheduleExact() => _inner.canScheduleExact();

  @override
  Future<bool> requestExact() => _inner.requestExact();

  @override
  Future<void> schedule({
    required int id,
    required int minutes,
    required String title,
    required String body,
    required String channelName,
    required String payload,
    int? weekday,
    int? dayOfMonth,
    ReminderChannel channel = ReminderChannel.adhkar,
    String? settingsLabel,
    String? voice,
  }) => _want(
    NoticeEntry.repeating(
      id: id,
      minutes: minutes,
      weekday: weekday,
      dayOfMonth: dayOfMonth,
      title: title,
      body: body,
      channel: channel,
      channelName: channelName,
      payload: payload,
      settingsLabel: settingsLabel,
      voice: voice,
    ),
  );

  @override
  Future<void> scheduleOnce({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required ReminderChannel channel,
    required String channelName,
    required String payload,
    bool exact = false,
    String? iosSound,
    bool silent = false,
    String? settingsLabel,
    String? voice,
  }) => _want(
    NoticeEntry.once(
      id: id,
      at: at,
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
    ),
  );

  @override
  Future<void> cancel(int id) => _exclusive(() async {
    await _ensureLoaded();
    _wanted.remove(id);
    _held.remove(id);
    await _inner.cancel(id);
    _save();
  });

  /// What the phone holds and what is wanted but held back, so a feature
  /// planning again finds, and clears, its own old ids of either kind.
  @override
  Future<Set<int>> pendingIds() => _exclusive(() async {
    await _ensureLoaded();
    return {...await _inner.pendingIds(), ..._wanted.keys};
  });

  /// Plans again from the saved wanted list, with nothing new asked: when
  /// the app starts or comes back, in the background task, after a boot or a
  /// change of time, date or time zone. Hands the phone what fits now that
  /// earlier notifications have fired, takes back what no longer should be
  /// there, and saves the plan.
  Future<void> replan() => _exclusive(() async {
    // What another run (the background task) saved while this one slept.
    await _write;
    _loaded = false;
    await _ensureLoaded();
    final now = _now();
    _prune(now);
    final zone = now.timeZoneOffset.inMinutes;
    if (_offset != null && _offset != zone) {
      // The phone keeps a repeating notification at the hour of the zone it
      // was given in: give it again.
      for (final entry in _wanted.values.where((entry) => entry.repeats)) {
        _held.remove(entry.id);
      }
    }
    _offset = zone;
    final pending = await _inner.pendingIds();
    // Lost from the phone (a restore, a cleared list): hand it over again.
    _held.removeWhere((id, _) => !pending.contains(id));
    await _apply(now, handOver: true);
    await _flush();
  });

  /// Hands the phone everything wanted again: the system dropped its alarms
  /// (a force stop), while the plugin still lists them as pending.
  Future<void> restore() => _exclusive(() async {
    await _ensureLoaded();
    final now = _now();
    _prune(now);
    _held.clear();
    await _apply(now, handOver: true);
    await _flush();
  });

  /// Waits until the saved plan is written.
  Future<void> flush() => _exclusive(_flush);

  Future<void> _flush() async {
    _save();
    await _write;
  }

  Future<void> _want(NoticeEntry entry) => _exclusive(() async {
    await _ensureLoaded();
    final now = _now();
    if (!entry.repeats && !entry.at!.isAfter(now)) {
      // Past: it has fired, or its time went by. Never planned again.
      _wanted.remove(entry.id);
      if (_held.remove(entry.id) != null) await _inner.cancel(entry.id);
      _save();
      return;
    }
    _wanted[entry.id] = entry;
    _offset ??= now.timeZoneOffset.inMinutes;
    await _apply(now, handOver: false, only: entry.id);
    _save();
  });

  /// Brings the phone's list in line with the wanted one: takes back what no
  /// longer belongs, and gives what is chosen. With [only], gives that entry
  /// alone and no other (a feature planning its own entries one by one must
  /// not make others jump the queue; [replan] hands the rest over).
  Future<void> _apply(DateTime now, {required bool handOver, int? only}) async {
    final wanted = _wanted.values.where(
      (entry) => !_renewalIds.contains(entry.id),
    );
    final room = _budget.limit - _renewalIds.length;
    final chosen = NoticePlan.select(wanted, now: now, budget: room);
    final chosenIds = {for (final entry in chosen) entry.id};
    for (final id in _held.keys.toList()) {
      if (_renewalIds.contains(id) || chosenIds.contains(id)) continue;
      _held.remove(id);
      await _inner.cancel(id);
    }
    for (final entry in chosen) {
      if (!handOver && entry.id != only) continue;
      await _give(entry);
    }
    final live = wanted.where((entry) => entry.nextAfter(now) != null);
    final heldBack = live.length > chosen.length;
    final lastOnce = chosen
        .where((entry) => !entry.repeats)
        .map((entry) => entry.at!)
        .fold<DateTime?>(
          null,
          (last, at) => last == null || at.isAfter(last) ? at : last,
        );
    _plannedUntil = heldBack ? lastOnce : null;
    for (final id in _renewalIds) {
      final entry = _wanted[id];
      if (entry == null) continue;
      final at = heldBack && lastOnce != null
          ? lastOnce.add(const Duration(minutes: 1))
          : entry.at!;
      if (at.isAfter(now)) {
        await _give(at == entry.at ? entry : entry.movedTo(at));
      }
    }
  }

  Future<void> _give(NoticeEntry entry) async {
    if (_held[entry.id] == entry.stamp) return;
    final at = entry.at;
    if (at == null) {
      await _inner.schedule(
        id: entry.id,
        minutes: entry.minutes!,
        weekday: entry.weekday,
        dayOfMonth: entry.dayOfMonth,
        title: entry.title,
        body: entry.body,
        channelName: entry.channelName,
        payload: entry.payload,
        channel: entry.channel,
        settingsLabel: entry.settingsLabel,
        voice: entry.voice,
      );
    } else {
      await _inner.scheduleOnce(
        id: entry.id,
        at: at,
        title: entry.title,
        body: entry.body,
        channel: entry.channel,
        channelName: entry.channelName,
        payload: entry.payload,
        exact: entry.exact,
        iosSound: entry.iosSound,
        silent: entry.silent,
        settingsLabel: entry.settingsLabel,
        voice: entry.voice,
      );
    }
    _held[entry.id] = entry.stamp;
  }

  /// Forgets what fired: one-time entries whose time has passed, wanted or
  /// held. The phone has shown them; they are never given again.
  void _prune(DateTime now) {
    _wanted.removeWhere(
      (_, entry) => !entry.repeats && !entry.at!.isAfter(now),
    );
    _held.removeWhere((id, _) => !_wanted.containsKey(id));
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    _wanted.clear();
    _held.clear();
    _plannedUntil = null;
    try {
      final text = await _store.read();
      if (text == null) return;
      final json = jsonDecode(text) as Map<String, Object?>;
      for (final item in json['wanted']! as List<Object?>) {
        final entry = NoticeEntry.fromJson(item! as Map<String, Object?>);
        _wanted[entry.id] = entry;
      }
      final held = json['held']! as Map<String, Object?>;
      for (final MapEntry(:key, :value) in held.entries) {
        _held[int.parse(key)] = value! as String;
      }
      _offset = json['offset'] as int?;
      final until = json['until'] as int?;
      _plannedUntil = until == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(until);
    } on Object catch (error) {
      // A plan that cannot be read is dropped: the features plan again.
      AppLogger.debug('Notification plan unreadable: ${error.runtimeType}');
      _wanted.clear();
      _held.clear();
    }
  }

  /// Writes the plan, one write at a time; the newest state wins.
  void _save() {
    final text = jsonEncode({
      'v': 1,
      'wanted': [for (final entry in _wanted.values) entry.toJson()],
      'held': {
        for (final MapEntry(:key, :value) in _held.entries) '$key': value,
      },
      'offset': _offset,
      'until': _plannedUntil?.millisecondsSinceEpoch,
    });
    _write = _write.then((_) async {
      try {
        await _store.write(text);
      } on Object catch (error) {
        AppLogger.debug('Notification plan not saved: ${error.runtimeType}');
      }
    });
  }

  /// Runs [action] after the ones before it: features plan from their own
  /// queues, and the list is changed by one at a time.
  Future<T> _exclusive<T>(Future<T> Function() action) {
    final result = _turn.then((_) => action());
    _turn = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
