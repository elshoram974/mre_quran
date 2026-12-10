import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/prayer_alarm.dart';

/// Stores the prayer alarms the person set, on the device only.
abstract interface class PrayerAlarmsRepository {
  /// Returns the saved alarms. Unreadable entries are skipped.
  Future<List<PrayerAlarm>> load();

  /// Replaces the saved alarms.
  Future<void> save(List<PrayerAlarm> alarms);

  /// Returns the choices every alarm shares.
  Future<PrayerAlarmOptions> loadOptions();

  /// Replaces the choices every alarm shares.
  Future<void> saveOptions(PrayerAlarmOptions options);

  /// The single rings the person dismissed in the app's own notice (iOS), by
  /// their key, with the moment each was to ring. Android keeps its own (see
  /// `PrayerAlarmPlatform.skipped`).
  Future<Map<String, DateTime>> loadSkipped();

  /// Replaces the dismissed rings.
  Future<void> saveSkipped(Map<String, DateTime> skipped);

  /// The «upcoming alarm» notifications handed to the phone, by ring key.
  Future<Map<String, UpcomingNotice>> loadNotices();

  /// Replaces the notifications handed to the phone.
  Future<void> saveNotices(Map<String, UpcomingNotice> notices);
}

/// An «upcoming alarm» notification handed to the phone: its id, and when it
/// comes.
typedef UpcomingNotice = ({int id, DateTime at});

/// SharedPreferences-backed [PrayerAlarmsRepository].
class LocalPrayerAlarmsRepository implements PrayerAlarmsRepository {
  /// Creates a repository over [preferences].
  LocalPrayerAlarmsRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const _key = 'prayer.alarms';
  static const _optionsKey = 'prayer.alarmOptions';
  static const _skippedKey = 'prayer.alarmSkipped';
  static const _noticesKey = 'prayer.alarmNotices';

  @override
  Future<List<PrayerAlarm>> load() async {
    final raw = await _preferences.getString(_key);
    if (raw == null) return const [];
    try {
      return parsePrayerAlarms(jsonDecode(raw));
    } on FormatException {
      return const [];
    }
  }

  @override
  Future<void> save(List<PrayerAlarm> alarms) => _preferences.setString(
    _key,
    jsonEncode([for (final alarm in alarms) alarm.toJson()]),
  );

  @override
  Future<PrayerAlarmOptions> loadOptions() async {
    final raw = await _preferences.getString(_optionsKey);
    if (raw == null) return const PrayerAlarmOptions();
    try {
      return PrayerAlarmOptions.fromJson(jsonDecode(raw));
    } on FormatException {
      return const PrayerAlarmOptions();
    }
  }

  @override
  Future<void> saveOptions(PrayerAlarmOptions options) =>
      _preferences.setString(_optionsKey, jsonEncode(options.toJson()));

  @override
  Future<Map<String, DateTime>> loadSkipped() async => {
    for (final MapEntry(:key, :value) in (await _map(_skippedKey)).entries)
      if (value is int) key: DateTime.fromMillisecondsSinceEpoch(value),
  };

  @override
  Future<void> saveSkipped(Map<String, DateTime> skipped) =>
      _preferences.setString(
        _skippedKey,
        jsonEncode({
          for (final MapEntry(:key, :value) in skipped.entries)
            key: value.millisecondsSinceEpoch,
        }),
      );

  @override
  Future<Map<String, UpcomingNotice>> loadNotices() async => {
    for (final MapEntry(:key, :value) in (await _map(_noticesKey)).entries)
      if (value case [final int id, final int at])
        key: (id: id, at: DateTime.fromMillisecondsSinceEpoch(at)),
  };

  @override
  Future<void> saveNotices(Map<String, UpcomingNotice> notices) =>
      _preferences.setString(
        _noticesKey,
        jsonEncode({
          for (final MapEntry(:key, :value) in notices.entries)
            key: [value.id, value.at.millisecondsSinceEpoch],
        }),
      );

  Future<Map<String, Object?>> _map(String key) async {
    final raw = await _preferences.getString(key);
    if (raw == null) return const {};
    try {
      final json = jsonDecode(raw);
      return json is Map<String, Object?> ? json : const {};
    } on FormatException {
      return const {};
    }
  }
}
