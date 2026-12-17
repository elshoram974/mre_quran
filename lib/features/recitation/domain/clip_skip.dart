import 'package:meta/meta.dart';

/// A stretch of a recording that is not played: it holds sound that belongs
/// to another ayah, so the player steps over it.
///
/// Both ends are placed in silence of the recording, so the step is not heard.
@immutable
class ClipSkip {
  /// Creates a stretch from [from] up to [to].
  const ClipSkip(this.from, this.to);

  /// Where the stretch starts.
  final Duration from;

  /// Where the sound goes on.
  final Duration to;

  /// Whether [position] is inside the stretch.
  bool covers(Duration position) => position >= from && position < to;

  @override
  bool operator ==(Object other) =>
      other is ClipSkip && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);

  @override
  String toString() => 'ClipSkip($from, $to)';
}

/// Where to go on from when [position] is inside one of [skips], or null
/// when it is not in any.
Duration? skipTarget(List<ClipSkip> skips, Duration position) {
  for (final skip in skips) {
    if (skip.covers(position)) return skip.to;
  }
  return null;
}
