import 'package:meta/meta.dart';

/// How far the back and forward buttons jump: in car mode and the media
/// notification, and from a headset or a watch.
const Duration recitationSkip = Duration(seconds: 15);

/// The whole queue laid out in time: each item's length, one after another.
///
/// An item that opens with the basmala counts both its recordings. The lengths
/// may be estimates (when a recording has not been heard or measured yet);
/// [estimated] says so.
@immutable
class QueueTimeline {
  /// Lays out [lengths], the length of each item in queue order.
  QueueTimeline(List<Duration> lengths, {this.estimated = false})
    : _lengths = List<Duration>.unmodifiable(lengths),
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
      if (other._lengths[i] != _lengths[i]) return false;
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
