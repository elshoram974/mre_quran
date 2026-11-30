import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/crash/crash_reporter.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../data/settings_repository.dart';
import '../domain/app_settings.dart';

/// Provides the device-local settings store.
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => LocalSettingsRepository(SharedPreferencesAsync()),
);

/// Reports failures unless the person turned crash reports off.
final crashReporterProvider = Provider<CrashReporter>(
  (ref) => const NoopCrashReporter(),
);

/// Settings read at start-up, before the first frame.
///
/// `main` overrides it so the first frame already uses the saved theme and
/// locale instead of defaults. Tests leave it null and load from the store.
final initialSettingsProvider = Provider<({AppSettings? settings})>(
  (ref) => (settings: null),
);

/// Loads and updates persisted [AppSettings].
final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

/// Application settings state owner.
class SettingsNotifier extends AsyncNotifier<AppSettings> {
  SettingsRepository get _repository => ref.read(settingsRepositoryProvider);
  CrashReporter get _crashReporter => ref.read(crashReporterProvider);

  /// The settings `main` read, or else the stored ones. Settings loaded here
  /// were not read at start-up, so their crash-report choice is applied now.
  @override
  FutureOr<AppSettings> build() async {
    final initial = ref.read(initialSettingsProvider).settings;
    if (initial != null) return initial;
    final loaded = await _repository.load();
    unawaited(_applyCrashReports(loaded.crashReportsEnabled));
    return loaded;
  }

  /// Applies [next] immediately and persists it in the background.
  ///
  /// The new value is visible at once so theme and locale changes never wait
  /// on storage. If saving fails the previous value is restored.
  Future<void> save(AppSettings next) async {
    final previous = state.value;
    state = AsyncData(next);
    try {
      await _repository.save(next, previous: previous);
    } on Object catch (error) {
      AppLogger.debug('Settings save failed: ${error.runtimeType}');
      if (previous != null) state = AsyncData(previous);
      return;
    }
    if (previous?.crashReportsEnabled != next.crashReportsEnabled) {
      await _applyCrashReports(next.crashReportsEnabled);
    }
  }

  Future<void> _applyCrashReports(bool enabled) async {
    try {
      await _crashReporter.setCollectionEnabled(enabled);
    } on Object catch (error) {
      AppLogger.debug('Crash reporting not set: ${error.runtimeType}');
    }
  }

  /// Shows the Mushaf as [mode], as the person chose: the app no longer
  /// switches it back by itself (see [AppSettings.textUntilOnline]).
  Future<void> chooseReaderMode(ReaderMode mode) async {
    final current = state.value;
    if (current == null) return;
    await save(current.copyWith(readerMode: mode, textUntilOnline: false));
  }
}
