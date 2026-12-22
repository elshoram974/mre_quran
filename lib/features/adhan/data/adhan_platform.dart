import 'dart:async';

import 'package:flutter/services.dart';

import '../../../core/diagnostics/app_logger.dart';

/// One adhan to start by itself at [at].
class AdhanAlarm {
  /// Creates an alarm. [id] is stable for a prayer and day.
  const AdhanAlarm({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    this.key,
    this.fajr = false,
    this.announce,
    this.payload,
  });

  /// Identifies the alarm.
  final int id;

  /// Names the adhan for its prayer on its day (`PrayerAlert.key`): Android
  /// plays the adhan of a key once, so neither the twin of its alarm nor a
  /// plan made after it played plays it again. Null for a test.
  final String? key;

  /// When the adhan starts.
  final DateTime at;

  /// The notice's title.
  final String title;

  /// The notice's text.
  final String body;

  /// Whether this is the Fajr adhan, which says "الصلاة خير من النوم".
  final bool fajr;

  /// Which announcement plays before the adhan ("حان الآن موعد أذان …"):
  /// a prayer's name, or `jumuah` for the Friday prayer. Null for none.
  final String? announce;

  /// What tapping this notice opens (see the reminder payloads); null for the
  /// config's.
  final String? payload;

  Map<String, Object> toMap() => {
    'id': id,
    'key': ?key,
    'at': at.millisecondsSinceEpoch,
    'title': title,
    'body': body,
    'fajr': fajr,
    'announce': ?announce,
    'payload': ?payload,
  };
}

/// What is the same for every alarm.
class AdhanAlertConfig {
  /// Creates the config.
  const AdhanAlertConfig({
    required this.voicePath,
    this.fajrVoicePath,
    this.announce = true,
    this.duaAfter = true,
    this.duaRecording = 'dua_after_adhan_shaarawy',
    this.duaPath,
    required this.stopWhenFlipped,
    this.stopWithVolumeKeys = true,
    required this.stopLabel,
    this.settingsLabel,
    required this.channelName,
    required this.payload,
  });

  /// The saved recording to play, or null for the bundled one.
  final String? voicePath;

  /// The saved Fajr recording, or null for the bundled one.
  final String? fajrVoicePath;

  /// Whether the prayer is announced before the adhan.
  final bool announce;

  /// Whether the dua after the adhan follows it.
  final bool duaAfter;

  /// The bundled recording of that dua: it plays when [duaPath] is null or
  /// its file is gone.
  final String duaRecording;

  /// The downloaded dua to play instead, if one is chosen and on the phone.
  final String? duaPath;

  /// Whether turning the phone face down stops the adhan.
  final bool stopWhenFlipped;

  /// Whether a press of a volume button stops the adhan.
  final bool stopWithVolumeKeys;

  /// The text of the notice's stop button.
  final String stopLabel;

  /// The text of the notice's button that opens the adhan's settings; none
  /// when null.
  final String? settingsLabel;

  /// The name of the notification channel.
  final String channelName;

  /// What tapping the notice opens (see the reminder payloads).
  final String payload;

  Map<String, Object?> toMap() => {
    'voicePath': voicePath,
    'fajrVoicePath': fajrVoicePath,
    'announce': announce,
    'duaAfter': duaAfter,
    'duaRecording': duaRecording,
    'duaPath': duaPath,
    'stopWhenFlipped': stopWhenFlipped,
    'stopWithVolumeKeys': stopWithVolumeKeys,
    'stopLabel': stopLabel,
    'settingsLabel': settingsLabel,
    'channelName': channelName,
    'payload': payload,
  };
}

/// The result of asking the person for an audio file.
class AudioPick {
  /// A file that was copied into the app.
  const AudioPick.file({required String this.path, required String this.name})
    : tooLarge = false;

  /// A file that was refused for its size.
  const AudioPick.tooLarge() : path = null, name = null, tooLarge = true;

  /// Where the copy is.
  final String? path;

  /// The file's name.
  final String? name;

  /// Whether the file was bigger than the app keeps.
  final bool tooLarge;
}

/// Where a preview comes from.
sealed class AdhanPreviewSource {
  const AdhanPreviewSource();

  Map<String, Object?> toMap();
}

/// The recording that ships with the app.
class BundledPreview extends AdhanPreviewSource {
  /// Creates the source: the Fajr adhan when [fajr].
  const BundledPreview({this.fajr = false});

  /// Whether it is the Fajr adhan.
  final bool fajr;

  @override
  Map<String, Object?> toMap() => {'kind': 'bundled', 'fajr': fajr};
}

/// A recording the app carries, by its name, such as a dua after the adhan.
class RawPreview extends AdhanPreviewSource {
  /// Creates the source.
  const RawPreview(this.name);

  /// The recording's name.
  final String name;

  @override
  Map<String, Object?> toMap() => {'kind': 'raw', 'name': name};
}

/// A saved file.
class FilePreview extends AdhanPreviewSource {
  /// Creates the source.
  const FilePreview(this.path);

  /// The file's path.
  final String path;

  @override
  Map<String, Object?> toMap() => {'kind': 'file', 'path': path};
}

/// A recording streamed from the network, not yet downloaded.
class StreamPreview extends AdhanPreviewSource {
  /// Creates the source.
  const StreamPreview(this.url, this.userAgent);

  /// The address.
  final String url;

  /// Sent with the request.
  final String userAgent;

  @override
  Map<String, Object?> toMap() => {
    'kind': 'stream',
    'url': url,
    'userAgent': userAgent,
  };
}

/// The part of the adhan that only the platform can do: start by itself at
/// prayer time, stay on screen until stopped, stop when the phone is turned
/// over, and play a preview. Only Android has it; elsewhere [isSupported] is
/// false and the alert is a normal notification.
abstract interface class AdhanPlatform {
  /// Whether this platform can play the adhan by itself.
  Future<bool> isSupported();

  /// Which of the recordings named [names] the app carries.
  Future<Set<String>> bundled(Iterable<String> names);

  /// Replaces every scheduled adhan with [alarms]. Returns whether the
  /// platform took them; when it did not, the alerts must come another way.
  Future<bool> schedule(List<AdhanAlarm> alarms, AdhanAlertConfig config);

  /// Removes every scheduled adhan.
  Future<void> cancelAll();

  /// Whether battery saving leaves the app alone, so nothing holds the
  /// adhan back. True where it cannot be told.
  Future<bool> batteryUnrestricted();

  /// Opens the app's page in the system settings, where its battery use is
  /// chosen.
  Future<void> openAppSettings();

  /// Whether the phone's maker has a page of its own where an app is allowed
  /// to start by itself (Huawei's App launch, Xiaomi's Autostart). Without
  /// it, those phones drop the alarms after a restart. False elsewhere.
  Future<bool> hasAutostartSettings();

  /// Opens the maker's page of [hasAutostartSettings], or else the app's page
  /// in the system settings.
  Future<void> openAutostartSettings();

  /// Starts the alert now, as at prayer time, so the person can see and hear
  /// it.
  Future<void> test(AdhanAlarm alarm, AdhanAlertConfig config);

  /// Plays [source] for the person to hear. Replaces a preview in progress.
  Future<void> preview(AdhanPreviewSource source);

  /// Stops the preview.
  Future<void> stopPreview();

  /// Fires when a preview ends on its own.
  Stream<void> get previewEnded;

  /// Fires when a preview cannot be played, or breaks off: a stream that
  /// cannot be opened, a file that will not play.
  Stream<void> get previewFailed;

  /// Lets the person pick an audio file from their phone. It is copied into
  /// the app, so it keeps working if the original moves. Null when they back
  /// out.
  Future<AudioPick?> pickAudioFile();

  /// What a tapped notice pointed at, when the platform still holds it: the
  /// tap that opened the app, or one that came to a screen made anew. Each is
  /// given once. Ask at start-up and at each return to the app; other taps
  /// arrive on [taps].
  Future<String?> takeLaunchPayload();

  /// Payloads of taps on the adhan's notice while the app is running.
  Stream<String> get taps;
}

/// The Android implementation, over a method channel.
class ChannelAdhanPlatform implements AdhanPlatform {
  /// Creates the platform.
  ChannelAdhanPlatform();

  static const _channel = MethodChannel('net.mrecode.mre_quran/adhan');
  final StreamController<void> _ended = StreamController<void>.broadcast();
  final StreamController<void> _failed = StreamController<void>.broadcast();
  final StreamController<String> _taps = StreamController<String>.broadcast();
  bool _listening = false;

  /// Starts hearing the platform's events, once, when first needed (so
  /// creating the platform never touches the engine).
  void _listen() {
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'previewEnded':
          _ended.add(null);
        case 'previewFailed':
          _failed.add(null);
        case 'tapped':
          _taps.add(call.arguments! as String);
      }
    });
  }

  /// Calls the platform. A failure never reaches the caller: the adhan is an
  /// extra, and the alerts must go on without it.
  Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      _listen();
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null;
    } on Object catch (error) {
      AppLogger.debug('Adhan $method failed: ${error.runtimeType}');
      return null;
    }
  }

  @override
  Future<bool> isSupported() async => await _call<bool>('isSupported') ?? false;

  @override
  Future<Set<String>> bundled(Iterable<String> names) async {
    final found = await _call<List<Object?>>('bundled', {
      'names': names.toList(),
    });
    return {...?found?.whereType<String>()};
  }

  /// Schedules, saying whether it worked: unlike the other calls, a failure
  /// here must be known, or the alerts at the prayer time would be dropped
  /// from the plain notices while no adhan is armed either.
  @override
  Future<bool> schedule(
    List<AdhanAlarm> alarms,
    AdhanAlertConfig config,
  ) async {
    try {
      _listen();
      await _channel.invokeMethod<void>('schedule', {
        'alarms': [for (final alarm in alarms) alarm.toMap()],
        'config': config.toMap(),
      });
      return true;
    } on MissingPluginException {
      return false;
    } on Object catch (error) {
      AppLogger.debug('Adhan schedule failed: ${error.runtimeType}');
      return false;
    }
  }

  @override
  Future<void> cancelAll() => _call<void>('cancelAll');

  @override
  Future<bool> batteryUnrestricted() async =>
      await _call<bool>('batteryUnrestricted') ?? true;

  @override
  Future<void> openAppSettings() => _call<void>('openAppSettings');

  @override
  Future<bool> hasAutostartSettings() async =>
      await _call<bool>('hasAutostartSettings') ?? false;

  @override
  Future<void> openAutostartSettings() => _call<void>('openAutostartSettings');

  @override
  Future<void> test(AdhanAlarm alarm, AdhanAlertConfig config) =>
      _call<void>('test', {'alarm': alarm.toMap(), 'config': config.toMap()});

  @override
  Future<void> preview(AdhanPreviewSource source) =>
      _call<void>('preview', source.toMap());

  @override
  Future<void> stopPreview() => _call<void>('stopPreview');

  @override
  Future<AudioPick?> pickAudioFile() async {
    final result = await _call<Map<Object?, Object?>>('pickAudioFile');
    if (result == null) return null;
    if (result['error'] == 'too_large') return const AudioPick.tooLarge();
    final path = result['path'];
    final name = result['name'];
    if (path is! String || name is! String) return null;
    return AudioPick.file(path: path, name: name);
  }

  @override
  Future<String?> takeLaunchPayload() => _call<String>('takeLaunchPayload');

  @override
  Stream<String> get taps {
    _listen();
    return _taps.stream;
  }

  @override
  Stream<void> get previewEnded {
    _listen();
    return _ended.stream;
  }

  @override
  Stream<void> get previewFailed {
    _listen();
    return _failed.stream;
  }
}
