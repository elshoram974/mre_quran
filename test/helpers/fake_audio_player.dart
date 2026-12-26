import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

/// An [AudioPlayer] that plays silence by the test's clock (`fakeAsync`), so
/// what an engine makes of the time can be tested. Like the real one it tells
/// its position every 200 ms.
class FakeAudioPlayer extends Fake implements AudioPlayer {
  /// Creates a player whose every recording lasts [recordingLength].
  FakeAudioPlayer({
    this.recordingLength = const Duration(minutes: 10),
    this.byHand = false,
  });

  /// Whether the time passes only by [advance], not by the clock.
  final bool byHand;

  /// How long each recording is before it is clipped.
  final Duration recordingLength;

  final _positions = StreamController<Duration>.broadcast(sync: true);
  final _indexes = StreamController<int?>.broadcast(sync: true);
  final _durations = StreamController<Duration?>.broadcast(sync: true);
  final _playings = StreamController<bool>.broadcast(sync: true);
  final _speeds = StreamController<double>.broadcast(sync: true);
  final _states = StreamController<ProcessingState>.broadcast(sync: true);

  final List<AudioSource> _sources = <AudioSource>[];

  /// Every seek asked for: the place and the position in it.
  final List<(int?, Duration?)> seeks = <(int?, Duration?)>[];

  /// What was heard, as stretches of the recordings: one for each time the
  /// sound had to start anew.
  final List<(Duration, Duration)> heard = <(Duration, Duration)>[];

  int _index = 0;
  Duration _position = Duration.zero;
  bool _playing = false;
  double _speed = 1;
  Timer? _tick;

  static const Duration _step = Duration(milliseconds: 5);
  int _sinceTold = 0;

  Duration _startOf(int i) => switch (_sources[i]) {
    ClippingAudioSource(:final start) => start ?? Duration.zero,
    _ => Duration.zero,
  };

  Duration _lengthOf(int i) => switch (_sources[i]) {
    ClippingAudioSource(:final end) => (end ?? recordingLength) - _startOf(i),
    _ => recordingLength,
  };

  void _hear() =>
      heard.add((_startOf(_index) + _position, _startOf(_index) + _position));

  /// Plays on for [time] at once, telling the position as it goes.
  void advance(Duration time) {
    for (var i = 0; i < time.inMilliseconds ~/ _step.inMilliseconds; i++) {
      _onTick();
    }
  }

  void _onTick() {
    _position += _step * _speed;
    heard.last = (heard.last.$1, _startOf(_index) + _position);
    if (_position >= _lengthOf(_index)) {
      if (_index + 1 >= _sources.length) {
        _tick?.cancel();
        _states.add(ProcessingState.completed);
        return;
      }
      _index++;
      _position = Duration.zero;
      _hear();
      _indexes.add(_index);
      _durations.add(duration);
    }
    if (++_sinceTold >= 40) {
      _sinceTold = 0;
      _positions.add(_position);
    }
  }

  void _run() {
    _tick?.cancel();
    if (!_playing || _sources.isEmpty) return;
    _hear();
    if (!byHand) _tick = Timer.periodic(_step, (_) => _onTick());
  }

  @override
  int? get currentIndex => _sources.isEmpty ? null : _index;
  @override
  Duration get position => _position;
  @override
  Duration? get duration => _sources.isEmpty ? null : _lengthOf(_index);
  @override
  bool get playing => _playing;
  @override
  double get speed => _speed;
  @override
  List<AudioSource> get audioSources => List.unmodifiable(_sources);
  @override
  Stream<Duration> get positionStream => _positions.stream;
  @override
  Stream<int?> get currentIndexStream => _indexes.stream;
  @override
  Stream<Duration?> get durationStream => _durations.stream;
  @override
  Stream<bool> get playingStream => _playings.stream;
  @override
  Stream<double> get speedStream => _speeds.stream;
  @override
  Stream<ProcessingState> get processingStateStream => _states.stream;
  @override
  Stream<PlayerException> get errorStream => const Stream.empty();

  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> audioSources, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
    ShuffleOrder? shuffleOrder,
  }) async {
    _tick?.cancel();
    // The player still says where it was in what it played before.
    _positions.add(_position);
    if (!byHand) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    _sources
      ..clear()
      ..addAll(audioSources);
    _index = 0;
    _position = Duration.zero;
    _indexes.add(0);
    _durations.add(duration);
    _run();
    return duration;
  }

  @override
  Future<void> addAudioSources(List<AudioSource> audioSources) async =>
      _sources.addAll(audioSources);

  @override
  Future<void> removeAudioSourceRange(int start, int end) async =>
      _sources.removeRange(start, end);

  @override
  Future<void> play() async {
    _playing = true;
    _playings.add(true);
    _run();
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _tick?.cancel();
    _playings.add(false);
  }

  @override
  Future<void> stop() => pause();

  @override
  Future<void> seek(Duration? position, {int? index}) async {
    seeks.add((index, position));
    final moved = index != null && index != _index;
    _index = index ?? _index;
    _position = position ?? Duration.zero;
    if (moved) {
      _indexes.add(_index);
      _durations.add(duration);
    }
    _positions.add(_position);
    _run();
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    _speeds.add(speed);
  }

  @override
  Future<void> dispose() async => _tick?.cancel();
}
