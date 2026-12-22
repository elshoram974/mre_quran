import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../domain/adhan_settings.dart';

/// The recordings the app plays itself on iOS, where a notification plays
/// only the first 30 seconds of a sound (D-182). They are the files Android
/// carries in `res/raw`, bundled for iOS only (`pubspec.yaml`), so there is
/// one copy of each in the repository.
abstract final class InAppAdhanAssets {
  static const String _raw = 'android/app/src/main/res/raw';

  /// The adhan of every prayer but Fajr: the one whose first 29.5 seconds
  /// ring with the notification (`adhan_regular.caf`).
  static const String adhan = '$_raw/adhan_default.m4a';

  /// The Fajr adhan (`adhan_fajr.caf`).
  static const String fajrAdhan = '$_raw/adhan_fajr.m4a';

  /// The dua after the adhan that ships with the app.
  static String get dua => '$_raw/${AdhanDua.bundledRecording}.m4a';

  /// The adhan of [fajr] or another prayer.
  static String adhanOf({required bool fajr}) => fajr ? fajrAdhan : adhan;

  /// Every asset, for `pubspec.yaml` to list and a test to check.
  static List<String> get all => [adhan, fajrAdhan, dua];
}

/// Plays recordings in the app, one after another, for the adhan that the
/// notification could only start.
abstract interface class InAppAdhanPlayer {
  /// Plays [assets] in order. Completes when the last has ended, or
  /// [stop] was called, or one could not be played (it is logged, the rest
  /// still play). With [respectSilentSwitch] the phone's ring/silent switch
  /// silences it as it silences the notification's own sound.
  Future<void> play(List<String> assets, {required bool respectSilentSwitch});

  /// Stops what [play] is playing.
  Future<void> stop();
}

/// [InAppAdhanPlayer] over `just_audio`.
class JustAudioInAppAdhanPlayer implements InAppAdhanPlayer {
  /// Creates the player.
  JustAudioInAppAdhanPlayer();

  AudioPlayer? _player;
  Completer<void>? _stopped;

  @override
  Future<void> play(
    List<String> assets, {
    required bool respectSilentSwitch,
  }) async {
    await stop();
    final stopped = _stopped = Completer<void>();
    final session = await AudioSession.instance;
    final before = session.configuration;
    // Ambient follows the silent switch; playback ignores it. The recitation
    // sets its own (`speech`) when it starts, and the session is given back
    // as it was found.
    await session.configure(
      respectSilentSwitch
          ? const AudioSessionConfiguration(
              avAudioSessionCategory: AVAudioSessionCategory.ambient,
            )
          : const AudioSessionConfiguration.music(),
    );
    final player = _player = AudioPlayer();
    try {
      for (final asset in assets) {
        if (stopped.isCompleted) break;
        try {
          final length = await player.setAsset(asset);
          AppLogger.debug(
            'Adhan in app: playing ${asset.split('/').last}'
            ' (${_seconds(length)} s)',
          );
          await Future.any([player.play(), stopped.future]);
          if (!stopped.isCompleted) {
            AppLogger.debug(
              'Adhan in app: ${asset.split('/').last} ended'
              ' at ${_seconds(player.position)} s',
            );
            // A player that ran to its end is still "playing", and play()
            // then returns at once: the dua after the adhan would end before
            // it began. Pausing lets the next recording play.
            await player.pause();
          }
        } on Object catch (error) {
          // The adhan is an extra: one that cannot play is passed over.
          AppLogger.debug('Adhan in app failed: ${error.runtimeType}');
        }
      }
    } finally {
      if (identical(_player, player)) _player = null;
      await player.dispose();
      await session.configure(
        before ??
            const AudioSessionConfiguration(
              avAudioSessionCategory: AVAudioSessionCategory.soloAmbient,
            ),
      );
    }
  }

  static String _seconds(Duration? length) =>
      length == null ? '?' : (length.inMilliseconds / 1000).toStringAsFixed(1);

  @override
  Future<void> stop() async {
    final stopped = _stopped;
    final player = _player;
    if (stopped == null || stopped.isCompleted) return;
    AppLogger.debug('Adhan in app: stopped at ${_seconds(player?.position)} s');
    stopped.complete();
    await player?.stop();
  }
}
