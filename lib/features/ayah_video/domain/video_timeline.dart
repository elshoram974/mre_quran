import 'package:meta/meta.dart';

import '../../quran_index/domain/quran_metadata.dart';
import 'word_times.dart';

/// A stretch of a recording on the phone, heard in a video.
typedef VoicePart = ({String path, int startMs, int endMs});

/// One ayah as it is recited: the stretches heard for it, one after another,
/// and when each of its words is said, counted from the first of them.
typedef RecitedAyah = ({
  AyahRef ref,
  List<String> words,
  List<VoicePart> parts,
  WordTimes times,
});

/// The words and the voice of a video, on one clock.
@immutable
class VideoTimeline {
  /// Creates a timeline.
  const VideoTimeline({
    required this.words,
    required this.starts,
    required this.parts,
    required this.totalMs,
    required this.ayahStarts,
  });

  /// Sets [ayahs] one after another, from word [firstWord] of the first to
  /// word [lastWord] of the last (its end when null). The silence a recording
  /// ends with is left out, past a breath.
  factory VideoTimeline.of(
    List<RecitedAyah> ayahs, {
    int firstWord = 0,
    int? lastWord,
  }) {
    final words = <String>[];
    final starts = <int>[];
    final parts = <VoicePart>[];
    final ayahStarts = <int>{};
    var at = 0;
    for (final (index, ayah) in ayahs.indexed) {
      final count = ayah.words.length;
      final from = index == 0 ? firstWord.clamp(0, count - 1) : 0;
      final to = index == ayahs.length - 1 && lastWord != null
          ? lastWord.clamp(from, count - 1)
          : count - 1;
      final length = ayah.parts.fold(0, (sum, p) => sum + p.endMs - p.startMs);
      final open = from == 0
          ? 0
          : (ayah.times.starts[from] - _early).clamp(0, length);
      final close = to == count - 1
          ? (ayah.times.end + _breath).clamp(open, length)
          : (ayah.times.starts[to + 1] - _early).clamp(open, length);
      ayahStarts.add(words.length);
      for (var i = from; i <= to; i++) {
        words.add(ayah.words[i]);
        starts.add(at + (ayah.times.starts[i] - open).clamp(0, close - open));
      }
      parts.addAll(_cut(ayah.parts, open, close));
      at += close - open;
    }
    return VideoTimeline(
      words: words,
      starts: starts,
      parts: parts,
      totalMs: at,
      ayahStarts: ayahStarts,
    );
  }

  /// A word is cut in just before it is heard.
  static const int _early = 60;

  /// What is left of the silence after an ayah.
  static const int _breath = 700;

  /// The stretches of [parts] between [open] and [close], counted over them.
  static Iterable<VoicePart> _cut(
    List<VoicePart> parts,
    int open,
    int close,
  ) sync* {
    var at = 0;
    for (final part in parts) {
      final length = part.endMs - part.startMs;
      final from = (open - at).clamp(0, length);
      final to = (close - at).clamp(0, length);
      if (to > from) {
        yield (
          path: part.path,
          startMs: part.startMs + from,
          endMs: part.startMs + to,
        );
      }
      at += length;
    }
  }

  /// Every word written, in order.
  final List<String> words;

  /// When each is said, in milliseconds of the video.
  final List<int> starts;

  /// The voice, in order.
  final List<VoicePart> parts;

  /// How long the video is.
  final int totalMs;

  /// The words that open an ayah.
  final Set<int> ayahStarts;
}
