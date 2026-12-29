import 'package:flutter/services.dart';

/// Why a sound could not be made or heard.
class ReminderVoiceException implements Exception {
  /// Creates the exception; [noVoice] when the phone has no Arabic voice.
  const ReminderVoiceException({this.noVoice = false});

  /// Whether the phone has no voice that reads Arabic.
  final bool noVoice;

  @override
  String toString() => 'ReminderVoiceException(noVoice: $noVoice)';
}

/// The reminders' own sounds, made and kept by the phone's own code: words
/// read out by its speech engine, or a file of the person's. A sound is named
/// by what the phone plays it by (`ReminderVoice.sound`). Tests replace it.
abstract interface class ReminderVoices {
  /// Whether this install can make them: not one from before there were any,
  /// brought here by a patch, nor Android 9 and older.
  Future<bool> isSupported();

  /// Makes [text] into a sound, listed on the phone under [title]. Fails with
  /// a [ReminderVoiceException].
  Future<String> speak(String text, {required String title});

  /// Lets the person pick a sound file, and keeps a copy of it listed under
  /// [title]; null when they pick none. Fails with a
  /// [ReminderVoiceException] for a file that is not a sound.
  Future<({String sound, String name})?> pick({required String title});

  /// Plays [sound] once.
  Future<void> play(String sound);

  /// Stops what is playing.
  Future<void> stop();

  /// Whether [sound] is still on the phone.
  Future<bool> exists(String sound);

  /// Removes every sound made but those in [sounds], with what was set up to
  /// play them.
  Future<void> keepOnly(Set<String> sounds);
}

/// The phone's own code (`ReminderVoiceChannel` in Kotlin, `ReminderVoice` in
/// Swift).
class PlatformReminderVoices implements ReminderVoices {
  /// Creates the voices.
  const PlatformReminderVoices();

  static const MethodChannel _channel = MethodChannel(
    'net.mrecode.mre_quran/reminder_voice',
  );

  @override
  Future<bool> isSupported() async {
    try {
      return await _channel.invokeMethod<bool>('isSupported') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<String> speak(String text, {required String title}) => _ask(() async {
    final sound = await _channel.invokeMethod<String>('speak', {
      'text': text,
      'title': title,
    });
    if (sound == null) throw const ReminderVoiceException();
    return sound;
  });

  @override
  Future<({String sound, String name})?> pick({required String title}) =>
      _ask(() async {
        final picked = await _channel.invokeMapMethod<String, Object?>('pick', {
          'title': title,
        });
        if (picked == null) return null;
        return (
          sound: picked['sound']! as String,
          name: picked['name'] as String? ?? '',
        );
      });

  @override
  Future<void> play(String sound) =>
      _ask(() => _channel.invokeMethod<void>('play', sound));

  @override
  Future<void> stop() => _ask(() => _channel.invokeMethod<void>('stop'));

  @override
  Future<bool> exists(String sound) => _ask(
    () async => await _channel.invokeMethod<bool>('exists', sound) ?? false,
  );

  @override
  Future<void> keepOnly(Set<String> sounds) =>
      _ask(() => _channel.invokeMethod<void>('keepOnly', sounds.toList()));

  static Future<T> _ask<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (error) {
      throw ReminderVoiceException(noVoice: error.code == 'no_voice');
    } on MissingPluginException {
      throw const ReminderVoiceException();
    }
  }
}
