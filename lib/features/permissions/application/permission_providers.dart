import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import '../../adhan/application/adhan_providers.dart';
import '../../prayer/application/prayer_alarms_provider.dart';
import '../../reminders/application/notification_access_provider.dart';
import '../../reminders/application/reminder_clock_watcher.dart';
import '../data/phone_platform.dart';
import '../domain/app_permission.dart';
import '../domain/phone_maker.dart';

/// Provides what the guides and warnings read of the phone. Tests override it.
final phonePlatformProvider = Provider<PhonePlatform>(
  (ref) => const ChannelPhonePlatform(),
);

/// Whose settings the phone has.
final phoneMakerProvider = FutureProvider<PhoneMaker>(
  (ref) => ref.watch(phonePlatformProvider).maker(),
);

/// Whether the alarm volume is at zero, asked again when the app comes back.
final alarmVolumeZeroProvider =
    AsyncNotifierProvider.autoDispose<AlarmVolumeZero, bool>(
      AlarmVolumeZero.new,
    );

/// Owns [alarmVolumeZeroProvider].
class AlarmVolumeZero extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    final lifecycle = AppLifecycleListener(
      onResume: () => unawaited(refresh()),
    );
    ref.onDispose(lifecycle.dispose);
    return ref.watch(phonePlatformProvider).alarmVolumeIsZero();
  }

  /// Reads it again.
  Future<void> refresh() async {
    final zero = await ref.read(phonePlatformProvider).alarmVolumeIsZero();
    if (ref.mounted) state = AsyncData(zero);
  }
}

/// What the warnings have said since the app started, so a page opened again
/// does not warn again.
class PermissionWarnings {
  /// The features warned about.
  final Set<PermissionFeature> features = {};

  /// Whether the battery was warned about: once is enough, as most phones
  /// restrict every app's battery use.
  bool battery = false;

  /// Whether a warning is on screen.
  bool showing = false;

  /// What to go on with once the person is back from putting one thing right:
  /// the feature, and what was said of it already.
  ({PermissionFeature feature, Set<AppPermission> said})? next;
}

/// Provides what was warned about this session.
final permissionWarningsProvider = Provider<PermissionWarnings>(
  (ref) => PermissionWarnings(),
);

/// Reads what a feature needs and the phone does not allow, and puts it right.
final permissionCheckerProvider = Provider<PermissionChecker>(
  PermissionChecker.new,
);

/// See [permissionCheckerProvider].
class PermissionChecker {
  /// Creates a checker reading through [_ref].
  PermissionChecker(this._ref);

  final Ref _ref;

  bool get _android => defaultTargetPlatform == TargetPlatform.android;

  /// What [feature] needs that the phone does not allow, in the order it
  /// asks. What cannot be read counts as allowed, so nobody is warned about
  /// what may be fine.
  Future<List<AppPermission>> missing(PermissionFeature feature) async {
    final missing = <AppPermission>[];
    for (final permission in feature.needs) {
      try {
        if (!await _allowed(permission, feature)) missing.add(permission);
      } on Object catch (error) {
        AppLogger.debug('Permission unread: ${error.runtimeType}');
      }
    }
    return missing;
  }

  Future<bool> _allowed(
    AppPermission permission,
    PermissionFeature feature,
  ) async {
    final alarms = feature == PermissionFeature.prayerAlarms;
    switch (permission) {
      case AppPermission.notifications:
        if (alarms &&
            !await _ref.read(prayerAlarmPlatformProvider).canNotify()) {
          return false;
        }
        return _ref.read(reminderSchedulerProvider).isAllowed();
      case AppPermission.exactAlarms:
        return !_android ||
            await _ref.read(reminderSchedulerProvider).canScheduleExact();
      case AppPermission.fullScreen:
        final platform = _ref.read(prayerAlarmPlatformProvider);
        return !await platform.isSupported() || await platform.canFillScreen();
      case AppPermission.alarmVolume:
        return !await _ref.read(prayerAlarmPlatformProvider).isSupported() ||
            !await _ref.read(phonePlatformProvider).alarmVolumeIsZero();
      case AppPermission.battery:
        return !_android ||
            await _ref.read(adhanPlatformProvider).batteryUnrestricted();
      // Asked for where the place is read, which says what went wrong.
      case AppPermission.location:
        return true;
    }
  }

  /// Opens the settings [permission] is in, for the person following the
  /// steps: unlike [fix], it goes there though the permission may be given.
  Future<void> openSettings(AppPermission permission) async {
    if (permission == AppPermission.notifications) {
      if (!await _ref.read(reminderSchedulerProvider).isAllowed()) {
        return fix(permission);
      }
      if (_android) {
        await _ref.read(prayerAlarmPlatformProvider).openNotificationSettings();
      } else {
        await _ref.read(appSettingsOpenerProvider)();
      }
      return;
    }
    // iPhone has one page for the app, and no battery channel.
    if (permission == AppPermission.battery && !_android) {
      await _ref.read(appSettingsOpenerProvider)();
      return;
    }
    await fix(permission);
  }

  /// Puts [permission] right: asks the system where it still asks, else opens
  /// the setting it is in. Call it from the person's tap.
  Future<void> fix(AppPermission permission) async {
    switch (permission) {
      case AppPermission.notifications:
        final granted = await _ref
            .read(reminderSchedulerProvider)
            .requestPermission();
        if (granted) {
          _ref.invalidate(notificationsAllowedProvider);
          _ref.invalidate(alarmNotificationsAllowedProvider);
          _ref.read(reminderClockWatcherProvider.notifier).planAgain();
        } else if (_android) {
          await _ref
              .read(prayerAlarmPlatformProvider)
              .openNotificationSettings();
        } else {
          await _ref.read(appSettingsOpenerProvider)();
        }
      case AppPermission.exactAlarms:
        await _ref.read(reminderSchedulerProvider).requestExact();
      case AppPermission.fullScreen:
        await _ref.read(prayerAlarmPlatformProvider).openFillScreenSettings();
      case AppPermission.alarmVolume:
        await _ref.read(phonePlatformProvider).openSoundSettings();
      case AppPermission.battery:
        await _ref.read(adhanPlatformProvider).openAppSettings();
      case AppPermission.location:
        await _ref.read(appSettingsOpenerProvider)();
    }
  }
}
