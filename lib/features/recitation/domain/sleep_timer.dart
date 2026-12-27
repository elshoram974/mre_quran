import 'package:meta/meta.dart';

/// What a sleep timer waits for.
enum SleepTimerKind {
  /// A number of minutes.
  minutes,

  /// The last ayah of the surah being heard.
  endOfSurah,

  /// The last ayah of the juz being heard.
  endOfJuz,
}

/// What the person asked a sleep timer for.
@immutable
class SleepTimerSpec {
  /// A timer of [minutes] minutes (at least one).
  factory SleepTimerSpec.minutes(int minutes) =>
      SleepTimerSpec._(SleepTimerKind.minutes, minutes < 1 ? 1 : minutes);

  const SleepTimerSpec._(this.kind, this.minutes);

  /// Until the end of the surah being heard.
  static const SleepTimerSpec endOfSurah = SleepTimerSpec._(
    SleepTimerKind.endOfSurah,
    null,
  );

  /// Until the end of the juz being heard.
  static const SleepTimerSpec endOfJuz = SleepTimerSpec._(
    SleepTimerKind.endOfJuz,
    null,
  );

  /// What it waits for.
  final SleepTimerKind kind;

  /// The minutes asked for, for [SleepTimerKind.minutes]; else null.
  final int? minutes;

  @override
  bool operator ==(Object other) =>
      other is SleepTimerSpec && other.kind == kind && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(kind, minutes);

  @override
  String toString() => 'SleepTimerSpec($kind${minutes ?? ''})';
}

/// A running sleep timer, as the player shows it.
@immutable
class SleepTimerState {
  /// Creates the state.
  const SleepTimerState({
    required this.spec,
    this.remaining,
    this.endsAt,
    this.fading = false,
    this.endsAfterItem = false,
  });

  /// What was asked for.
  final SleepTimerSpec spec;

  /// Time left, for a timer of minutes; null for the others.
  final Duration? remaining;

  /// When the player will stop, by the phone's clock. Exact for a timer of
  /// minutes; for the others worked out from the lengths, and null while
  /// paused or while they are not known.
  final DateTime? endsAt;

  /// Whether [endsAt] is worked out, not chosen.
  bool get estimated => spec.kind != SleepTimerKind.minutes;

  /// Whether the volume is being lowered now.
  final bool fading;

  /// For a timer that waits for the end of a surah or juz: whether the
  /// recording playing now is the last one, so the player stops after it.
  final bool endsAfterItem;

  @override
  bool operator ==(Object other) =>
      other is SleepTimerState &&
      other.spec == spec &&
      other.remaining == remaining &&
      other.endsAt == endsAt &&
      other.fading == fading &&
      other.endsAfterItem == endsAfterItem;

  @override
  int get hashCode =>
      Object.hash(spec, remaining, endsAt, fading, endsAfterItem);

  @override
  String toString() =>
      'SleepTimerState($spec, $remaining, until $endsAt, fading: $fading, last: $endsAfterItem)';
}
