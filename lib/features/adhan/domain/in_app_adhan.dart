import 'package:meta/meta.dart';

/// How late after the adhan's time a tap on its notice may come and still
/// start the adhan. Later than this the notice is old news: the adhan is not
/// called hours late for a tap on a notice left on the lock screen.
const Duration inAppAdhanWindow = Duration(minutes: 5);

/// How far before the adhan's time a reading of the clock may be and still
/// count as its time. The notice arrives at the time on the phone's clock; a
/// clock set back since it was planned reads earlier, and a little earlier is
/// still the call.
const Duration inAppAdhanSlack = Duration(minutes: 2);

/// What the app does when the adhan's notification (iOS) arrives with the
/// app open, or is tapped.
enum InAppAdhanDecision {
  /// Play the whole adhan now.
  play,

  /// It is already playing, or it played, for this notice: a tap on the
  /// banner of a notice that started it in the foreground must not start it
  /// again, and the launch payload can arrive twice.
  alreadyStarted,

  /// The notice is not of this moment: tapped long after, or from a clock
  /// that now reads far from the adhan's time.
  stale,

  /// The person turned the adhan off, or the app has none.
  off,
}

/// Decides what to do with the adhan's notice for [at], seen at [now].
///
/// [adhanOn] is whether the adhan is on (the person's switch, the feature),
/// and [lastStarted] the time of the notice whose adhan started last, if
/// any. Two readings of the clock are compared, and the second may be the
/// earlier (the clock set back): see [inAppAdhanSlack].
@useResult
InAppAdhanDecision decideInAppAdhan({
  required DateTime at,
  required DateTime now,
  required bool adhanOn,
  DateTime? lastStarted,
}) {
  if (!adhanOn) return InAppAdhanDecision.off;
  if (lastStarted != null && lastStarted.isAtSameMomentAs(at)) {
    return InAppAdhanDecision.alreadyStarted;
  }
  final late = now.difference(at);
  if (late < -inAppAdhanSlack || late > inAppAdhanWindow) {
    return InAppAdhanDecision.stale;
  }
  return InAppAdhanDecision.play;
}
