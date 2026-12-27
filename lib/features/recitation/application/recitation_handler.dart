import 'dart:async' show unawaited;
import 'dart:ui' show Locale;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/qiraa.dart';
import '../domain/queue_timeline.dart';
import '../domain/recitation_item.dart';
import '../domain/reciter.dart';
import '../domain/sleep_timer.dart';

/// The words the media notification shows, in the app's language.
///
/// There is no `BuildContext` in the audio service, so the language, the
/// surah names and the number format are handed in, and the strings come from
/// the ARB files through [lookupAppLocalizations].
class RecitationLabels {
  /// Creates labels for [languageCode]; [surahName] gives the name of a surah
  /// in that language and [formatNumber] writes a number the way the person
  /// chose (Arabic-Indic digits or not). [formatTime] writes a time of day the
  /// same way; without it the sleep timer's line names no time.
  const RecitationLabels({
    required this.languageCode,
    required this.surahName,
    required this.formatNumber,
    this.formatTime,
  });

  /// `ar` or `en`.
  final String languageCode;

  /// The name of surah 1-114 in [languageCode].
  final String Function(int surah) surahName;

  /// Writes an ayah number for display.
  final String Function(int number) formatNumber;

  /// Writes a time of day for display.
  final String Function(DateTime at)? formatTime;

  AppLocalizations get _l10n => lookupAppLocalizations(Locale(languageCode));

  /// The notification channel name (Android).
  static String channelName(String languageCode) =>
      lookupAppLocalizations(Locale(languageCode)).recitationChannelName;

  /// The notification's line for a running sleep timer: when it stops, then
  /// how long is left or what it waits for, for example «يتوقف ١١:٤٥ م · ٢٠
  /// دقيقة متبقية» or «يتوقف نحو ١١:٤٥ م · حتى نهاية السورة».
  String sleep(SleepTimerState sleep) {
    final l10n = _l10n;
    final what = switch (sleep.spec.kind) {
      SleepTimerKind.minutes => l10n.recitationSleepMinutesLeft(
        formatNumber(((sleep.remaining ?? Duration.zero).inSeconds + 59) ~/ 60),
      ),
      SleepTimerKind.endOfSurah => l10n.recitationSleepEndOfSurah,
      SleepTimerKind.endOfJuz => l10n.recitationSleepEndOfJuz,
    };
    final at = sleep.endsAt;
    final time = at == null ? null : formatTime?.call(at);
    if (time == null) return what;
    final stops = sleep.estimated
        ? l10n.playerSleepStopsAbout(time)
        : l10n.playerSleepStopsAt(time);
    return '$stops · $what';
  }

  /// Title of [item]: its surah, for example «سورة البقرة». The ayah is not
  /// named: the notification stands for the listening, not for one ayah.
  String title(RecitationItem item) => _l10n.surahTitle(surahName(item.surah));

  /// The line under the title: the reciter's name, then the juz when known,
  /// since the notification shows no other part of the item.
  String artist(Reciter reciter, {int? juz}) {
    final name = reciter.name(languageCode);
    return juz == null ? name : '$name · ${_l10n.juzTitle(formatNumber(juz))}';
  }

  /// [control] with its name in the app's language, which Android reads out
  /// for the button.
  MediaControl named(MediaControl control, [Duration? step]) {
    final l10n = _l10n;
    final count = (step ?? recitationSkip).inSeconds;
    final seconds = formatNumber(count);
    final label = switch (control.action) {
      MediaAction.play => l10n.recBarPlay,
      MediaAction.pause => l10n.recBarPause,
      MediaAction.stop => l10n.recBarStop,
      MediaAction.skipToPrevious => l10n.recitationControlPrevious,
      MediaAction.skipToNext => l10n.recitationControlNext,
      MediaAction.rewind => l10n.listenCarBackSpoken(count, seconds),
      _ => control.label,
    };
    return control.copyWith(label: label);
  }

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

  /// Goes to the next surah, or the next playlist entry.
  Future<void> nextSection();

  /// Goes to the start of this surah or playlist entry, or from there to the
  /// one before.
  Future<void> previousSection();

  /// Moves [by] through the whole queue, backwards when negative.
  Future<void> skipBy(Duration by);

  /// How far the back and forward buttons move, as the person chose.
  Duration get skipStep;

  /// Moves to [position] on the notification's bar, which runs over the surah
  /// being heard.
  Future<void> seekInSurah(Duration position);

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
  String? sleepNote,
}) {
  final artist = labels.artist(item.reciter, juz: juz);
  return MediaItem(
    // One id a surah, so the system does not take each ayah for a new track.
    id: '${item.reciterId}/${item.surah}',
    title: labels.title(item),
    artist: _withNote(artist, sleepNote),
    album: labels.album(queue, item.reciter),
    duration: duration,
    extras: <String, Object?>{
      'artist': artist,
      'surah': item.surah,
      'reciter': item.reciterId,
      'juz': ?juz,
    },
  );
}

const MethodChannel _platform = MethodChannel(
  'net.mrecode.mre_quran/recitation',
);

/// Takes the Android service out of the foreground, which removes its
/// notification (`RecitationForeground.java`). `audio_service` alone cannot:
/// with `androidStopForegroundOnPause` false it only cancels the
/// notification, and Android ignores that for a foreground service. Call it
/// before the idle state is published. Does nothing where there is no such
/// channel (iOS, tests).
Future<void> releaseRecitationForeground() async {
  try {
    await _platform.invokeMethod<void>('releaseForeground');
  } on MissingPluginException {
    return;
  } on PlatformException catch (e) {
    AppLogger.debug('Recitation: foreground not released (${e.code})');
  }
}

// The sleep timer shares the artist line: Android and iOS draw no other. It
// comes first, since the system cuts the end of a long line.
String? _withNote(String? artist, String? note) =>
    note == null ? artist : '$note · $artist';

/// The system's view of the player (`audio_service`): it shows the
/// notification and sends back the button presses to [commands].
///
/// It holds no playback logic itself.
///
/// The buttons differ by system (see D-129): Android has previous, back
/// [recitationSkip], play or pause, next and stop; iOS has previous, play or
/// pause and next, since it draws either the track buttons or the skip
/// buttons, never both.
class RecitationHandler extends BaseAudioHandler {
  /// Creates the handler. [apple] chooses the iOS buttons (by default, the
  /// platform decides). [releaseForeground] is called when playback goes
  /// idle, to remove the Android notification.
  RecitationHandler({bool? apple, this._releaseForeground})
    : _apple = apple ?? defaultTargetPlatform == TargetPlatform.iOS;

  final bool _apple;
  final Future<void> Function()? _releaseForeground;

  /// The words of the last item shown, for the names of the buttons.
  RecitationLabels? _labels;

  /// Who answers the buttons; set by the controller.
  RecitationCommands? commands;

  /// The sleep timer line shown with the item, or null.
  String? _sleepNote;

  /// Shows [note] (a running sleep timer) with the item in the notification;
  /// null removes it.
  void showSleep(String? note) {
    if (note == _sleepNote) return;
    _sleepNote = note;
    final shown = mediaItem.value;
    if (shown == null) return;
    mediaItem.add(
      MediaItem(
        id: shown.id,
        title: shown.title,
        artist: _withNote(shown.extras?['artist'] as String?, note),
        album: shown.album,
        duration: shown.duration,
        extras: shown.extras,
      ),
    );
  }

  /// Shows [item] in the notification.
  void showItem(
    RecitationItem item, {
    required RecitationLabels labels,
    required RecitationQueue queue,
    int? juz,
    Duration? duration,
  }) {
    _labels = labels;
    final next = recitationMediaItem(
      item,
      labels: labels,
      queue: queue,
      juz: juz,
      duration: duration,
      sleepNote: _sleepNote,
    );
    // Nothing to redraw from one ayah of a surah to the next.
    final shown = mediaItem.value;
    if (shown != null &&
        shown.id == next.id &&
        shown.title == next.title &&
        shown.artist == next.artist &&
        shown.album == next.album &&
        shown.duration == next.duration) {
      return;
    }
    mediaItem.add(next);
  }

  /// Publishes the playback state the system draws its buttons from.
  void showPlayback({
    required AudioProcessingState processing,
    required bool playing,
    required Duration position,
    double speed = 1,
  }) {
    final wasLive =
        playbackState.value.processingState != AudioProcessingState.idle;
    if (wasLive && processing == AudioProcessingState.idle) {
      // Sent before the idle state, so the service leaves the foreground
      // first and the plugin's cancel of the notification then holds.
      unawaited(_releaseForeground?.call());
    }
    playbackState.add(
      PlaybackState(
        controls: _controls(playing),
        systemActions: const <MediaAction>{MediaAction.seek},
        androidCompactActionIndices: _apple
            ? const <int>[0, 1, 2]
            : const <int>[0, 2, 3],
        processingState: processing,
        playing: playing,
        updatePosition: position,
        speed: speed,
        updateTime: DateTime.now(),
      ),
    );
  }

  // Android 13+ draws its own layout from these: play or pause, previous,
  // next, then the other two in this order. Older Android draws them in the
  // order given, five at most.
  List<MediaControl> _controls(bool playing) {
    final labels = _labels;
    return <MediaControl>[
      MediaControl.skipToPrevious,
      if (!_apple) MediaControl.rewind,
      if (playing) MediaControl.pause else MediaControl.play,
      MediaControl.skipToNext,
      MediaControl.stop,
    ].map((c) => labels?.named(c, commands?.skipStep) ?? c).toList();
  }

  @override
  Future<void> play() async => commands?.resume();

  @override
  Future<void> pause() async => commands?.pause();

  @override
  Future<void> skipToNext() async => commands?.nextSection();

  @override
  Future<void> skipToPrevious() async => commands?.previousSection();

  @override
  Future<void> rewind() async => commands?.skipBy(-commands!.skipStep);

  @override
  Future<void> fastForward() async => commands?.skipBy(commands!.skipStep);

  @override
  Future<void> seek(Duration position) async => commands?.seekInSurah(position);

  @override
  Future<void> setSpeed(double speed) async => commands?.setSpeed(speed);

  /// Removes the item from the notification, ahead of the idle state that
  /// ends the service.
  void clearItem() => mediaItem.add(null);

  /// Stops for good: the controller drops the queue and publishes the idle
  /// state, then the base class makes sure the state is idle. On Android the
  /// plugin reacts to the change from a live state to idle by cancelling the
  /// notification, deactivating the media session and stopping the service
  /// (`AudioService.java`, `setState`); the foreground is released first (see
  /// [releaseRecitationForeground]). Swiping a paused notification away comes
  /// here too (`onNotificationDeleted`).
  @override
  Future<void> stop() async {
    await commands?.stop();
    await super.stop();
  }

  /// Swiping the app away from the recents list changes nothing: it goes on
  /// playing, or stays paused with its notification, ready to resume. Only
  /// [stop] (the notification's stop button, a headset's stop key or the
  /// player) ends it.
  ///
  /// Why this holds, from the `audio_service` source: the service is a
  /// foreground service that lives apart from the activity, and the plugin
  /// only forwards the event here. The Dart side runs in the Flutter engine
  /// the service keeps warm, so the controller, its providers and this
  /// handler (none of which touch a widget or a `BuildContext`) go on. There
  /// are no timers: the place is saved from the player's position events.
  @override
  Future<void> onTaskRemoved() async {}
}
