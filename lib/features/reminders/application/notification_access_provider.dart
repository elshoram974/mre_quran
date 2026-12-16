import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import 'reminder_clock_watcher.dart';

/// Opens the app's page in the system settings. Tests replace it.
final appSettingsOpenerProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    try {
      await Geolocator.openAppSettings();
    } on Object catch (error) {
      AppLogger.debug('Settings did not open: ${error.runtimeType}');
    }
  },
);

/// Whether the phone lets the app show notifications, read without asking. It
/// is read again when the app comes back, for the person may have changed it
/// in the system settings; once allowed, everything is planned again.
final notificationsAllowedProvider =
    AsyncNotifierProvider.autoDispose<NotificationsAllowed, bool>(
      NotificationsAllowed.new,
    );

/// Owns [notificationsAllowedProvider].
class NotificationsAllowed extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    final lifecycle = AppLifecycleListener(
      onResume: () => unawaited(refresh()),
    );
    ref.onDispose(lifecycle.dispose);
    return ref.watch(reminderSchedulerProvider).isAllowed();
  }

  /// Asks the phone again.
  Future<void> refresh() async {
    final before = state.value;
    final allowed = await ref.read(reminderSchedulerProvider).isAllowed();
    if (!ref.mounted) return;
    state = AsyncData(allowed);
    if (before == false && allowed) {
      ref.read(reminderClockWatcherProvider.notifier).planAgain();
    }
  }

  /// Asks to allow notifications. Returns whether they are allowed; when the
  /// system will not ask again, only its settings can. Call it from the
  /// person's tap.
  Future<bool> request() async {
    final granted = await ref
        .read(reminderSchedulerProvider)
        .requestPermission();
    if (ref.mounted) await refresh();
    return granted;
  }
}
