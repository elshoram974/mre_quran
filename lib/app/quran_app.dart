import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/haptics/haptics.dart';
import '../core/l10n/l10n.dart';
import '../core/theme/app_theme.dart';
import '../features/app_update/presentation/update_gate.dart';
import '../features/adhan/application/adhan_providers.dart';
import '../features/adhan/presentation/adhan_suggestion_scope.dart';
import '../features/startup/application/startup_providers.dart';
import '../features/startup/presentation/launch_gate.dart';
import '../features/adhkar/presentation/adhkar_widget_sync_scope.dart';
import '../features/fasting/application/fasting_reminders_provider.dart';
import '../features/prayer/application/prayer_alarms_provider.dart';
import '../features/prayer/application/prayer_provider.dart';
import '../features/prayer/presentation/prayer_widget_sync_scope.dart';
import '../features/reminders/application/custom_reminders_provider.dart';
import '../features/reminders/application/reminder_clock_watcher.dart';
import '../features/adhkar/application/reminders_provider.dart';
import '../features/adhkar/application/weekly_reminders_provider.dart';
import '../features/mushaf/application/mushaf_packs.dart';
import '../features/settings/application/settings_provider.dart';
import '../features/settings/domain/app_settings.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_shortcuts.dart';
import 'reminder_opener.dart';
import 'router.dart';
import '../core/notifications/reminder_scheduler_provider.dart';

class QuranApp extends ConsumerWidget {
  const QuranApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only what the app itself is built from: any other setting, a text
    // size step say, leaves MaterialApp, the router and the chrome alone.
    final look = ref.watch(
      settingsProvider.select((value) {
        final settings = value.value ?? const AppSettings();
        return (
          theme: settings.theme,
          accent: settings.accent,
          locale: settings.locale,
          themeMode: settings.materialThemeMode,
          reduceMotion: settings.reduceMotion,
        );
      }),
    );
    final reduceMotion =
        look.reduceMotion || MediaQuery.disableAnimationsOf(context);
    ref.listen(
      settingsProvider.select((value) => value.value?.hapticsEnabled),
      (_, enabled) {
        if (enabled == null) return;
        Haptics.enabled = enabled;
        unawaited(Haptics.syncWidgetSetting(enabled));
      },
    );
    // Keeps the reminder schedule in step with the saved choices and language
    // from the first frame, and opens the list of a tapped reminder.
    ref
      ..listen(remindersProvider, (_, _) {})
      ..listen(weeklyRemindersProvider, (_, _) {})
      ..listen(prayerProvider, (_, _) {})
      ..listen(fastingRemindersProvider, (_, _) {})
      ..listen(customRemindersProvider, (_, _) {})
      ..listen(prayerAlarmsProvider, (_, _) {})
      ..listen(reminderClockWatcherProvider, (_, _) {})
      ..listen(reminderTapsProvider, (_, next) {
        final tap = next.value;
        if (tap != null) {
          ref.read(opensOnReaderProvider.notifier).openedElsewhere();
          unawaited(
            openReminder(
              ref.read(routerProvider),
              tap.payload,
              openSurah: ref.read(reminderSurahOpenerProvider),
              skipAlarm: ref.read(reminderAlarmSkipperProvider),
            ),
          );
        }
      })
      ..listen(packNotificationTapsProvider, (_, next) {
        // The download's notification opens the page where it is controlled.
        if (next.value != null) {
          ref.read(opensOnReaderProvider.notifier).openedElsewhere();
          final router = ref.read(routerProvider);
          closeOpenSheets(router);
          router.go(AppRoute.settings.path);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            unawaited(router.push<void>(AppRoute.settingsOffline.path));
          });
        }
      })
      ..listen(adhanTapsProvider, (_, next) {
        final tap = next.value;
        if (tap != null) {
          ref.read(opensOnReaderProvider.notifier).openedElsewhere();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              unawaited(
                openReminder(
                  ref.read(routerProvider),
                  tap.payload,
                  openSurah: ref.read(reminderSurahOpenerProvider),
                  skipAlarm: ref.read(reminderAlarmSkipperProvider),
                ),
              );
            }
          });
          WidgetsBinding.instance.ensureVisualUpdate();
        }
      });
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      locale: look.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      // A change of paper or accent animates: MaterialApp interpolates
      // the themes, extensions included. Not when motion is reduced.
      theme: AppTheme.of(look.theme.dayPaper, look.accent),
      darkTheme: AppTheme.of(look.theme.nightPaper, look.accent),
      themeMode: look.themeMode,
      themeAnimationStyle: reduceMotion ? AnimationStyle.noAnimation : null,
      routerConfig: ref.watch(routerProvider),
      // The native launch screen stays until the first screen is ready.
      builder: (context, child) => _ReduceMotion(
        reduce: look.reduceMotion,
        child: _SystemBars(
          child: LaunchGate(
            child: UpdateGate(
              child: AdhanSuggestionScope(
                child: AppShortcutsScope(
                  child: AdhkarWidgetSyncScope(
                    child: PrayerWidgetSyncScope(child: child!),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Turns animations off below it when the person chose reduced motion in
/// the app, whatever the system says. Below MaterialApp, so a change of the
/// window's metrics (each frame of the keyboard) rebuilds only this.
class _ReduceMotion extends StatelessWidget {
  const _ReduceMotion({required this.reduce, required this.child});

  /// Whether the app's own setting reduces motion.
  final bool reduce;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    return MediaQuery(
      data: reduce ? data.copyWith(disableAnimations: true) : data,
      child: child,
    );
  }
}

/// The app draws edge to edge (required from Android 15): the status and
/// navigation bars are transparent over the app's own surface, with icons
/// that contrast with the current theme. Screens keep clear of the bars with
/// the system insets.
class _SystemBars extends StatelessWidget {
  const _SystemBars({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final icons = dark ? Brightness.light : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: icons,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: icons,
        // No grey scrim behind the three-button bar: the paper shows through
        // and the buttons take the theme's contrast instead.
        systemNavigationBarContrastEnforced: false,
        systemStatusBarContrastEnforced: false,
      ),
      child: child,
    );
  }
}
