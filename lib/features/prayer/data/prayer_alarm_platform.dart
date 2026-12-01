import 'package:flutter/services.dart';

import '../../../core/diagnostics/app_logger.dart';

/// One time a prayer alarm rings, as Android rings it: like an alarm clock,
/// over the lock screen, until it is stopped or put off.
class PrayerAlarmRing {
  /// Creates a ring.
  const PrayerAlarmRing({
    required this.id,
    required this.key,
    required this.at,
    required this.title,
    required this.body,
  });

  /// Identifies the ring.
  final int id;

  /// Names it from plan to plan, so it rings once (see `AlarmRing.key`).
  final String key;

  /// When it rings.
  final DateTime at;

  /// What it says, large.
  final String title;

  /// The line under it.
  final String body;

  /// The form the platform reads.
  Map<String, Object> toMap() => {
    'id': id,
    'key': key,
    'at': at.millisecondsSinceEpoch,
    'title': title,
    'body': body,
  };
}

/// What every ring shares.
class PrayerAlarmConfig {
  /// Creates the config.
  const PrayerAlarmConfig({
    required this.stopLabel,
    required this.snoozeLabel,
    required this.channelName,
    required this.payload,
    required this.rtl,
    this.snoozeMinutes = 10,
  });

  /// The button that stops it.
  final String stopLabel;

  /// The button that puts it off for [snoozeMinutes].
  final String snoozeLabel;

  /// The notification channel's name, as the phone's settings show it.
  final String channelName;

  /// What tapping its notice opens (see the reminder payloads).
  final String payload;

  /// Whether the app's language reads right to left.
  final bool rtl;

  /// How long the snooze button puts it off.
  final int snoozeMinutes;

  /// The form the platform reads.
  Map<String, Object> toMap() => {
    'stopLabel': stopLabel,
    'snoozeLabel': snoozeLabel,
    'channelName': channelName,
    'payload': payload,
    'rtl': rtl,
    'snoozeMinutes': snoozeMinutes,
  };
}

/// The prayer alarms Android keeps and rings itself. Elsewhere a call does
/// nothing and says so.
abstract interface class PrayerAlarmPlatform {
  /// Replaces every ring with [rings]. Returns whether the platform took
  /// them; when it did not, they must come another way.
  Future<bool> schedule(List<PrayerAlarmRing> rings, PrayerAlarmConfig config);

  /// Removes every ring.
  Future<void> cancelAll();
}

/// The Android implementation, over a method channel.
class ChannelPrayerAlarmPlatform implements PrayerAlarmPlatform {
  /// Creates the platform.
  const ChannelPrayerAlarmPlatform();

  static const _channel = MethodChannel('net.mrecode.mre_quran/prayer_alarm');

  Future<bool> _call(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
      return true;
    } on MissingPluginException {
      return false;
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm $method failed: ${error.runtimeType}');
      return false;
    }
  }

  @override
  Future<bool> schedule(
    List<PrayerAlarmRing> rings,
    PrayerAlarmConfig config,
  ) => _call('schedule', {
    'alarms': [for (final ring in rings) ring.toMap()],
    'config': config.toMap(),
  });

  @override
  Future<void> cancelAll() async {
    await _call('cancelAll');
  }
}
