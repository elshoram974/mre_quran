import 'package:meta/meta.dart';

/// Times the app is opened on the typeset text, one after another, before the
/// printed Mushaf is offered again.
const int textOpensBeforeReminder = 3;

/// When, in one run of the app, the printed Mushaf may be offered. Each comes
/// at most once a run.
enum PrintedReminderOccasion {
  /// The app was opened.
  opening,

  /// A printed page could not be had for want of the internet.
  outage,

  /// The internet came back.
  back,
}

/// What is remembered between runs about offering to download the printed
/// Mushaf.
@immutable
class PrintedReminderMemory {
  /// Creates the memory; as it is on a first run by default.
  const PrintedReminderMemory({
    this.introduced = false,
    this.outage = false,
    this.textOpens = 0,
  });

  /// Whether the offer was ever made.
  final bool introduced;

  /// Whether the internet was missed and the offer is still to be made with
  /// it back.
  final bool outage;

  /// Runs opened on the typeset text, one after another, since the last offer.
  final int textOpens;

  /// The memory once the app is opened. [readingText]: on the typeset text.
  /// [standingIn]: and only because there was no internet.
  PrintedReminderMemory opened({
    required bool readingText,
    required bool standingIn,
  }) => copyWith(
    outage: outage || standingIn,
    textOpens: readingText ? textOpens + 1 : 0,
  );

  /// Whether this run's opening is a time to make the offer: the first ever,
  /// one after the internet was missed, or one more on the typeset text.
  bool get dueAtOpening =>
      !introduced || outage || textOpens >= textOpensBeforeReminder;

  /// The memory once the offer is made. [offline]: without the internet, so it
  /// is made again when the internet is there.
  PrintedReminderMemory offered({required bool offline}) =>
      PrintedReminderMemory(introduced: true, outage: offline);

  /// A copy with the given fields replaced.
  PrintedReminderMemory copyWith({
    bool? introduced,
    bool? outage,
    int? textOpens,
  }) => PrintedReminderMemory(
    introduced: introduced ?? this.introduced,
    outage: outage ?? this.outage,
    textOpens: textOpens ?? this.textOpens,
  );

  @override
  bool operator ==(Object other) =>
      other is PrintedReminderMemory &&
      other.introduced == introduced &&
      other.outage == outage &&
      other.textOpens == textOpens;

  @override
  int get hashCode => Object.hash(introduced, outage, textOpens);
}
