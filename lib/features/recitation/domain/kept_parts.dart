import 'dart:math' as math;

import 'surah_timings.dart';

/// A part of a file that is on the phone, as byte offsets, [end] not in it.
typedef ByteRange = ({int start, int end});

/// A stretch of a surah's recording that is on the phone, and the ayahs in it.
///
/// [first] and [last] are the ayahs heard whole in it; both are null when it
/// holds none, and [within] is then the ayah it is a part of.
typedef KeptPart = ({
  Duration from,
  Duration to,
  int? first,
  int? last,
  int within,
});

/// What is on the phone of one surah's recording.
///
/// The recordings have one bit rate from end to end, so a byte's place is its
/// time. With the file's length and measured duration, the rate is the nearest
/// standard one and what is over is the tag the file opens with: times are then
/// exact. Without them the catalogue's rate is used, the tag counts as sound and
/// a part's end is taken [tagBytes] short.
abstract final class KeptParts {
  /// The most the tag before the sound is taken to be.
  static const int tagBytes = 26 * 1024;

  /// The bit rates of an MP3, in kbps.
  static const List<int> _rates = [
    32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, //
  ];

  /// A part shorter than this is a header the player read, not listening.
  static const Duration shortest = Duration(seconds: 3);

  /// How far outside a part an ayah may reach and still count as in it.
  static const Duration slack = Duration(seconds: 1);

  /// The parts of [surah] in [ranges], which may come from both addresses of
  /// the file, [length] bytes long when known, that lasts [duration] or else
  /// is at [kbps].
  static List<KeptPart> of({
    required List<ByteRange> ranges,
    required int? length,
    required int kbps,
    required SurahTimings timings,
    required int surah,
    Duration? duration,
  }) {
    final count = timings.ayahCount(surah);
    if (count == 0 || kbps <= 0) return const [];
    final lastStart = timings.start(surah, count);
    var rate = kbps * 125;
    var tag = 0;
    var spare = tagBytes;
    if (length != null && duration != null && duration > lastStart) {
      // The tag makes the file a little longer than its sound, never shorter.
      final average = length * 1000 / duration.inMilliseconds;
      rate =
          125 *
          _rates.lastWhere(
            (each) => each * 125 <= average * 1.001,
            orElse: () => _rates.first,
          );
      tag = math.max(0, length - rate * duration.inMilliseconds ~/ 1000);
      spare = 0;
    } else if (length != null &&
        length * 1000 ~/ rate <= lastStart.inMilliseconds) {
      // A file that would end before its last ayah begins has a higher rate.
      rate = 128 * 125;
    }
    Duration at(int bytes) =>
        Duration(milliseconds: math.max(0, bytes - tag) * 1000 ~/ rate);

    final sorted = [...ranges]..sort((a, b) => a.start.compareTo(b.start));
    final merged = <ByteRange>[];
    for (final range in sorted) {
      if (merged.isNotEmpty && range.start <= merged.last.end) {
        final last = merged.removeLast();
        merged.add((start: last.start, end: math.max(last.end, range.end)));
      } else {
        merged.add(range);
      }
    }

    final parts = <KeptPart>[];
    for (final range in merged) {
      final toEnd = length != null && range.end >= length;
      final from = at(range.start);
      final to = at(toEnd ? range.end : math.max(0, range.end - spare));
      if (to - from < shortest) continue;
      int? first;
      int? last;
      var within = 1;
      for (var ayah = 1; ayah <= count; ayah++) {
        final start = timings.start(surah, ayah);
        final end = timings.end(surah, ayah);
        // The first ayah is in a part that begins with the file, whatever is
        // said before it.
        final begins = range.start == 0 && ayah == 1 || start + slack >= from;
        final ends = end == null ? toEnd : end - slack <= to;
        if (start <= from + slack) within = ayah;
        if (begins && ends) {
          first ??= ayah;
          last = ayah;
        }
      }
      parts.add((from: from, to: to, first: first, last: last, within: within));
    }
    return parts;
  }
}
