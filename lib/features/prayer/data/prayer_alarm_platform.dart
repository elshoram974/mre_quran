import 'package:flutter/services.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../domain/prayer_alarm.dart';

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
    this.tone = AlarmTone.takbir,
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

  /// The sound it rings with.
  final AlarmTone tone;

  /// The form the platform reads.
  Map<String, Object> toMap() => {
    'id': id,
    'key': key,
    'at': at.millisecondsSinceEpoch,
    'title': title,
    'body': body,
    'tone': tone.toJson(),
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
    this.volumeKeys = AlarmVolumeKeys.snooze,
    this.vibrate = true,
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

  /// What the volume buttons do while it rings.
  final AlarmVolumeKeys volumeKeys;

  /// Whether the phone vibrates while it rings.
  final bool vibrate;

  /// The form the platform reads.
  Map<String, Object> toMap() => {
    'stopLabel': stopLabel,
    'snoozeLabel': snoozeLabel,
    'channelName': channelName,
    'payload': payload,
    'rtl': rtl,
    'snoozeMinutes': snoozeMinutes,
    'volumeKeys': volumeKeys.name,
    'vibrate': vibrate,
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

  /// Opens the phone's list of alarm sounds, on [current]. Returns the sound
  /// picked, or null when the person went back without choosing.
  Future<AlarmTone?> pickTone(AlarmTone current);

  /// Plays [tone] once, as it will ring, on the alarm's volume.
  Future<void> previewTone(AlarmTone tone);

  /// Stops [previewTone].
  Future<void> stopPreview();

  /// Whether a ringing alarm may fill the screen (Android 14 lets the person
  /// take this away). True where the phone does not ask.
  Future<bool> canFillScreen();

  /// Opens the phone's setting that lets alarms fill the screen.
  Future<void> openFillScreenSettings();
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

  @override
  Future<AlarmTone?> pickTone(AlarmTone current) async {
    try {
      final picked = await _channel.invokeMapMethod<String, Object?>(
        'pickTone',
        current.toJson(),
      );
      if (picked == null) return null;
      if (picked['default'] == true) return AlarmTone.phoneDefault;
      return AlarmTone.tryFromJson({
        'source': AlarmToneSource.phone.name,
        'uri': picked['uri'],
        'name': picked['name'],
      });
    } on MissingPluginException {
      return null;
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm pickTone failed: ${error.runtimeType}');
      return null;
    }
  }

  @override
  Future<void> previewTone(AlarmTone tone) async {
    await _call('previewTone', tone.toJson());
  }

  @override
  Future<void> stopPreview() async {
    await _call('stopPreview');
  }

  @override
  Future<bool> canFillScreen() async {
    try {
      return await _channel.invokeMethod<bool>('canFillScreen') ?? true;
    } on MissingPluginException {
      return true;
    } on Object catch (error) {
      AppLogger.debug(
        'Prayer alarm canFillScreen failed: ${error.runtimeType}',
      );
      return true;
    }
  }

  @override
  Future<void> openFillScreenSettings() async {
    await _call('openFillScreenSettings');
  }
}
