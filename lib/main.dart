import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/quran_app.dart';
import 'app/router.dart';
import 'core/assets/app_assets.dart';
import 'core/crash/crash_reporter.dart';
import 'core/diagnostics/app_logger.dart';
import 'core/features/feature_store.dart';
import 'core/features/features_provider.dart';
import 'core/haptics/haptics.dart';
import 'core/input/scroll_anchor.dart';
import 'core/notifications/plan_gate.dart';
import 'core/notifications/planned_reminder_scheduler.dart';
import 'core/notifications/reminder_scheduler.dart';
import 'core/push/apple_push_platform.dart';
import 'core/push/channel_push_platform.dart';
import 'core/push/push_providers.dart';
import 'core/sounds/count_sounds.dart';
import 'core/theme/app_tokens.dart';
import 'features/adhan/data/ios_adhan_sounds.dart';
import 'firebase_options.dart';
import 'features/prayer/application/prayer_provider.dart';
import 'features/prayer/data/prayer_activity_platform.dart';
import 'features/prayer/data/prayer_soon_platform.dart';
import 'features/privacy/application/consent_gate.dart';
import 'features/privacy/data/consent_repository.dart';
import 'features/privacy/presentation/consent_app.dart';
import 'features/settings/application/settings_provider.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/settings/domain/app_settings.dart';
import 'features/startup/application/launch_hold.dart';
import 'features/startup/application/optional_startup.dart';
import 'features/startup/application/startup_providers.dart';
import 'features/startup/data/startup_trace.dart';
import 'features/startup/data/last_tab_repository.dart';
import 'features/startup/domain/launch_stall.dart';
import 'core/notifications/reminder_scheduler_provider.dart';
import 'features/prayer/domain/prayer_alerts.dart';
import 'core/remote_config/firebase_remote_config_source.dart';
import 'core/remote_config/remote_values_provider.dart';
import 'l10n/generated/app_localizations.dart';

// Android's background jobs start here; only code reached from `main` is
// built into the app.
export 'background_downloads.dart' show backgroundDownloads;
export 'background_replan.dart' show backgroundReplan;

/// Each launch's steps, kept natively, so one that stays on the launch
/// screen can be reported by the next.
final StartupTrace _trace = StartupTrace.platform();

/// Whether `runApp` has been called with the app's real set-up.
bool _appStarted = false;

Future<void> main() async {
  IosBinding.start();
  // The launch hold's limit counts from here, not from after the start-up
  // services, so they are part of it.
  final sinceMain = Stopwatch()..start();
  _trace.mark('dart:main');
  final preferences = SharedPreferencesAsync();
  // Before anything else, and outside the fallback below: where the policy
  // must be agreed to first (D-132), nothing starts until it has been, so
  // nothing is collected and nothing but the policy is asked for.
  final asked = await ensureConsent(
    consent: LocalConsentRepository(preferences),
    showScreen: () => _askConsent(preferences),
  );
  try {
    await _start(sinceMain, preferences, held: !asked);
  } on Object catch (error, stackTrace) {
    // The launch screen stays until the first frame, so a start-up step that
    // fails must never end `main` before the app is on its way: whatever went
    // wrong, the app opens, on its defaults, and the failure is reported.
    _trace.mark('start-up:failed');
    AppLogger.debug('Start-up failed: ${error.runtimeType}');
    if (!_appStarted) {
      _appStarted = true;
      runApp(
        LiquidGlassWidgets.wrap(
          brightnessResolver: Theme.maybeBrightnessOf,
          child: const ProviderScope(child: QuranApp()),
        ),
      );
    }
    Error.throwWithStackTrace(error, stackTrace);
  }
}

/// Shows the consent screen, alone, until the person agrees to the version it
/// returns.
Future<int> _askConsent(SharedPreferencesAsync preferences) async {
  final repository = LocalSettingsRepository(preferences);
  final settings =
      await _optionalStartup('settings', repository.load) ??
      const AppSettings();
  final agreed = Completer<int>();
  runApp(
    ConsentApp(
      settings: settings,
      onLocaleChanged: (next, previous) =>
          repository.save(next, previous: previous),
      onAgreed: agreed.complete,
    ),
  );
  return agreed.future;
}

/// Starts the app. [held] keeps the launch screen up until the first screen
/// is ready; not after the consent screen, which has already replaced it.
Future<void> _start(
  Stopwatch sinceMain,
  SharedPreferencesAsync preferences, {
  required bool held,
}) async {
  // Android 15+ always draws edge to edge; earlier versions do the same so
  // the app looks and lays out alike everywhere.
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  // Independent start-up work runs in parallel so the first frame waits only
  // for the slowest item, not the sum of all of them.
  // Shader warm-up has no bearing on whether the destination can open.
  unawaited(_optionalStartup('glass', LiquidGlassWidgets.initialize));
  final loadSettings = _optionalStartup(
    'settings',
    LocalSettingsRepository(preferences).load,
  );
  final loadFeatures = const FeatureStore().load();
  final (firebase, storedSettings, lastTab, reminderScheduler) = await (
    _optionalStartup(
      'Firebase',
      () => Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ),
    ),
    loadSettings,
    _optionalStartup('last tab', LocalLastTabRepository(preferences).load),
    LocalReminderScheduler.create(
      // iOS names the notifications' settings button once, at start-up.
      settingsLabel: () async => lookupAppLocalizations(
        Locale((await loadSettings)?.localeCode ?? 'ar'),
      ).notificationSettings,
      skipAlarmLabel: () async => lookupAppLocalizations(
        Locale((await loadSettings)?.localeCode ?? 'ar'),
      ).alarmUpcomingSkip,
      installSounds: const LibraryIosAdhanSounds().install,
    ),
  ).wait;
  final features = await loadFeatures;
  _trace.mark('dart:services');
  final settings = storedSettings ?? const AppSettings();
  Haptics.enabled = settings.hapticsEnabled;
  CountSounds.enabled = settings.countingSounds;
  unawaited(Haptics.syncWidgetSetting(settings.hapticsEnabled));
  final crashReporter = _crashReporter(firebase);
  // Breadcrumbs and recovered errors go with the next report.
  AppLogger.attach(crashReporter);
  // Every launch, the first one too, with the person's own choice. Settings
  // that could not be read are not that choice: reporting stays as the
  // platform last kept it, and nothing goes from Dart, until the settings
  // load (SettingsNotifier applies it then).
  if (storedSettings != null) {
    unawaited(
      _optionalStartup(
        'crash collection',
        () => crashReporter.setCollectionEnabled(
          storedSettings.crashReportsEnabled,
        ),
      ),
    );
  }
  FlutterError.onError = (details) =>
      AppLogger.flutterError(crashReporter, details);
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    return AppLogger.uncaughtPlatformError(crashReporter, error, stackTrace);
  };
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Amiri Quran',
    ], await rootBundle.loadString(AppAssets.amiriQuranLicense));
    for (final MapEntry(key: font, value: path)
        in AppAssets.videoFontLicenses.entries) {
      final String terms;
      try {
        terms = await rootBundle.loadString(path);
      } on FlutterError {
        // Added since this app was installed: a patch brings no font.
        continue;
      }
      yield LicenseEntryWithLineBreaks([font], terms);
    }
    yield LicenseEntryWithLineBreaks(const [
      'Morning and Evening Adhkar database (Seen Arabic)',
    ], await rootBundle.loadString(AppAssets.adhkarLicense));
  });
  // The native launch screen stays until the first screen is ready
  // (LaunchGate), and never longer than its limit, counted from `main`.
  final launchHold = held
      ? LaunchHold.hold(
          most: _atLeastZero(AppTokens.launchMost - sinceMain.elapsed),
          onRelease: (reason) => _trace.mark('release:$reason'),
        )
      : LaunchHold.none();
  final saved = resolveInitialLocation(settings.startupBehavior, lastTab);
  final initialLocation = isLocationAllowed(features, saved)
      ? saved
      : AppRoute.reader.path;
  // Every scheduled notification goes through the one planner.
  final notices = PlannedReminderScheduler.forDevice(
    reminderScheduler,
    renewalIds: {PrayerAlertPlan.renewId},
  );
  _trace.mark('dart:runApp');
  unawaited(_reportStalledLaunch(crashReporter));
  _appStarted = true;
  runApp(
    LiquidGlassWidgets.wrap(
      brightnessResolver: Theme.maybeBrightnessOf,
      child: ProviderScope(
        overrides: [
          crashReporterProvider.overrideWithValue(crashReporter),
          // Never awaited: the app's own values until it answers, and
          // for good when Firebase did not start.
          remoteConfigSourceProvider.overrideWithValue(
            firebase == null
                ? const NoRemoteConfigSource()
                : FirebaseRemoteConfigSource(),
          ),
          reminderSchedulerProvider.overrideWithValue(notices),
          // What has not changed since it was planned is not planned again.
          planGateProvider.overrideWithValue(SavedPlanGate.forDevice(notices)),
          prayerActivityPlatformProvider.overrideWithValue(
            const ChannelPrayerActivityPlatform(),
          ),
          prayerSoonPlatformProvider.overrideWithValue(
            const ChannelPrayerSoonPlatform(),
          ),
          pushPlatformProvider.overrideWithValue(
            defaultTargetPlatform == TargetPlatform.iOS
                ? ApplePushPlatform()
                : const ChannelPushPlatform(),
          ),
          initialLocationProvider.overrideWithValue(initialLocation),
          initialFeaturesProvider.overrideWithValue(features),
          initialSettingsProvider.overrideWithValue((settings: storedSettings)),
          launchHoldProvider.overrideWithValue(launchHold),
        ],
        child: const QuranApp(),
      ),
    ),
  );
}

/// An unavailable platform service must not strand the native launch window:
/// the step is given up on after its limit, or when it throws.
Future<T?> _optionalStartup<T>(String service, FutureOr<T> Function() task) =>
    optionalStartup(
      service,
      task,
      onUnavailable: (service) => _trace.mark('unavailable:$service'),
    );

/// The reporter for this launch: Firebase's when it started and its
/// Crashlytics can be had, otherwise one that reports nothing.
CrashReporter _crashReporter(FirebaseApp? firebase) {
  if (firebase == null) return const NoopCrashReporter();
  try {
    return FirebaseCrashReporter();
  } on Object catch (error) {
    AppLogger.debug('Crash reporting unavailable: ${error.runtimeType}');
    _trace.mark('unavailable:crashlytics');
    return const NoopCrashReporter();
  }
}

/// [left], or no time at all once the limit has passed.
Duration _atLeastZero(Duration left) => left.isNegative ? Duration.zero : left;

/// Once this launch's first frame is on screen, notes it, and reports an
/// earlier launch that never got there, with where it stopped, when it was
/// a real stall (never from a debug build, and only when the person was
/// kept on the launch screen for twice the hold's limit, or it ended there).
/// A launch without a working reporter leaves it for the next one.
Future<void> _reportStalledLaunch(CrashReporter reporter) async {
  await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
  _trace.mark('dart:firstFrame');
  // Kept on the device for a launch that can send it: taken now, it would
  // be lost.
  if (reporter is NoopCrashReporter) return;
  final unfinished = _trace.takeStalled();
  if (unfinished == null) return;
  if (isLaunchStallWorthReporting(
    unfinished,
    debugBuild: kDebugMode,
    least: AppTokens.launchMost * 2,
  )) {
    AppLogger.launchStalled(reporter, unfinished);
  } else {
    AppLogger.debug(
      'An earlier launch did not finish, not a stall: $unfinished',
    );
  }
}
