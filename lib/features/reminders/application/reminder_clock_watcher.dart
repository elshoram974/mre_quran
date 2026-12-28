import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../occasions/application/occasions_provider.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/notifications/plan_gate.dart';
import '../../../core/notifications/planned_reminder_scheduler.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import '../../../core/time/ticking_clock.dart';
import '../../adhkar/application/reminders_provider.dart';
import '../../adhkar/application/weekly_reminders_provider.dart';
import '../../fasting/application/fasting_reminders_provider.dart';
import '../../prayer/application/prayer_alarms_provider.dart';
import '../../prayer/application/prayer_provider.dart';
import 'custom_reminders_provider.dart';

/// What the planned reminders hang on from the device's clock: its time
/// zone, its offset from UTC, the date, and that it only goes forward.
@immutable
class ClockReading {
  /// Creates a reading.
  const ClockReading({
    required this.zone,
    required this.offset,
    required this.day,
    this.time,
  });

  /// The reading at [now], in the time zone named [zone].
  factory ClockReading.at(DateTime now, String? zone) => ClockReading(
    zone: zone,
    offset: now.timeZoneOffset,
    day: DateTime(now.year, now.month, now.day),
    time: now,
  );

  /// The time zone's IANA name, or null when the device could not say.
  final String? zone;

  /// The offset from UTC.
  final Duration offset;

  /// The date, at midnight.
  final DateTime day;

  /// What the clock read.
  final DateTime? time;

  /// How far the clock may step back on its own, as the network corrects it.
  static const Duration drift = Duration(minutes: 1);

  /// Whether plans made at [earlier] may no longer hold now: the zone, the
  /// offset or the date changed, or the clock was set back. Set forward and
  /// back within a day, the notices that looked past meanwhile are gone from
  /// the plan. A zone the device could not say, then or now, is not taken for
  /// a change.
  bool movedFrom(ClockReading earlier) =>
      (time != null &&
          earlier.time != null &&
          time!.isBefore(earlier.time!.subtract(drift))) ||
      offset != earlier.offset ||
      day != earlier.day ||
      (zone != null && earlier.zone != null && zone != earlier.zone);

  @override
  bool operator ==(Object other) =>
      other is ClockReading &&
      other.zone == zone &&
      other.offset == offset &&
      other.day == day &&
      other.time == time;

  @override
  int get hashCode => Object.hash(zone, offset, day, time);
}

/// Plans every reminder again when the app comes back to the front and the
/// device's time zone, its offset from UTC or the date changed since the
/// last plan, or its clock was set back. The system keeps each repeating reminder in the zone it was
/// planned in, so a person who travelled would get it at the old zone's
/// time; and the plans that reach some weeks ahead (prayers, fasts) start
/// from the day they were made.
///
/// Its state is the last reading, null until the first is taken. The app
/// listens to it from its start.
final reminderClockWatcherProvider =
    NotifierProvider<ReminderClockWatcher, ClockReading?>(
      ReminderClockWatcher.new,
    );

/// Holds [reminderClockWatcherProvider]'s reading and plans again on a
/// change.
class ReminderClockWatcher extends Notifier<ClockReading?> {
  @override
  ClockReading? build() {
    final lifecycle = AppLifecycleListener(onResume: () => unawaited(check()));
    ref.onDispose(lifecycle.dispose);
    // The first reading: what the plans made at the app's start hang on.
    unawaited(check());
    return null;
  }

  /// Reads the clock again, and plans every reminder afresh when it moved
  /// since the last reading. Returns whether it did.
  Future<bool> check() async {
    // The zone and the permissions may have changed while the app was away.
    ref.read(planGateProvider).refresh();
    String? zone;
    try {
      zone = await ref.read(deviceTimeZoneProvider)();
    } on Object catch (error) {
      AppLogger.debug('Time zone unreadable: ${error.runtimeType}');
    }
    if (!ref.mounted) return false;
    final last = state;
    final reading = ClockReading.at(
      ref.read(clockProvider)(),
      zone ?? last?.zone,
    );
    state = reading;
    // The notifications held back for want of room, and what fired since,
    // are looked at on every start and return, moved clock or not.
    final moved = last != null && reading.movedFrom(last);
    if (!moved) {
      await _replanNotices();
      return false;
    }
    AppLogger.debug('Clock moved');
    _planAgain();
    return true;
  }

  /// Plans every reminder afresh: for when the phone only now lets them show.
  void planAgain() {
    AppLogger.debug('Planning the reminders again');
    unawaited(ref.read(planGateProvider).forgetAll());
    _planAgain();
  }

  Future<void> _replanNotices() async {
    final scheduler = ref.read(reminderSchedulerProvider);
    if (scheduler is! PlannedReminderScheduler) return;
    try {
      await scheduler.replan();
    } on Object catch (error) {
      AppLogger.debug('Notices not re-planned: ${error.runtimeType}');
    }
  }

  void _planAgain() {
    // Each plans afresh as it builds.
    ref
      ..invalidate(remindersProvider)
      ..invalidate(weeklyRemindersProvider)
      ..invalidate(fastingRemindersProvider)
      ..invalidate(occasionRemindersProvider)
      ..invalidate(customRemindersProvider);
    // What screens show from the clock, the next fast days among it, catches
    // up now rather than at its next tick.
    if (ref.exists(tickingNowProvider)) {
      ref.read(tickingNowProvider.notifier).refresh();
    }
    unawaited(_planPrayers().whenComplete(_replanNotices));
  }

  Future<void> _planPrayers() async {
    try {
      // A new day, zone or clock differs from what was planned, unless the
      // background re-plan got there first.
      await ref.read(prayerProvider.notifier).reschedule(ifChanged: true);
      await ref.read(prayerAlarmsProvider.notifier).reschedule(ifChanged: true);
    } on Object catch (error) {
      AppLogger.debug('Prayer plan not renewed: ${error.runtimeType}');
    }
  }
}
