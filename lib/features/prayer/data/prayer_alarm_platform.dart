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
    this.noticeAt,
    this.noticeBody = '',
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

  /// When its quiet «upcoming alarm» notice comes; null for none. Already
  /// past when the ring is sooner than the lead: the notice is shown at once.
  final DateTime? noticeAt;

  /// What that notice says.
  final String noticeBody;

  /// The form the platform reads.
  Map<String, Object> toMap() => {
    'id': id,
    'key': key,
    'at': at.millisecondsSinceEpoch,
    'title': title,
    'body': body,
    'tone': tone.toJson(),
    if (noticeAt case final notice?) ...{
      'noticeAt': notice.millisecondsSinceEpoch,
      'noticeBody': noticeBody,
    },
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
    this.snoozedText = '{time}',
    this.ringNowLabel = '',
    this.snoozeStopLabel = '',
    this.language = 'ar',
    this.digits = '0123456789',
    this.snoozeMinutes = 10,
    this.volumeKeys = AlarmVolumeKeys.snooze,
    this.vibrate = true,
    this.volume = 0,
    this.riseSeconds = 0,
    this.ringMinutes = 10,
    this.noticeTitle = '',
    this.skipLabel = '',
    this.dismissLabel = '',
    this.missedTitle = '',
    this.missedTitleMany = '',
    this.missedHint = '',
    this.missedChannelName = '',
    this.alarmIds = const [],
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

  /// What the notice of a snoozed alarm says, with `{time}` where the time it
  /// rings again goes («مؤجّل — سيرنّ الساعة {time}»).
  final String snoozedText;

  /// The notice's button that rings the snoozed alarm at once.
  final String ringNowLabel;

  /// The notice's button that lets the snoozed alarm go.
  final String snoozeStopLabel;

  /// The app's language code, for writing that time.
  final String language;

  /// The ten digits 0 to 9 as the app writes them (Arabic-Indic or Western),
  /// for writing that time in the app's digits.
  final String digits;

  /// How long the snooze button puts it off.
  final int snoozeMinutes;

  /// What the volume buttons do while it rings.
  final AlarmVolumeKeys volumeKeys;

  /// Whether the phone vibrates while it rings.
  final bool vibrate;

  /// The alarm's volume in percent; 0 leaves the phone's.
  final int volume;

  /// How long the sound takes to rise; 0 starts loud.
  final int riseSeconds;

  /// How long an unanswered ring lasts.
  final int ringMinutes;

  /// The title of the quiet «upcoming alarm» notice.
  final String noticeTitle;

  /// That notice's button that skips the one ring.
  final String skipLabel;

  /// That notice's button that only hides it (Android): the ring stays.
  final String dismissLabel;

  /// The title of the notice that an alarm did not ring (Android).
  final String missedTitle;

  /// That title when several did not.
  final String missedTitleMany;

  /// What that notice says under the alarms it names.
  final String missedHint;

  /// The notification channel of that notice.
  final String missedChannelName;

  /// The alarms that are on: a ring of any other still to come back is let
  /// go.
  final List<String> alarmIds;

  /// The form the platform reads.
  Map<String, Object> toMap() => {
    'alarmIds': alarmIds,
    'stopLabel': stopLabel,
    'snoozeLabel': snoozeLabel,
    'channelName': channelName,
    'payload': payload,
    'rtl': rtl,
    'snoozedText': snoozedText,
    'ringNowLabel': ringNowLabel,
    'snoozeStopLabel': snoozeStopLabel,
    'language': language,
    'digits': digits,
    'snoozeMinutes': snoozeMinutes,
    'volumeKeys': volumeKeys.name,
    'vibrate': vibrate,
    'volume': volume,
    'riseSeconds': riseSeconds,
    'ringMinutes': ringMinutes,
    'noticeTitle': noticeTitle,
    'skipLabel': skipLabel,
    'dismissLabel': dismissLabel,
    'missedTitle': missedTitle,
    'missedTitleMany': missedTitleMany,
    'missedHint': missedHint,
    'missedChannelName': missedChannelName,
  };
}

/// A sound file the phone cannot play, or too large to be an alarm's.
class UnplayableTone implements Exception {
  /// Creates the failure.
  const UnplayableTone();
}

/// How the phone took a plan.
enum AlarmHandover {
  /// Every ring is set.
  complete,

  /// Some could not be set: the plan is to be made again.
  partial,

  /// None was taken: they must come another way.
  refused,
}

/// The prayer alarms the phone keeps and rings itself, as its alarm clock:
/// Android, and iOS 26 or later (AlarmKit). Elsewhere a call does nothing and
/// says so.
abstract interface class PrayerAlarmPlatform {
  /// Whether this phone rings the alarms as its alarm clock; else they come
  /// as notices.
  Future<bool> isSupported();

  /// Asks the person to let the app set alarms, where the phone asks (iOS);
  /// call it from the person's tap. Returns whether it may.
  Future<bool> requestPermission();

  /// Replaces every ring with [rings].
  Future<AlarmHandover> schedule(
    List<PrayerAlarmRing> rings,
    PrayerAlarmConfig config,
  );

  /// Removes every ring. One that rang and was not stopped still comes back
  /// when its alarm is among [alarmIds].
  Future<void> cancelAll({List<String> alarmIds = const []});

  /// The single rings the person dismissed from the phone's «upcoming alarm»
  /// notice (Android), by their key, with the moment each was to ring. They
  /// stay dismissed through later [schedule] calls. None where the platform
  /// has no such notice.
  Future<Map<String, DateTime>> skipped();

  /// Forgets that the ring [key] was dismissed, so the next [schedule] sets
  /// it again.
  Future<void> unskip(String key);

  /// Opens the phone's list of alarm sounds, on [current]. Returns the sound
  /// picked, or null when the person went back without choosing.
  Future<AlarmTone?> pickTone(AlarmTone current);

  /// Whether this install has the app's further tones, sound files, the
  /// volume, the rise, the ring's length and the trial (Android, from the
  /// version that added them).
  Future<bool> hasExtras();

  /// Opens the phone's files for a sound and keeps a copy. Null when nothing
  /// was chosen; throws [UnplayableTone] for one that cannot ring.
  Future<AlarmTone?> pickToneFile();

  /// Deletes the copied sound files no alarm names among [files].
  Future<void> keepTones(List<String> files);

  /// Rings [ring] now, as a set alarm would, without setting one.
  Future<bool> tryNow(PrayerAlarmRing ring, PrayerAlarmConfig config);

  /// Plays [tone] once, as it will ring, on the alarm's volume.
  /// Returns true once it is no longer heard, where the phone says (see
  /// [hasExtras]); false at once elsewhere.
  Future<bool> previewTone(AlarmTone tone);

  /// Stops [previewTone].
  Future<void> stopPreview();

  /// Whether a ringing alarm may fill the screen: on Android 14 and later the
  /// person can take this away; on iOS, whether the person let the app set
  /// alarms at all. True where the phone does not ask.
  Future<bool> canFillScreen();

  /// Opens the phone's setting for [canFillScreen].
  Future<void> openFillScreenSettings();

  /// Whether the phone lets the app show notifications: without them a
  /// ringing alarm has no screen and no buttons. True where the phone does
  /// not say.
  Future<bool> canNotify();

  /// Opens the app's notification settings, for when the person turned them
  /// off and the phone no longer asks.
  Future<void> openNotificationSettings();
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

  Future<bool> _ask(String method) async {
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } on MissingPluginException {
      return false;
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm $method failed: ${error.runtimeType}');
      return false;
    }
  }

  @override
  Future<bool> isSupported() => _ask('isSupported');

  @override
  Future<bool> requestPermission() => _ask('requestPermission');

  @override
  Future<AlarmHandover> schedule(
    List<PrayerAlarmRing> rings,
    PrayerAlarmConfig config,
  ) async {
    try {
      // Android answers with nothing: it takes them all or throws.
      final answer = await _channel.invokeMethod<Object?>('schedule', {
        'alarms': [for (final ring in rings) ring.toMap()],
        'config': config.toMap(),
      });
      return answer == 'partial'
          ? AlarmHandover.partial
          : AlarmHandover.complete;
    } on MissingPluginException {
      return AlarmHandover.refused;
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm schedule failed: ${error.runtimeType}');
      return AlarmHandover.refused;
    }
  }

  @override
  Future<void> cancelAll({List<String> alarmIds = const []}) async {
    await _call('cancelAll', alarmIds);
  }

  @override
  Future<Map<String, DateTime>> skipped() async {
    try {
      final all = await _channel.invokeMapMethod<String, int>('skipped');
      return {
        for (final MapEntry(:key, :value) in (all ?? const {}).entries)
          key: DateTime.fromMillisecondsSinceEpoch(value),
      };
    } on MissingPluginException {
      return const {};
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm skipped failed: ${error.runtimeType}');
      return const {};
    }
  }

  @override
  Future<void> unskip(String key) async {
    await _call('unskip', key);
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
  Future<bool> hasExtras() => _ask('hasExtras');

  @override
  Future<AlarmTone?> pickToneFile() async {
    try {
      final picked = await _channel.invokeMapMethod<String, Object?>(
        'pickToneFile',
      );
      if (picked == null) return null;
      return AlarmTone.tryFromJson({
        'source': AlarmToneSource.file.name,
        'uri': picked['uri'],
        'name': picked['name'],
      });
    } on PlatformException catch (error) {
      if (error.code == 'unplayable') throw const UnplayableTone();
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> keepTones(List<String> files) async {
    await _call('keepTones', files);
  }

  @override
  Future<bool> tryNow(PrayerAlarmRing ring, PrayerAlarmConfig config) async {
    try {
      return await _channel.invokeMethod<bool>('tryNow', {
            'alarm': ring.toMap(),
            'config': config.toMap(),
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm tryNow failed: ${error.runtimeType}');
      return false;
    }
  }

  @override
  Future<bool> previewTone(AlarmTone tone) async {
    try {
      return await _channel.invokeMethod<bool>('previewTone', tone.toJson()) ??
          false;
    } on MissingPluginException {
      return false;
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm previewTone failed: ${error.runtimeType}');
      return false;
    }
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

  @override
  Future<bool> canNotify() async {
    try {
      return await _channel.invokeMethod<bool>('canNotify') ?? true;
    } on MissingPluginException {
      return true;
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm canNotify failed: ${error.runtimeType}');
      return true;
    }
  }

  @override
  Future<void> openNotificationSettings() async {
    await _call('openNotificationSettings');
  }
}
