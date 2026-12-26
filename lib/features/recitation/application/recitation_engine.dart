import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:meta/meta.dart';

import '../data/heard_audio.dart';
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
  });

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

  bool _sameCuts(RecitationSource other) {
    if (other.start != start ||
        other.end != end ||
        other.lead != lead ||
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

/// How the sources given to an engine lie in the player's playlist, where one
/// with a lead takes two places. Every index and position outside the engine
/// is of a source, with its lead counted as its beginning.
class SourceLayout {
  /// The length of each source's lead, zero for none.
  final List<Duration> _leads = <Duration>[];

  /// How many sources there are.
  int get length => _leads.length;

  /// Forgets every source.
  void clear() => _leads.clear();

  /// Adds [source] after the last one.
  void add(RecitationSource source) =>
      _leads.add(source.lead?.length ?? Duration.zero);

  /// Keeps only the first [count] sources.
  void truncate(int count) {
    if (count < _leads.length) _leads.length = count;
  }

  int _places(int index) => _leads[index] == Duration.zero ? 1 : 2;

  /// The player's index where the source [index] starts.
  int placeOf(int index) {
    var place = 0;
    for (var i = 0; i < index && i < _leads.length; i++) {
      place += _places(i);
    }
    return place;
  }

  /// The source at the player's index [place], and whether that place is its
  /// lead.
  ({int index, bool isLead}) at(int place) {
    var first = 0;
    for (var i = 0; i < _leads.length; i++) {
      final places = _places(i);
      if (place < first + places) {
        return (index: i, isLead: places == 2 && place == first);
      }
      first += places;
    }
    return (index: _leads.length + place - first, isLead: false);
  }

  /// The position in a source of the player's [position] at [place].
  Duration positionAt(int? place, Duration position) {
    if (place == null) return position;
    final (:index, :isLead) = at(place);
    if (isLead || index >= _leads.length) return position;
    return position + _leads[index];
  }

  /// Where the player goes for [position] in the source [index].
  ({int place, Duration position}) target(int index, Duration position) {
    final place = placeOf(index);
    final lead = index < _leads.length ? _leads[index] : Duration.zero;
    if (lead == Duration.zero) return (place: place, position: position);
    return position < lead
        ? (place: place, position: position)
        : (place: place + 1, position: position - lead);
  }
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
  /// Creates the engine. [player] is for tests that bring their own.
  JustAudioRecitationEngine({AudioPlayer? player})
    : _player = player ?? AudioPlayer() {
    _stepOver = _player.positionStream.listen(_skipFrom);
  }

  final AudioPlayer _player;

  /// The stretches to step over, one list for each source of the playlist.
  final List<List<ClipSkip>> _skips = <List<ClipSkip>>[];
  final SourceLayout _layout = SourceLayout();
  late final StreamSubscription<Duration> _stepOver;

  /// Goes on from the end of the stretch the player is in, if it is in one.
  /// The player reports the position about every 200 ms, so a stretch starts
  /// in silence, not at a word. The position and the source are read together
  /// from the player, not taken from the event that woke this, which may be
  /// of the source before when one follows another.
  void _skipFrom(Duration reported) {
    final place = _player.currentIndex;
    if (place == null) return;
    final (:index, :isLead) = _layout.at(place);
    if (isLead || index >= _skips.length) return;
    final target = skipTarget(_skips[index], _player.position);
    if (target != null) unawaited(_player.seek(target));
  }

  /// The player's source of [source], clipped to the part that is played.
  @visibleForTesting
  static AudioSource toAudio(RecitationSource source) {
    final whole = switch (source) {
      FileRecitationSource(:final path) => AudioSource.file(path),
      NetworkRecitationSource(:final uri) => AudioSource.uri(uri),
    };
    final (start, end) = (source.start, source.end);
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
    await HeardAudio.open();
    try {
      _skips
        ..clear()
        ..add(source.skips);
      _layout
        ..clear()
        ..add(source);
      await _player.setAudioSources(_places(source));
    } on PlayerInterruptedException {
      throw const RecitationLoadSuperseded();
    }
  }

  @override
  Future<void> append(RecitationSource source) async {
    _skips.add(source.skips);
    _layout.add(source);
    await _player.addAudioSources(_places(source));
  }

  @override
  Future<void> removeAfter(int index) async {
    final length = _player.audioSources.length;
    final from = _layout.placeOf(index + 1);
    _layout.truncate(index + 1);
    if (from < length) {
      await _player.removeAudioSourceRange(from, length);
    }
    if (index + 1 < _skips.length) _skips.length = index + 1;
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position, {int? index}) {
    final current = _player.currentIndex;
    final of = index ?? (current == null ? null : _layout.at(current).index);
    if (of == null || of >= _layout.length) {
      return _player.seek(position, index: index);
    }
    final target = _layout.target(of, position);
    return _player.seek(target.position, index: target.place);
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Stream<Duration> get positionStream => _player.positionStream.map(
    (position) => _layout.positionAt(_player.currentIndex, position),
  );

  @override
  // A lead's own length is not the source's, so it is not said.
  Stream<Duration?> get durationStream => _player.durationStream
      .where((_) {
        final place = _player.currentIndex;
        return place == null || !_layout.at(place).isLead;
      })
      .map(
        (duration) => duration == null
            ? null
            : _layout.positionAt(_player.currentIndex, duration),
      );

  @override
  Stream<bool> get playingStream => _player.playingStream;

  @override
  Stream<RecitationEngineState> get stateStream =>
      _player.processingStateStream.map(
        (state) => switch (state) {
          ProcessingState.idle => RecitationEngineState.idle,
          ProcessingState.loading => RecitationEngineState.loading,
          ProcessingState.buffering => RecitationEngineState.buffering,
          ProcessingState.ready => RecitationEngineState.ready,
          ProcessingState.completed => RecitationEngineState.completed,
        },
      );

  @override
  Stream<int?> get indexStream => _player.currentIndexStream.map(
    (place) => place == null ? null : _layout.at(place).index,
  );

  @override
  Stream<RecitationEngineError> get errors => _player.errorStream.map(
    (error) => RecitationEngineError(
      error,
      index: switch (error.index) {
        final int place => _layout.at(place).index,
        null => null,
      },
    ),
  );

  @override
  Future<void> dispose() async {
    await _stepOver.cancel();
    await _player.dispose();
  }
}
