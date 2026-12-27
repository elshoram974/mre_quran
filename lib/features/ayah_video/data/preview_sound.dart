import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../domain/video_timeline.dart';

/// Plays a video's recitation behind its preview, over and over. Tests
/// replace it.
abstract interface class PreviewSound {
  /// Gets [parts] ready to be heard one after another, from the start.
  Future<void> load(List<VoicePart> parts);

  /// Plays the sound of nature at [path] under the recitation whenever that
  /// plays, at [gain]; none when [path] is null.
  Future<void> under(String? path, double gain);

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

  // The recitation's player speaks for both to the phone.
  final AudioPlayer _nature = AudioPlayer(
    handleInterruptions: false,
    handleAudioSessionActivation: false,
  );
  String? _naturePath;
  late final StreamSubscription<bool> _follow = _player.playingStream.listen(
    (_) => _followVoice(),
  );

  void _followVoice() {
    if (_naturePath != null && _player.playing) {
      unawaited(_nature.play());
    } else {
      unawaited(_nature.pause());
    }
  }

  @override
  Future<void> under(String? path, double gain) async {
    await _nature.setVolume(gain);
    if (path == _naturePath) return;
    _naturePath = path;
    if (path != null) {
      await _nature.setLoopMode(LoopMode.one);
      await _nature.setFilePath(path);
    }
    // Another may have been chosen while this one was being read.
    if (path == _naturePath) _followVoice();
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
    await _nature.dispose();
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
