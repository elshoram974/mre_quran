import 'package:meta/meta.dart';

/// A run of bytes, [start] included and [end] not.
typedef ByteRange = ({int start, int end});

/// Which bytes of a recording are on the phone: what was heard of it, in runs
/// kept apart and in order (D-252).
@immutable
class HeardRanges {
  /// Creates a set holding [runs], in any order, joined where they touch.
  factory HeardRanges([Iterable<ByteRange> runs = const <ByteRange>[]]) =>
      runs.fold(const HeardRanges._(<ByteRange>[]), (all, run) => all.add(run));

  const HeardRanges._(this.runs);

  /// The runs, in order, none touching the next.
  final List<ByteRange> runs;

  /// How many bytes are held.
  int get bytes => runs.fold(0, (sum, run) => sum + run.end - run.start);

  /// These and [run].
  HeardRanges add(ByteRange run) {
    if (run.end <= run.start) return this;
    var (:start, :end) = run;
    final before = <ByteRange>[];
    final after = <ByteRange>[];
    for (final other in runs) {
      if (other.end < start) {
        before.add(other);
      } else if (other.start > end) {
        after.add(other);
      } else {
        if (other.start < start) start = other.start;
        if (other.end > end) end = other.end;
      }
    }
    return HeardRanges._(<ByteRange>[
      ...before,
      (start: start, end: end),
      ...after,
    ]);
  }

  /// Where the run holding [offset] ends; [offset] itself when it is not held.
  int heldUpTo(int offset) {
    for (final run in runs) {
      if (offset >= run.start && offset < run.end) return run.end;
    }
    return offset;
  }

  /// Where the first run after [offset] begins, or null when none does.
  int? nextAfter(int offset) {
    for (final run in runs) {
      if (run.start > offset) return run.start;
    }
    return null;
  }

  /// Whether every byte of a file of [length] is held.
  bool covers(int length) => length > 0 && heldUpTo(0) >= length;
}
