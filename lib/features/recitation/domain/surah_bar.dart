import 'package:meta/meta.dart';

/// The seek bar the notification and the lock screen draw: the surah being
/// heard (or a playlist entry's part of it), not one ayah and not the whole
/// queue.
@immutable
class SurahBar {
  /// The bar of the queue items [first] to [last], [before] of the surah coming
  /// ahead of [first] without being queued.
  const SurahBar({
    required this.first,
    required this.last,
    required this.before,
    required this.total,
    required this.estimated,
  });

  /// The first and last queue items of the surah.
  final int first;

  /// See [first].
  final int last;

  /// The length of the surah's ayahs ahead of [first]: listening to surahs may
  /// start in the middle of one, and the bar still shows the whole of it.
  final Duration before;

  /// The length of the bar.
  final Duration total;

  /// Whether some of [total] is an estimate.
  final bool estimated;
}

/// Keeps a bar's length still while it is made of estimates, which move a
/// little with every ayah heard: the place is shown as the same share of the
/// length that was published.
class SteadyLength {
  /// A change smaller than this share of the length is not published.
  static const double tolerance = 0.05;

  Object? _key;
  Duration _shown = Duration.zero;

  /// The length to publish for the bar called [key], best known as [total].
  Duration of(Object key, Duration total, {required bool estimated}) {
    final drift = (total - _shown).abs();
    if (key != _key || !estimated || drift > _shown * tolerance) {
      _key = key;
      _shown = total;
    }
    return _shown;
  }

  /// [at], a place on a bar [from] long, as the same place on one [to] long.
  static Duration rescale(
    Duration at, {
    required Duration from,
    required Duration to,
  }) {
    if (from <= Duration.zero || from == to) return at;
    return Duration(
      microseconds:
          (at.inMicroseconds * (to.inMicroseconds / from.inMicroseconds))
              .round(),
    );
  }
}
