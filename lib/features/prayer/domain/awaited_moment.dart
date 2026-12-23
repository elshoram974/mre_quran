import 'package:flutter/foundation.dart';

import 'prayer_alerts.dart';
import 'prayer_times.dart';

/// What the person is waiting for now.
enum AwaitedKind {
  /// The iqama of a prayer whose adhan has been called.
  iqama,

  /// Sunrise, when Fajr's time ends.
  sunrise,

  /// The next prayer's adhan.
  prayer,
}

/// The one moment counted down to: an iqama being waited for, else sunrise
/// while Fajr's time runs, else the next prayer.
@immutable
class AwaitedMoment {
  /// Creates the value.
  const AwaitedMoment({
    required this.kind,
    required this.prayer,
    required this.at,
    required this.day,
  });

  /// Which of the three it is.
  final AwaitedKind kind;

  /// The prayer it belongs to: Fajr for sunrise.
  final DailyPrayer prayer;

  /// The moment counted down to.
  final DateTime at;

  /// A time on the prayer's own day, which names it (the Friday prayer): the
  /// adhan for an iqama, [at] otherwise.
  final DateTime day;

  /// Picks what is awaited, or null while nothing is known.
  static AwaitedMoment? of({
    NextPrayer? next,
    DayMarks? marks,
    IqamaWait? iqama,
  }) {
    if (iqama != null) {
      return AwaitedMoment(
        kind: AwaitedKind.iqama,
        prayer: iqama.prayer,
        at: iqama.at,
        day: iqama.adhan,
      );
    }
    final sunrise = marks?.sunrise;
    if (sunrise != null) {
      return AwaitedMoment(
        kind: AwaitedKind.sunrise,
        prayer: DailyPrayer.fajr,
        at: sunrise,
        day: sunrise,
      );
    }
    if (next == null) return null;
    return AwaitedMoment(
      kind: AwaitedKind.prayer,
      prayer: next.prayer,
      at: next.at,
      day: next.at,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AwaitedMoment &&
      other.kind == kind &&
      other.prayer == prayer &&
      other.at == at &&
      other.day == day;

  @override
  int get hashCode => Object.hash(kind, prayer, at, day);
}
