import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mre_quran/core/crash/crash_reporter.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';

import '../../../helpers/memory_settings_repository.dart';

void main() {
  group('SettingsNotifier', () {
    test('loads and persists an updated preference', () async {
      final repository = MemorySettingsRepository();
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          crashReporterProvider.overrideWithValue(FakeCrashReporter()),
        ],
      );
      addTearDown(container.dispose);

      expect(
        await container.read(settingsProvider.future),
        repository.settings,
      );

      await container
          .read(settingsProvider.notifier)
          .save(
            const AppSettings(
              theme: AppThemePreference.sepia,
              localeCode: 'en',
            ),
          );

      expect(repository.settings.theme, AppThemePreference.sepia);
      expect(repository.settings.localeCode, 'en');
    });

    test('the person choosing the reader\'s mode ends the text the app '
        'chose offline', () async {
      final repository = MemorySettingsRepository()
        ..settings = const AppSettings(
          readerMode: ReaderMode.text,
          textUntilOnline: true,
        );
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          crashReporterProvider.overrideWithValue(FakeCrashReporter()),
        ],
      );
      addTearDown(container.dispose);
      await container.read(settingsProvider.future);
      await container
          .read(settingsProvider.notifier)
          .chooseReaderMode(ReaderMode.text);
      expect(repository.settings.readerMode, ReaderMode.text);
      expect(repository.settings.textUntilOnline, isFalse);
    });

    test('applies at once and rolls back when saving fails', () async {
      final repository = MemorySettingsRepository();
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          crashReporterProvider.overrideWithValue(FakeCrashReporter()),
        ],
      );
      addTearDown(container.dispose);
      await container.read(settingsProvider.future);
      repository.fail = true;

      await container
          .read(settingsProvider.notifier)
          .save(const AppSettings(theme: AppThemePreference.dark));

      expect(container.read(settingsProvider).value, repository.settings);
    });

    test('shows the new value before storage finishes', () async {
      final repository = MemorySettingsRepository();
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          crashReporterProvider.overrideWithValue(FakeCrashReporter()),
        ],
      );
      addTearDown(container.dispose);
      await container.read(settingsProvider.future);

      final pending = container
          .read(settingsProvider.notifier)
          .save(const AppSettings(theme: AppThemePreference.dark));

      expect(
        container.read(settingsProvider).value?.theme,
        AppThemePreference.dark,
      );
      expect(container.read(settingsProvider).isLoading, isFalse);
      await pending;
    });

    test('crash reports are on until the person turns them off', () {
      expect(const AppSettings().crashReportsEnabled, isTrue);
    });

    test('persists turning crash reports off', () async {
      final repository = MemorySettingsRepository();
      final crashReporter = FakeCrashReporter();
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          crashReporterProvider.overrideWithValue(crashReporter),
        ],
      );
      addTearDown(container.dispose);
      await container.read(settingsProvider.future);

      await container
          .read(settingsProvider.notifier)
          .save(const AppSettings(crashReportsEnabled: false));

      expect(repository.settings.crashReportsEnabled, isFalse);
      // Once for what was loaded, once for the person's choice.
      expect(crashReporter.enabledValues, [true, false]);
    });

    test('settings that main could not read apply the person\'s choice '
        'when they load', () async {
      final repository = MemorySettingsRepository()
        ..settings = const AppSettings(crashReportsEnabled: false);
      final crashReporter = FakeCrashReporter();
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          crashReporterProvider.overrideWithValue(crashReporter),
        ],
      );
      addTearDown(container.dispose);
      await container.read(settingsProvider.future);
      expect(crashReporter.enabledValues, [false]);
    });

    test('settings main already read and applied are not applied again, nor '
        'is a change to something else', () async {
      final repository = MemorySettingsRepository();
      final crashReporter = FakeCrashReporter();
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          crashReporterProvider.overrideWithValue(crashReporter),
          initialSettingsProvider.overrideWithValue((
            settings: repository.settings,
          )),
        ],
      );
      addTearDown(container.dispose);
      await container.read(settingsProvider.future);
      await container
          .read(settingsProvider.notifier)
          .save(repository.settings.copyWith(reduceMotion: true));
      expect(crashReporter.enabledValues, isEmpty);
    });

    test('a reporter that fails does not undo the saved settings', () async {
      final repository = MemorySettingsRepository();
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          crashReporterProvider.overrideWithValue(
            FakeCrashReporter(failing: true),
          ),
          initialSettingsProvider.overrideWithValue((
            settings: repository.settings,
          )),
        ],
      );
      addTearDown(container.dispose);
      await container.read(settingsProvider.future);
      await container
          .read(settingsProvider.notifier)
          .save(repository.settings.copyWith(crashReportsEnabled: false));
      expect(
        container.read(settingsProvider).value?.crashReportsEnabled,
        isFalse,
      );
      expect(repository.settings.crashReportsEnabled, isFalse);
    });
  });
}

class FakeCrashReporter implements CrashReporter {
  FakeCrashReporter({this.failing = false});

  final bool failing;
  final List<bool> enabledValues = [];

  @override
  Future<void> setCollectionEnabled(bool enabled) async {
    enabledValues.add(enabled);
    if (failing) throw StateError('not ready');
  }

  @override
  Future<void> log(String message) async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {}

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) async {}
}
