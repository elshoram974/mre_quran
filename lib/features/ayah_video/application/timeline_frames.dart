import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ayah_video_providers.dart';

/// A moment of a film, as the timeline shows it.
typedef FilmMoment = ({String path, int ms});

/// The small frames along the timeline: a few are read at a time, the newest
/// asked for first, and the last ones seen are kept.
class TimelineFrames extends ChangeNotifier {
  /// Creates the frames, read with [read].
  TimelineFrames(this.read);

  /// Reads one frame.
  final Future<Uint8List?> Function(FilmMoment at) read;

  /// The longest side of a frame.
  static const int side = 160;

  static const int _atOnce = 3;
  static const int _kept = 200;
  static const int _waiting = 40;

  final LinkedHashMap<FilmMoment, Uint8List?> _done = LinkedHashMap();
  final List<FilmMoment> _asked = [];
  final Set<FilmMoment> _reading = {};
  bool _gone = false;

  /// The frame at [at], or while it is being read the nearest one of the same
  /// film; null when there is none yet.
  Uint8List? frame(FilmMoment at) {
    if (_done.containsKey(at)) {
      final kept = _done.remove(at);
      _done[at] = kept;
      if (kept != null) return kept;
    } else {
      _ask(at);
    }
    Uint8List? near;
    var apart = 1 << 62;
    for (final MapEntry(:key, :value) in _done.entries) {
      final by = (key.ms - at.ms).abs();
      if (value != null && key.path == at.path && by < apart) {
        near = value;
        apart = by;
      }
    }
    return near;
  }

  void _ask(FilmMoment at) {
    if (_reading.contains(at)) return;
    _asked
      ..remove(at)
      ..add(at);
    // What has long scrolled away is not worth reading.
    if (_asked.length > _waiting) _asked.removeAt(0);
    scheduleMicrotask(_next);
  }

  Future<void> _next() async {
    if (_gone || _reading.length >= _atOnce || _asked.isEmpty) return;
    final at = _asked.removeLast();
    _reading.add(at);
    Uint8List? frame;
    try {
      frame = await read(at);
    } on Object {
      // A film that cannot be read keeps its plain tile.
      frame = null;
    }
    _reading.remove(at);
    if (_gone) return;
    _done[at] = frame;
    while (_done.length > _kept) {
      _done.remove(_done.keys.first);
    }
    notifyListeners();
    unawaited(_next());
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }
}

/// The frames of the timeline on show.
final timelineFramesProvider = Provider.autoDispose<TimelineFrames>((ref) {
  final exporter = ref.watch(videoExporterProvider);
  final frames = TimelineFrames(
    // The nearest frame the film can give at once: a sample, not the very
    // moment, so that the strip fills quickly.
    (at) => exporter.filmFrame(at.path, at.ms),
  );
  ref.onDispose(frames.dispose);
  return frames;
});

/// How long the film at a path is.
final filmLengthProvider = FutureProvider.autoDispose.family<int?, String>(
  (ref, path) => ref.watch(videoExporterProvider).filmLength(path),
);
