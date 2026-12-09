import 'dart:async';

import 'package:mre_quran/features/recitation/application/recitation_engine.dart';

/// A [RecitationEngine] that plays nothing and lets a test drive its streams.
class FakeRecitationEngine implements RecitationEngine {
  final _position = StreamController<Duration>.broadcast(sync: true);
  final _duration = StreamController<Duration?>.broadcast(sync: true);
  final _playing = StreamController<bool>.broadcast(sync: true);
  final _state = StreamController<RecitationEngineState>.broadcast(sync: true);
  final _index = StreamController<int?>.broadcast(sync: true);
  final _errors = StreamController<RecitationEngineError>.broadcast(sync: true);

  /// The playlist now loaded.
  final List<RecitationSource> playlist = <RecitationSource>[];

  /// Every source given to [setSource], in order.
  final List<RecitationSource> setCalls = <RecitationSource>[];

  /// Sources that fail to load, by network address host/path or file path.
  bool Function(RecitationSource source)? failWhen;

  bool isPlaying = false;
  double speed = 1;
  Duration? lastSeek;
  int? lastSeekIndex;
  int stopCalls = 0;

  /// Holds [setSource] back until completed, when set.
  Completer<void>? loadGate;

  /// Holds [append] back until completed, when set.
  Completer<void>? appendGate;

  /// Thrown by [append], when set.
  Object? appendError;

  int _loadId = 0;

  @override
  Future<void> setSource(RecitationSource source) async {
    final id = ++_loadId;
    setCalls.add(source);
    await loadGate?.future;
    if (id != _loadId) throw const RecitationLoadSuperseded();
    playlist
      ..clear()
      ..add(source);
    if (failWhen?.call(source) ?? false) {
      throw StateError('cannot load');
    }
    _index.add(0);
    _state.add(RecitationEngineState.ready);
  }

  @override
  Future<void> append(RecitationSource source) async {
    await appendGate?.future;
    final error = appendError;
    if (error != null) throw error;
    playlist.add(source);
  }

  /// Every [removeAfter] index, in order.
  final List<int> removedAfter = <int>[];

  @override
  Future<void> removeAfter(int index) async {
    removedAfter.add(index);
    if (index + 1 < playlist.length) {
      playlist.removeRange(index + 1, playlist.length);
    }
  }

  @override
  Future<void> play() async {
    isPlaying = true;
    _playing.add(true);
  }

  @override
  Future<void> pause() async {
    isPlaying = false;
    _playing.add(false);
  }

  /// Holds [seek] back until completed, when set.
  Completer<void>? seekGate;

  @override
  Future<void> seek(Duration position, {int? index}) async {
    await seekGate?.future;
    lastSeek = position;
    lastSeekIndex = index;
    if (index != null) _index.add(index);
  }

  @override
  Future<void> stop() async {
    _loadId++;
    stopCalls++;
    isPlaying = false;
    playlist.clear();
    _playing.add(false);
  }

  @override
  Future<void> setSpeed(double speed) async => this.speed = speed;

  /// The volume now set, and every volume set in order.
  double volume = 1;
  final List<double> volumes = <double>[];

  @override
  Future<void> setVolume(double volume) async {
    this.volume = volume;
    volumes.add(volume);
  }

  /// The engine moves on to playlist position [index] by itself.
  void stepTo(int index) => _index.add(index);

  /// The last source of the playlist ended.
  void finish() => _state.add(RecitationEngineState.completed);

  /// The engine is waiting for data.
  void buffering() => _state.add(RecitationEngineState.buffering);

  /// The engine can play again.
  void ready() => _state.add(RecitationEngineState.ready);

  /// Reports a playback failure.
  void fail(Object error, {int? index}) =>
      _errors.add(RecitationEngineError(error, index: index));

  /// Reports the playing position.
  void tick(Duration position) => _position.add(position);

  /// Reports the length of the current source.
  void length(Duration? duration) => _duration.add(duration);

  @override
  Stream<Duration> get positionStream => _position.stream;
  @override
  Stream<Duration?> get durationStream => _duration.stream;
  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<RecitationEngineState> get stateStream => _state.stream;
  @override
  Stream<int?> get indexStream => _index.stream;
  @override
  Stream<RecitationEngineError> get errors => _errors.stream;

  @override
  Future<void> dispose() async {}
}
