import 'dart:ui' show Locale;

import 'package:audio_service/audio_service.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/qiraa.dart';
import '../domain/recitation_item.dart';
import '../domain/reciter.dart';

/// The words the media notification shows, in the app's language.
///
/// There is no `BuildContext` in the audio service, so the language, the
/// surah names and the number format are handed in, and the strings come from
/// the ARB files through [lookupAppLocalizations].
class RecitationLabels {
  /// Creates labels for [languageCode]; [surahName] gives the name of a surah
  /// in that language and [formatNumber] writes a number the way the person
  /// chose (Arabic-Indic digits or not).
  const RecitationLabels({
    required this.languageCode,
    required this.surahName,
    required this.formatNumber,
  });

  /// `ar` or `en`.
  final String languageCode;

  /// The name of surah 1-114 in [languageCode].
  final String Function(int surah) surahName;

  /// Writes an ayah number for display.
  final String Function(int number) formatNumber;

  AppLocalizations get _l10n => lookupAppLocalizations(Locale(languageCode));

  /// The notification channel name (Android).
  static String channelName(String languageCode) =>
      lookupAppLocalizations(Locale(languageCode)).recitationChannelName;

  /// Title of [item], for example «سورة البقرة · آية ٢٥٥».
  String title(RecitationItem item) {
    final l10n = _l10n;
    final surah = l10n.surahTitle(surahName(item.surah));
    final part = item.isBasmala
        ? l10n.recitationBasmala
        : l10n.ayahNumber(formatNumber(item.ayah));
    return '$surah · $part';
  }

  /// The reciter's name.
  String artist(Reciter reciter) => reciter.name(languageCode);

  /// The playlist's name, else the name of the reading.
  String album(RecitationQueue queue, Reciter reciter) =>
      queue.title ?? Qiraa.byId(reciter.qiraaId).name(languageCode);
}

/// What the notification, lock screen and headset buttons ask the player to
/// do. The controller answers them.
abstract interface class RecitationCommands {
  /// Plays or resumes.
  Future<void> resume();

  /// Pauses.
  Future<void> pause();

  /// Goes to the next ayah.
  Future<void> next();

  /// Goes to the previous ayah, or to the start of this one.
  Future<void> previous();

  /// Moves to [position] in the current ayah.
  Future<void> seekTo(Duration position);

  /// Stops and removes the notification.
  Future<void> stop();

  /// Sets the playback speed.
  Future<void> setSpeed(double speed);
}

/// The [MediaItem] shown for [item].
MediaItem recitationMediaItem(
  RecitationItem item, {
  required RecitationLabels labels,
  required RecitationQueue queue,
  int? juz,
  Duration? duration,
}) {
  return MediaItem(
    id: '${item.reciterId}/${item.surah}/${item.isBasmala ? 'basmala' : item.ayah}',
    title: labels.title(item),
    artist: labels.artist(item.reciter),
    album: labels.album(queue, item.reciter),
    duration: duration,
    extras: <String, Object?>{
      'surah': item.surah,
      'ayah': item.ayah,
      'reciter': item.reciterId,
      'juz': ?juz,
    },
  );
}

/// The system's view of the player (`audio_service`): it shows the
/// notification and sends back the button presses to [commands].
///
/// It holds no playback logic itself.
class RecitationHandler extends BaseAudioHandler with SeekHandler {
  /// Creates the handler.
  RecitationHandler();

  /// Who answers the buttons; set by the controller.
  RecitationCommands? commands;

  /// Shows [item] in the notification.
  void showItem(
    RecitationItem item, {
    required RecitationLabels labels,
    required RecitationQueue queue,
    int? juz,
    Duration? duration,
  }) {
    mediaItem.add(
      recitationMediaItem(
        item,
        labels: labels,
        queue: queue,
        juz: juz,
        duration: duration,
      ),
    );
  }

  /// Publishes the playback state the system draws its buttons from.
  void showPlayback({
    required AudioProcessingState processing,
    required bool playing,
    required Duration position,
    double speed = 1,
  }) {
    playbackState.add(
      PlaybackState(
        controls: <MediaControl>[
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const <MediaAction>{MediaAction.seek},
        androidCompactActionIndices: const <int>[0, 1, 2],
        processingState: processing,
        playing: playing,
        updatePosition: position,
        speed: speed,
        updateTime: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> play() async => commands?.resume();

  @override
  Future<void> pause() async => commands?.pause();

  @override
  Future<void> skipToNext() async => commands?.next();

  @override
  Future<void> skipToPrevious() async => commands?.previous();

  @override
  Future<void> seek(Duration position) async => commands?.seekTo(position);

  @override
  Future<void> setSpeed(double speed) async => commands?.setSpeed(speed);

  @override
  Future<void> stop() async {
    await commands?.stop();
    await super.stop();
  }

  /// Swiping the app away keeps the recitation playing, as the person asked.
  /// A paused one has nothing left to keep, so it is stopped.
  @override
  Future<void> onTaskRemoved() async {
    if (!playbackState.value.playing) await stop();
  }
}
