import 'package:meta/meta.dart';

/// How far the back and forward buttons jump: in car mode and the media
/// notification, and from a headset or a watch.
const Duration recitationSkip = Duration(seconds: 15);

/// What is known of an item's length: [length] is the whole of it, of which
/// [head] is the basmala that opens it (zero without one). [rank] counts how
/// much of it was known before being heard: 2 for each recording whose length
/// ships with the app, 1 for each worked out from a saved file.
typedef ItemLength = ({
  Duration head,
  Duration length,
  bool estimated,
  int rank,
});

/// The length each item was first laid out with, so a queue's bar stays still
/// while its recordings are measured (D-229). Only better knowledge of an
/// item from before it was heard replaces it.
class HeldLengths {
  final Map<Object, ItemLength> _held = <Object, ItemLength>{};

  /// The length to lay the item called [key] out with, best known as [best].
  ItemLength of(Object key, ItemLength best) {
    final held = _held[key];
    if (held != null && best.rank <= held.rank) return held;
    return _held[key] = best;
  }

  /// Lays the item called [key] out with [length] from now on: the caller
  /// knows the bar will not visibly move.
  void replace(Object key, ItemLength length) => _held[key] = length;

  /// Forgets every length, for a new queue.
  void clear() => _held.clear();
}

/// The whole queue laid out in time: each item's length, one after another.
///
/// An item that opens with the basmala counts both its recordings. The lengths
/// may be estimates (when a recording has not been heard or measured yet);
/// [estimated] says so.
@immutable
class QueueTimeline {
  /// Lays out [lengths], the length of each item in queue order; [heads] is
  /// how much of each is its basmala, when some is.
  QueueTimeline(
    List<Duration> lengths, {
    this.estimated = false,
    List<Duration> heads = const <Duration>[],
  }) : _lengths = List<Duration>.unmodifiable(lengths),
       _heads = List<Duration>.unmodifiable(heads),
       _offsets = _cumulative(lengths),
       total = lengths.fold(Duration.zero, (sum, d) => sum + d);

  /// No items.
  static final QueueTimeline empty = QueueTimeline(const <Duration>[]);

  static List<Duration> _cumulative(List<Duration> lengths) {
    final out = <Duration>[];
    var sum = Duration.zero;
    for (final length in lengths) {
      out.add(sum);
      sum += length;
    }
    return List<Duration>.unmodifiable(out);
  }

  final List<Duration> _lengths;
  final List<Duration> _offsets;
  final List<Duration> _heads;

  /// Whether some length is an estimate, so [total] and the offsets may move
  /// as recordings are heard.
  final bool estimated;

  /// The length of the whole queue.
  final Duration total;

  /// Number of items.
  int get length => _lengths.length;

  /// Whether there are no items.
  bool get isEmpty => _lengths.isEmpty;

  /// The length of item [index].
  Duration lengthOf(int index) => _lengths[index];

  /// Where item [index] starts in the whole queue.
  Duration offsetOf(int index) => _offsets[index];

  /// The basmala's part of item [index].
  Duration headOf(int index) =>
      index < _heads.length ? _heads[index] : Duration.zero;

  /// The place on the bar, from the item's start, of [time] into the
  /// recordings of item [index]. They are [length] long in truth, the basmala
  /// [head] of that; null for what the player has not said yet. The item keeps
  /// its place on the bar whatever its true length is: the time is stretched
  /// over it, the basmala and the ayah each over their own part.
  Duration onBar(int index, Duration time, {Duration? length, Duration? head}) {
    final slot = _lengths[index];
    final at = _stretch(index, time, length, head, toBar: true);
    return at > slot ? slot : at;
  }

  /// The inverse of [onBar]: the time into the recordings of item [index] at
  /// [place] of its part of the bar.
  Duration timeAt(
    int index,
    Duration place, {
    Duration? length,
    Duration? head,
  }) => _stretch(index, place, length, head, toBar: false);

  Duration _stretch(
    int index,
    Duration at,
    Duration? length,
    Duration? head, {
    required bool toBar,
  }) {
    final barHead = headOf(index);
    final barTail = _lengths[index] - barHead;
    final trueHead = barHead == Duration.zero ? Duration.zero : head ?? barHead;
    final rest = length == null ? barTail : length - trueHead;
    final trueTail = rest > Duration.zero ? rest : barTail;
    Duration scale(Duration part, Duration from, Duration to) =>
        from == to || from <= Duration.zero
        ? part
        : Duration(
            microseconds:
                (part.inMicroseconds *
                        (to.inMicroseconds / from.inMicroseconds))
                    .round(),
          );
    final (fromHead, toHead) = toBar
        ? (trueHead, barHead)
        : (barHead, trueHead);
    final (fromTail, toTail) = toBar
        ? (trueTail, barTail)
        : (barTail, trueTail);
    return at < fromHead
        ? scale(at, fromHead, toHead)
        : toHead + scale(at - fromHead, fromTail, toTail);
  }

  /// The item at [position] of the whole queue: the first for a negative
  /// position, the last at or past the end. An item owns its start and not
  /// its end, so the boundary belongs to the next item.
  int itemAt(Duration position) {
    if (isEmpty) return 0;
    var low = 0;
    var high = _offsets.length - 1;
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      if (_offsets[mid] <= position) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return low;
  }

  /// The place in the whole queue of [inItem] into item [index]. Not
  /// clamped to the item, since an estimate may be shorter than the truth.
  Duration positionOf(int index, Duration inItem) => _offsets[index] + inItem;

  @override
  bool operator ==(Object other) {
    if (other is! QueueTimeline ||
        other.estimated != estimated ||
        other.length != length) {
      return false;
    }
    for (var i = 0; i < length; i++) {
      if (other._lengths[i] != _lengths[i] || other.headOf(i) != headOf(i)) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(estimated, Object.hashAll(_lengths));

  @override
  String toString() =>
      'QueueTimeline($length items, $total'
      '${estimated ? ', estimated' : ''})';
}
