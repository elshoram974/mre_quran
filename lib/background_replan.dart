import 'dart:async';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'core/diagnostics/app_logger.dart';
import 'core/features/feature_store.dart';
import 'core/features/features_provider.dart';
import 'core/notifications/plan_gate.dart';
import 'core/notifications/planned_reminder_scheduler.dart';
import 'core/notifications/reminder_scheduler.dart';
import 'core/notifications/reminder_scheduler_provider.dart';
import 'features/adhan/data/ios_adhan_sounds.dart';
import 'features/adhkar/application/reminders_provider.dart';
import 'features/fasting/application/fasting_reminders_provider.dart';
import 'features/occasions/application/occasions_provider.dart';
import 'features/prayer/application/prayer_alarms_provider.dart';
import 'features/prayer/application/prayer_provider.dart';
import 'features/prayer/data/location_source.dart';
import 'features/prayer/data/prayer_activity_platform.dart';
import 'features/prayer/data/prayer_soon_platform.dart';
import 'features/prayer/domain/prayer_alerts.dart';
import 'features/prayer/domain/prayer_times.dart';
import 'features/reminders/application/custom_reminders_provider.dart';

/// Where the background re-plan starts the app's Dart code, with no screen,
/// so the adhan, the prayer notices, the prayer alarms and the fasting
/// reminders go on without the app being opened: on Android
/// (`ReplanJobService.kt`) once a day, when the month's plan runs low, after a
/// restart or once the clock or the time zone has changed; on iOS
/// (`BackgroundReplan` in `AppDelegate.swift`) at the background refreshes iOS
/// allows.
///
/// It sets up only what planning needs (the notifications plugin and the
/// native schedulers' channels), plans with [replanWithSavedPlace], and tells
/// Android it is done whatever happened, so the engine never lingers.
@pragma('vm:entry-point')
Future<void> backgroundReplan() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Plug-ins written in Dart register themselves only for `main`.
  DartPluginRegistrant.ensureInitialized();
  try {
    final scheduler = PlannedReminderScheduler.forDevice(
      await LocalReminderScheduler.create(
        installSounds: const LibraryIosAdhanSounds().install,
      ),
      renewalIds: {PrayerAlertPlan.renewId},
    );
    await replanWithSavedPlace([
      initialFeaturesProvider.overrideWithValue(
        await const FeatureStore().load(),
      ),
      reminderSchedulerProvider.overrideWithValue(scheduler),
      // Plans here whatever it holds, and notes it, so the app need not again.
      planGateProvider.overrideWithValue(SavedPlanGate.forDevice(scheduler)),
      prayerActivityPlatformProvider.overrideWithValue(
        const ChannelPrayerActivityPlatform(),
      ),
      prayerSoonPlatformProvider.overrideWithValue(
        const ChannelPrayerSoonPlatform(),
      ),
    ]);
    // What was held back and the phone can take now, and the plan saved.
    await scheduler.replan();
  } on Object catch (error) {
    AppLogger.debug('Background re-plan failed: ${error.runtimeType}');
  } finally {
    await _done();
  }
}

/// Plans the prayer alerts again, as the app does when it starts, with the
/// place it has saved: in the background the location is never read (the
/// app may read it only while it is in use), so [overrides] are joined by a
/// location source that has none.
Future<void> replanWithSavedPlace(List<Override> overrides) async {
  final container = ProviderContainer(
    overrides: [
      ...overrides,
      locationSourceProvider.overrideWithValue(const SavedPlaceOnly()),
    ],
  );
  // Each on its own: one that fails does not stop the others.
  Future<void> step(String name, Future<void> Function() plan) async {
    try {
      await plan();
    } on Object catch (error) {
      AppLogger.debug('Background $name not planned: ${error.runtimeType}');
    }
  }

  try {
    await step(
      'prayers',
      () => container.read(prayerProvider.notifier).reschedule(),
    );
    await step(
      'alarms',
      () => container.read(prayerAlarmsProvider.notifier).reschedule(),
    );
    await step(
      'adhkar',
      () => container.read(remindersProvider.notifier).reschedule(),
    );
    await step(
      'custom reminders',
      () => container.read(customRemindersProvider.notifier).reschedule(),
    );
    await step(
      'fasts',
      () => container.read(fastingRemindersProvider.notifier).reschedule(),
    );
    await step(
      'occasions',
      () => container.read(occasionRemindersProvider.notifier).reschedule(),
    );
  } finally {
    container.dispose();
  }
}

/// A location source for the background, which never reads the location, so
/// the saved place is used.
class SavedPlaceOnly implements LocationSource {
  /// Creates the source.
  const SavedPlaceOnly();

  @override
  Future<PrayerPlace?> quiet() async => null;

  @override
  Future<PrayerPlace?> current({bool ask = false}) async => null;

  @override
  Future<PrayerPlace?> request() async => null;

  @override
  Future<LocationProblem> problem() async => LocationProblem.none;

  @override
  Future<void> openSettings(LocationProblem problem) async {}
}

Future<void> _done() async {
  try {
    await const MethodChannel('net.mrecode.mre_quran/background_replan')
        .invokeMethod<void>('done');
  } on Object catch (error) {
    AppLogger.debug('Background re-plan not closed: ${error.runtimeType}');
  }
}
