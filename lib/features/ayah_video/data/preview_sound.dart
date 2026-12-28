import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../domain/video_sound.dart';
import '../domain/video_timeline.dart';

/// The sound of the film of the person's own now shown, from [startMs] to
/// [endMs] (0: its end), and what it is multiplied by.
typedef FilmSound = ({String path, int startMs, int endMs, double gain});

/// Plays a video's recitation behind its preview, over and over. Tests
/// replace it.
abstract interface class PreviewSound {
  /// Gets [parts] ready to be heard one after another, from the start.
  Future<void> load(List<VoicePart> parts);

  /// Plays [sounds], and the sound of [film], under the recitation whenever
  /// that plays.
  Future<void> under(List<NatureSound> sounds, {FilmSound? film});

  /// Plays from where it is.
  void play();

  /// Stops where it is.
  Future<void> pause();

  /// Goes to [ms] of the video.
  Future<void> seek(int ms);

  /// Whether it is playing now.
  bool get playing;

  /// Told each time it starts or stops.
  Stream<bool> get playingChanges;

  /// Where it is, in milliseconds of the video.
  int get positionMs;

  /// Lets go of the player.
  Future<void> dispose();
}

/// The phone's player.
class PlayerPreviewSound implements PreviewSound {
  /// Creates the player.
  PlayerPreviewSound() {
    _follow;
  }

  final AudioPlayer _player = AudioPlayer();

  /// A player for each sound of nature, by its file.
  final Map<String, AudioPlayer> _nature = {};
  late final StreamSubscription<bool> _follow = _player.playingStream.listen(
    (_) => _followVoice(),
  );

  AudioPlayer? _film;
  (String, int, int)? _filmOf;

  void _followVoice() {
    for (final nature in [..._nature.values, ?_film]) {
      unawaited(_player.playing ? nature.play() : nature.pause());
    }
  }

  @override
  Future<void> under(List<NatureSound> sounds, {FilmSound? film}) async {
    unawaited(_hear(film));
    final paths = {for (final sound in sounds) sound.path};
    for (final gone in _nature.keys.toSet().difference(paths)) {
      unawaited(_nature.remove(gone)!.dispose());
    }
    await Future.wait([
      for (final (:path, :gain) in sounds)
        if (_nature[path] case final there?)
          there.setVolume(gain)
        else
          _open(path, gain),
    ]);
  }

  // The recitation's player speaks for all of them to the phone.
  static AudioPlayer _quiet() => AudioPlayer(
    handleInterruptions: false,
    handleAudioSessionActivation: false,
  );

  Future<void> _hear(FilmSound? film) async {
    final of = film == null || film.gain <= 0
        ? null
        : (film.path, film.startMs, film.endMs);
    if (of == _filmOf) {
      if (of != null) await _film?.setVolume(film!.gain);
      return;
    }
    _filmOf = of;
    unawaited(_film?.dispose());
    _film = null;
    if (of == null) return;
    final player = _film = _quiet();
    try {
      await player.setVolume(film!.gain);
      await player.setLoopMode(LoopMode.one);
      final whole = ProgressiveAudioSource(Uri.file(film.path));
      await player.setAudioSource(
        film.endMs > 0
            ? ClippingAudioSource(
                child: whole,
                start: Duration(milliseconds: film.startMs),
                end: Duration(milliseconds: film.endMs),
              )
            : whole,
      );
    } on Object {
      // A film with no sound, or one the player cannot read, is only silent.
      return;
    }
    if (_film == player) _followVoice();
  }

  Future<void> _open(String path, double gain) async {
    final player = _nature[path] = _quiet();
    await player.setVolume(gain);
    await player.setLoopMode(LoopMode.one);
    await player.setFilePath(path);
    // It may have been taken off while it was being read.
    if (_nature[path] == player) _followVoice();
  }

  /// Where each part begins in the video.
  List<int> _starts = const [0];

  @override
  Future<void> load(List<VoicePart> parts) async {
    var at = 0;
    _starts = [
      for (final part in parts)
        (at += part.endMs - part.startMs) - (part.endMs - part.startMs),
    ];
    await _player.setLoopMode(LoopMode.all);
    await _player.setAudioSources([
      for (final part in parts)
        ClippingAudioSource(
          child: ProgressiveAudioSource(Uri.file(part.path)),
          start: Duration(milliseconds: part.startMs),
          end: Duration(milliseconds: part.endMs),
        ),
    ]);
  }

  @override
  void play() => unawaited(_player.play());

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(int ms) {
    var index = _starts.lastIndexWhere((start) => start <= ms);
    if (index < 0) index = 0;
    return _player.seek(
      Duration(milliseconds: ms - _starts[index]),
      index: index,
    );
  }

  @override
  bool get playing => _player.playing;

  @override
  Stream<bool> get playingChanges => _player.playingStream;

  @override
  int get positionMs {
    final index = (_player.currentIndex ?? 0).clamp(0, _starts.length - 1);
    return _starts[index] + _player.position.inMilliseconds;
  }

  @override
  Future<void> dispose() async {
    await _follow.cancel();
    final nature = [..._nature.values, ?_film];
    _nature.clear();
    _film = null;
    _filmOf = null;
    await Future.wait([for (final player in nature) player.dispose()]);
    await _player.dispose();
  }

  /// How long the recording at [path] is, or null when it cannot be read.
  static Future<Duration?> measure(String path) async {
    final player = AudioPlayer();
    try {
      return await player.setFilePath(path);
    } on PlayerException {
      return null;
    } finally {
      await player.dispose();
    }
  }
}
