import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:meta/meta.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../domain/clip_skip.dart';

/// Something the engine can play: a saved file or a network address.
sealed class RecitationSource {
  /// Creates a source that plays from [start] to [end] and whose [skips] are
  /// stepped over while it plays.
  const RecitationSource({
    this.skips = const <ClipSkip>[],
    this.start,
    this.end,
    this.lead,
    this.goesOn = false,
    this.loadedTo,
  });

  /// Whether the recording is loaded on past [end], up to [loadedTo], for the
  /// sources that follow in it: one that starts where this ends is then heard
  /// with no join between them, only told apart by the time (D-254).
  final bool goesOn;

  /// Where what is loaded stops when it [goesOn]; null for the recording's end.
  final Duration? loadedTo;

  /// What is played just before this recording, as one with it: the first
  /// sound of its words, which the host left at the end of the file before it
  /// (D-251). Null for nearly every recording.
  final RecitationLead? lead;

  /// The stretches of this recording that are not played.
  final List<ClipSkip> skips;

  /// Where the recording is played from; null for its beginning.
  final Duration? start;

  /// Where it stops; null for its end.
  final Duration? end;

  /// Whether [other] plays from the same recording.
  bool sameRecording(RecitationSource other) => switch ((this, other)) {
    (
      FileRecitationSource(:final path),
      FileRecitationSource(path: final its),
    ) =>
      path == its,
    (
      NetworkRecitationSource(:final uri),
      NetworkRecitationSource(uri: final its),
    ) =>
      uri == its,
    _ => false,
  };

  /// Whether [next] is heard as this one going on: it starts where this ends,
  /// in what is loaded of the recording.
  bool runsInto(RecitationSource next) {
    final to = loadedTo;
    final its = next.end;
    return goesOn &&
        end != null &&
        next.start == end &&
        next.lead == null &&
        skips.isEmpty &&
        next.skips.isEmpty &&
        (to == null || (its != null && its <= to)) &&
        sameRecording(next);
  }

  bool _sameCuts(RecitationSource other) {
    if (other.start != start ||
        other.end != end ||
        other.lead != lead ||
        other.goesOn != goesOn ||
        other.loadedTo != loadedTo ||
        other.skips.length != skips.length) {
      return false;
    }
    for (var i = 0; i < skips.length; i++) {
      if (other.skips[i] != skips[i]) return false;
    }
    return true;
  }
}

/// A recording kept on the phone.
final class FileRecitationSource extends RecitationSource {
  /// Creates a source for the file at [path].
  const FileRecitationSource(
    this.path, {
    super.skips,
    super.start,
    super.end,
    super.lead,
    super.goesOn,
    super.loadedTo,
  });

  /// Absolute path of the file.
  final String path;

  @override
  bool operator ==(Object other) =>
      other is FileRecitationSource && other.path == path && _sameCuts(other);

  @override
  int get hashCode => Object.hash(path, skips.length, start, end, lead);
}

/// A recording streamed from the network.
final class NetworkRecitationSource extends RecitationSource {
  /// Creates a source for [uri].
  const NetworkRecitationSource(
    this.uri, {
    super.skips,
    super.start,
    super.end,
    super.lead,
    super.goesOn,
    super.loadedTo,
  });

  /// Where to stream it from.
  final Uri uri;

  @override
  bool operator ==(Object other) =>
      other is NetworkRecitationSource && other.uri == uri && _sameCuts(other);

  @override
  int get hashCode => Object.hash(uri, skips.length, start, end, lead);
}

/// A piece of another recording that opens one (D-251).
@immutable
class RecitationLead {
  /// Creates a lead of [length], played from [source].
  const RecitationLead(this.source, {required this.length});

  /// Where it is played from, already clipped.
  final RecitationSource source;

  /// How long it lasts.
  final Duration length;

  @override
  bool operator ==(Object other) =>
      other is RecitationLead &&
      other.source == source &&
      other.length == length;

  @override
  int get hashCode => Object.hash(source, length);
}

/// How the sources given to an engine lie in the player's playlist. One with a
/// lead takes two places; those that run on from the one before share its
/// place ([RecitationSource.runsInto]). Every index and position outside the
/// engine is of a source, with its lead counted as its beginning.
class SourceLayout {
  final List<_Laid> _laid = <_Laid>[];

  /// A place reached by a seek may be told a little before where it was asked
  /// for; it is still that source.
  static const Duration _early = Duration(milliseconds: 40);

  /// How many sources there are.
  int get length => _laid.length;

  /// Forgets every source.
  void clear() => _laid.clear();

  /// Adds [source] after the last one. Returns whether it runs on in the place
  /// of the one before, so the player needs nothing for it.
  bool add(RecitationSource source) {
    final before = _laid.lastOrNull;
    if (before != null && _runs(before, source)) {
      _laid.add(_Laid(source, before.place, before.opener));
      return true;
    }
    final place = before == null ? 0 : before.place + 1;
    _laid.add(_Laid(source, source.lead == null ? place : place + 1, source));
    return false;
  }

  /// What is loaded in a place is what the source that opened it asked for.
  static bool _runs(_Laid before, RecitationSource next) {
    final to = before.opener.loadedTo;
    final its = next.end;
    return before.opener.goesOn &&
        before.source.runsInto(next) &&
        (to == null || (its != null && its <= to));
  }

  /// Keeps only the first [count] sources.
  void truncate(int count) {
    if (count < _laid.length) _laid.length = count;
  }

  /// How many places the sources take.
  int get places => _laid.isEmpty ? 0 : _laid.last.place + 1;

  /// The player's index where the source [index] starts, its lead's if it has
  /// one.
  int placeOf(int index) {
    if (index >= _laid.length) return places + index - _laid.length;
    final laid = _laid[index];
    return laid.source.lead == null ? laid.place : laid.place - 1;
  }

  /// The source at [position] of the player's index [place], and whether that
  /// place is its lead.
  ({int index, bool isLead}) at(
    int place, [
    Duration position = Duration.zero,
  ]) {
    ({int index, bool isLead})? found;
    for (var i = 0; i < _laid.length; i++) {
      final laid = _laid[i];
      if (laid.place > place) {
        // Between two sources' places lies only the lead of the second.
        return found ?? (index: i, isLead: true);
      }
      if (laid.place < place) continue;
      if (found == null || laid.offset <= position + _early) {
        found = (index: i, isLead: false);
      }
    }
    return found ?? (index: _laid.length + place - places, isLead: false);
  }

  /// The position in the source [index] of the player's [position] at [place].
  Duration positionIn(int index, int place, Duration position) {
    if (index >= _laid.length) return position;
    final laid = _laid[index];
    if (place != laid.place) return position;
    final own = position - laid.offset;
    return (own.isNegative ? Duration.zero : own) +
        (laid.source.lead?.length ?? Duration.zero);
  }

  /// The position in a source of the player's [position] at [place].
  Duration positionAt(int? place, Duration position) => place == null
      ? position
      : positionIn(at(place, position).index, place, position);

  /// Where the player goes for [position] in the source [index].
  ({int place, Duration position}) target(int index, Duration position) {
    if (index >= _laid.length) {
      return (place: placeOf(index), position: position);
    }
    final laid = _laid[index];
    final lead = laid.source.lead?.length ?? Duration.zero;
    return position < lead
        ? (place: laid.place - 1, position: position)
        : (place: laid.place, position: position - lead + laid.offset);
  }

  /// How long the source [index] is when the player's place is [placeLength]
  /// long, its lead counted; null while that is not known.
  Duration? lengthOf(int index, Duration? placeLength) {
    if (placeLength == null || index >= _laid.length) return placeLength;
    final laid = _laid[index];
    final lead = laid.source.lead?.length ?? Duration.zero;
    if (!laid.opener.goesOn) return placeLength + lead;
    final end = laid.source.end;
    if (end != null) return end - (laid.source.start ?? Duration.zero);
    final rest = placeLength - laid.offset;
    return rest.isNegative ? null : rest;
  }

  /// Where in its place the source [index] ends while the player would go on:
  /// into the next source when [runsOn], else into what is not to be played.
  /// Null when the place ends with it.
  ({Duration at, bool runsOn})? edgeOf(int index) {
    if (index >= _laid.length) return null;
    final laid = _laid[index];
    final end = laid.source.end;
    if (!laid.opener.goesOn || end == null) return null;
    final runsOn =
        index + 1 < _laid.length && _laid[index + 1].place == laid.place;
    if (!runsOn && end == laid.opener.loadedTo) return null;
    return (at: end - (laid.opener.start ?? Duration.zero), runsOn: runsOn);
  }
}

/// A source in the player's playlist: at [place], which [opener] opened.
class _Laid {
  const _Laid(this.source, this.place, this.opener);

  final RecitationSource source;
  final int place;
  final RecitationSource opener;

  /// Where the source starts in its place.
  Duration get offset =>
      (source.start ?? Duration.zero) - (opener.start ?? Duration.zero);
}

/// Where the engine is in loading and playing its sources.
enum RecitationEngineState {
  /// Nothing loaded.
  idle,

  /// Loading the source.
  loading,

  /// Waiting for data.
  buffering,

  /// Can play.
  ready,

  /// The last source has ended.
  completed,
}

/// A load that another load or a stop replaced before it finished. Not a
/// failure: whoever asked for the newer one is waiting on that.
class RecitationLoadSuperseded implements Exception {
  /// Creates the exception.
  const RecitationLoadSuperseded();

  @override
  String toString() => 'RecitationLoadSuperseded()';
}

/// A playback failure.
class RecitationEngineError {
  /// Creates the error; [index] is the playlist position that failed, when
  /// the player says.
  const RecitationEngineError(this.cause, {this.index});

  /// What went wrong.
  final Object cause;

  /// The playlist position that failed, or null when unknown.
  final int? index;
}

/// The thin seam over the audio player, so tests need no platform.
///
/// It plays a playlist: [setSource] replaces it with one source, [append]
/// adds the next one so the change is gapless.
abstract interface class RecitationEngine {
  /// Replaces the playlist with [source] and loads it, paused.
  ///
  /// Throws when the source cannot be loaded, or [RecitationLoadSuperseded]
  /// when a newer load or [stop] replaced it first.
  Future<void> setSource(RecitationSource source);

  /// Adds [source] after the last one.
  Future<void> append(RecitationSource source);

  /// Drops every source after playlist position [index], so what is loaded
  /// ahead can be loaded again. The current one keeps playing.
  Future<void> removeAfter(int index);

  /// Starts or resumes playing.
  Future<void> play();

  /// Pauses, keeping the place.
  Future<void> pause();

  /// Moves to [position] in the source at playlist [index], or in the current
  /// one when null.
  Future<void> seek(Duration position, {int? index});

  /// Stops and drops the playlist.
  Future<void> stop();

  /// Sets the speed, 1.0 being normal.
  Future<void> setSpeed(double speed);

  /// Sets the volume, 0 (silent) to 1 (full).
  Future<void> setVolume(double volume);

  /// Where the current source is.
  Stream<Duration> get positionStream;

  /// How long the current source is, when known.
  Stream<Duration?> get durationStream;

  /// Whether it is playing (or about to, once data arrives).
  Stream<bool> get playingStream;

  /// The loading and playing state.
  Stream<RecitationEngineState> get stateStream;

  /// The playlist index now playing; changes at each gapless step.
  Stream<int?> get indexStream;

  /// Playback failures, for example a stream that cannot be reached.
  Stream<RecitationEngineError> get errors;

  /// Frees the player.
  Future<void> dispose();
}

/// [RecitationEngine] over `just_audio`.
class JustAudioRecitationEngine implements RecitationEngine {
  /// Creates the engine; [prepare] is awaited before the first recording is
  /// loaded. [player] is for tests that bring their own.
  JustAudioRecitationEngine({AudioPlayer? player, this._prepare})
    : _player = player ?? AudioPlayer() {
    _subscriptions
      ..add(_player.positionStream.listen(_onPosition))
      ..add(_player.currentIndexStream.listen((_) => _follow()))
      ..add(_player.durationStream.listen(_onDuration))
      ..add(_player.playingStream.listen((_) => _watchEdge()))
      ..add(_player.speedStream.listen((_) => _watchEdge()));
  }

  final AudioPlayer _player;

  final Future<void> Function()? _prepare;

  /// Done when the player is ready to load: told what to keep of what it
  /// streams (D-253). Without that it still plays, so a failure is only noted.
  late final Future<void> _ready = () async {
    try {
      await _prepare?.call();
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Recitation could not be prepared');
    }
  }();
  final SourceLayout _layout = SourceLayout();

  /// The stretches to step over, one list for each source.
  final List<List<ClipSkip>> _skips = <List<ClipSkip>>[];
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];

  // Synchronous, so that a listener hears of a new source before a position
  // in it.
  final StreamController<int?> _indexes = StreamController<int?>.broadcast(
    sync: true,
  );
  final StreamController<Duration> _positions =
      StreamController<Duration>.broadcast(sync: true);
  final StreamController<Duration?> _durations =
      StreamController<Duration?>.broadcast(sync: true);
  final StreamController<RecitationEngineState> _stopped =
      StreamController<RecitationEngineState>.broadcast(sync: true);

  /// The source being played.
  int? _index;

  /// Fires where the source being played ends inside its place: the player
  /// tells its position every 200 ms, too seldom for the ayah shown to change
  /// with the voice.
  Timer? _edge;

  /// Bumped by whatever replaces or moves what plays, so that a stop at an
  /// edge that was waiting does nothing.
  int _moves = 0;
  bool _leaving = false;

  /// While a load replaces the playlist: what the player says meanwhile is of
  /// the one before.
  bool _loading = false;

  /// Closer than this to an edge is at it.
  static const Duration _atEdge = Duration(milliseconds: 5);

  /// An edge nearer than this is timed; a farther one waits for the next
  /// position.
  static const Duration _watchWithin = Duration(milliseconds: 600);

  void _onPosition(Duration reported) {
    if (_loading) return;
    _follow();
    final place = _player.currentIndex;
    final index = _index;
    if (place == null || index == null || index >= _layout.length) {
      _positions.add(reported);
      return;
    }
    _positions.add(_layout.positionIn(index, place, _player.position));
    _stepOver(place, index);
  }

  /// Goes on from the end of the stretch the player is in, if it is in one.
  /// The player reports the position about every 200 ms, so a stretch starts
  /// in silence, not at a word. The position and the source are read together
  /// from the player, not taken from the event that woke this, which may be
  /// of the source before when one follows another.
  void _stepOver(int place, int index) {
    if (index >= _skips.length || _layout.at(place).isLead) return;
    final target = skipTarget(_skips[index], _player.position);
    if (target != null) unawaited(_player.seek(target));
  }

  /// Tells which source is being played when it is another one, and leaves the
  /// place where what is to be played of it ends.
  void _follow() {
    if (_loading) return;
    final place = _player.currentIndex;
    if (place == null) {
      _tellIndex(null);
      return;
    }
    if (_layout.length == 0) return;
    final position = _player.position;
    final now = _layout.at(place, position);
    _tellIndex(now.index);
    final edge = _layout.edgeOf(now.index);
    if (edge != null && !edge.runsOn && position >= edge.at - _atEdge) {
      unawaited(_leave(now.index));
      return;
    }
    _watchEdge();
  }

  void _tellIndex(int? index) {
    if (index == _index) return;
    _index = index;
    _indexes.add(index);
    // The player's own length does not change inside a place.
    final length = index == null ? null : _lengthNow(index);
    if (length != null) _durations.add(length);
  }

  Duration? _lengthNow(int index) {
    final place = _player.currentIndex;
    if (place == null || _layout.at(place).isLead) return null;
    return _layout.lengthOf(index, _player.duration);
  }

  void _onDuration(Duration? duration) {
    final place = _player.currentIndex;
    if (place == null || _layout.length == 0) {
      _durations.add(duration);
      return;
    }
    // A lead's own length is not the source's, so it is not said.
    if (_layout.at(place).isLead) return;
    _follow();
    _durations.add(_layout.lengthOf(_index ?? 0, duration));
  }

  void _watchEdge() {
    _edge?.cancel();
    _edge = null;
    final index = _index;
    if (_loading || index == null || !_player.playing) return;
    final edge = _layout.edgeOf(index);
    if (edge == null) return;
    final left = (edge.at - _player.position) * (1 / _player.speed);
    if (left > _watchWithin) return;
    _edge = Timer(left.isNegative ? Duration.zero : left, _follow);
  }

  /// The source [index] has ended but its place goes on: goes to the source
  /// after it or, when none is loaded, stops as at the end of the playlist.
  Future<void> _leave(int index) async {
    if (_leaving || !_player.playing) return;
    _leaving = true;
    final move = _moves;
    try {
      if (index + 1 < _layout.length) {
        final next = _layout.target(index + 1, Duration.zero);
        await _player.seek(next.position, index: next.place);
        return;
      }
      await _player.pause();
      if (move == _moves) _stopped.add(RecitationEngineState.completed);
    } finally {
      _leaving = false;
    }
  }

  /// The player's source of [source], clipped to the part that is played, or
  /// that is loaded when it goes on.
  @visibleForTesting
  static AudioSource toAudio(RecitationSource source) {
    final whole = switch (source) {
      FileRecitationSource(:final path) => AudioSource.file(path),
      NetworkRecitationSource(:final uri) => AudioSource.uri(uri),
    };
    final start = source.start;
    final end = source.goesOn ? source.loadedTo : source.end;
    return start == null && end == null
        ? whole
        : ClippingAudioSource(child: whole, start: start, end: end);
  }

  static List<AudioSource> _places(RecitationSource source) => <AudioSource>[
    if (source.lead case final lead?) toAudio(lead.source),
    toAudio(source),
  ];

  @override
  Future<void> setSource(RecitationSource source) async {
    final move = ++_moves;
    await _ready;
    // Another load or a stop came while the cache was being opened.
    if (move != _moves) throw const RecitationLoadSuperseded();
    try {
      _edge?.cancel();
      _skips
        ..clear()
        ..add(source.skips);
      _layout
        ..clear()
        ..add(source);
      _index = null;
      _loading = true;
      await _player.setAudioSources(_places(source));
    } on PlayerInterruptedException {
      throw const RecitationLoadSuperseded();
    } finally {
      if (move == _moves) {
        _loading = false;
        _follow();
      }
    }
  }

  @override
  Future<void> append(RecitationSource source) async {
    _skips.add(source.skips);
    if (_layout.add(source)) {
      _follow();
      return;
    }
    await _player.addAudioSources(_places(source));
    _follow();
  }

  @override
  Future<void> removeAfter(int index) async {
    final length = _player.audioSources.length;
    if (index + 1 < _skips.length) _skips.length = index + 1;
    _layout.truncate(index + 1);
    final from = _layout.places;
    if (from < length) {
      await _player.removeAudioSourceRange(from, length);
    }
    _follow();
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position, {int? index}) async {
    _moves++;
    final of = index ?? _index;
    if (of == null || of >= _layout.length) {
      return _player.seek(position, index: index);
    }
    final target = _layout.target(of, position);
    await _player.seek(target.position, index: target.place);
    _follow();
  }

  @override
  Future<void> stop() {
    _moves++;
    _loading = false;
    _edge?.cancel();
    return _player.stop();
  }

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Stream<Duration> get positionStream => _positions.stream;

  @override
  Stream<Duration?> get durationStream => _durations.stream;

  @override
  Stream<bool> get playingStream => _player.playingStream;

  @override
  Stream<RecitationEngineState> get stateStream => _states;

  late final Stream<RecitationEngineState> _states = Stream.multi((out) {
    final states = _player.processingStateStream.listen(
      (state) => out.addSync(switch (state) {
        ProcessingState.idle => RecitationEngineState.idle,
        ProcessingState.loading => RecitationEngineState.loading,
        ProcessingState.buffering => RecitationEngineState.buffering,
        ProcessingState.ready => RecitationEngineState.ready,
        ProcessingState.completed => RecitationEngineState.completed,
      }),
    );
    final stops = _stopped.stream.listen(out.addSync);
    out.onCancel = () async {
      await states.cancel();
      await stops.cancel();
    };
  });

  @override
  Stream<int?> get indexStream => _indexes.stream;

  @override
  Stream<RecitationEngineError> get errors => _player.errorStream.map(
    (error) => RecitationEngineError(
      error,
      index: switch (error.index) {
        null => null,
        final int place when place == _player.currentIndex =>
          _index ?? _layout.at(place).index,
        final int place => _layout.at(place).index,
      },
    ),
  );

  @override
  Future<void> dispose() async {
    _edge?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _player.dispose();
    await _indexes.close();
    await _positions.close();
    await _durations.close();
    await _stopped.close();
  }
}
