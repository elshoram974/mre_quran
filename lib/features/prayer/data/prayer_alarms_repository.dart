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
}

/// SharedPreferences-backed [PrayerAlarmsRepository].
class LocalPrayerAlarmsRepository implements PrayerAlarmsRepository {
  /// Creates a repository over [preferences].
  LocalPrayerAlarmsRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const _key = 'prayer.alarms';
  static const _optionsKey = 'prayer.alarmOptions';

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
}
