import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/reminder_scheduler_provider.dart';
import 'prayer_provider.dart';

/// Whether the phone lets the alerts fire on the minute (always true off
/// Android). The prayer times and Adhan pages both read it. It is asked
/// again when the app comes back, for the person may have allowed exact
/// alarms in the system settings meanwhile.
final exactAlarmsAllowedProvider =
    AsyncNotifierProvider.autoDispose<ExactAlarmsAllowed, bool>(
      ExactAlarmsAllowed.new,
    );

/// Owns [exactAlarmsAllowedProvider].
class ExactAlarmsAllowed extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    final lifecycle = AppLifecycleListener(
      onResume: () => unawaited(refresh()),
    );
    ref.onDispose(lifecycle.dispose);
    return ref.watch(reminderSchedulerProvider).canScheduleExact();
  }

  /// Asks the phone again. When exact alarms have just been allowed, the
  /// alerts planned without them are planned again, on the minute.
  Future<void> refresh() async {
    final scheduler = ref.read(reminderSchedulerProvider);
    final prayer = ref.read(prayerProvider.notifier);
    final before = state.value;
    final allowed = await scheduler.canScheduleExact();
    if (!ref.mounted) return;
    state = AsyncData(allowed);
    if (before == false && allowed) unawaited(prayer.reschedule());
  }
}
