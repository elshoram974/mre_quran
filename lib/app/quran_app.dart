import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/input/app_scroll_behavior.dart';
import '../core/features/features_provider.dart';
import '../core/haptics/haptics.dart';
import '../core/l10n/l10n.dart';
import '../core/notifications/reminder_payload.dart';
import '../core/push/push_providers.dart';
import '../core/sounds/count_sounds.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_system_bars.dart';
import '../core/widgets/snack_bars_over_modals.dart';
import '../features/occasions/application/occasions_provider.dart';
import '../features/app_update/presentation/update_gate.dart';
import '../features/adhan/application/adhan_providers.dart';
import '../features/adhan/presentation/adhan_suggestion_scope.dart';
import '../features/adhan/presentation/in_app_adhan_scope.dart';
import '../features/startup/application/startup_providers.dart';
import '../features/startup/presentation/launch_gate.dart';
import '../features/adhkar/presentation/adhkar_widget_sync_scope.dart';
import '../features/privacy/presentation/policy_update_gate.dart';
import '../features/fasting/application/fasting_reminders_provider.dart';
import '../features/prayer/application/prayer_alarms_provider.dart';
import '../features/prayer/application/prayer_provider.dart';
import '../features/prayer/presentation/prayer_widget_sync_scope.dart';
import '../features/reminders/application/custom_reminders_provider.dart';
import '../features/reminders/application/reminder_clock_watcher.dart';
import '../features/adhkar/application/reminders_provider.dart';
import '../features/adhkar/application/weekly_reminders_provider.dart';
import '../features/mushaf/application/mushaf_packs.dart';
import '../features/rating/application/rating_providers.dart';
import '../features/settings/application/push_sync_provider.dart';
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
    ref.listen(
      settingsProvider.select((value) => value.value?.countingSounds),
      (_, enabled) {
        if (enabled != null) CountSounds.enabled = enabled;
      },
    );
    // Keeps the reminder schedule in step with the saved choices and language
    // from the first frame, and opens the list of a tapped reminder.
    ref
      ..listen(remindersProvider, (_, _) {})
      ..listen(weeklyRemindersProvider, (_, _) {})
      ..listen(prayerProvider, (_, _) {})
      ..listen(fastingRemindersProvider, (_, _) {})
      ..listen(occasionRemindersProvider, (_, _) {})
      ..listen(customRemindersProvider, (_, _) {})
      ..listen(prayerAlarmsProvider, (_, _) {})
      ..listen(reminderClockWatcherProvider, (_, _) {})
      // Keeps the announcements' topics in step with the person's switch.
      ..listen(pushSyncProvider, (_, _) {})
      ..listen(pushTapsProvider, (_, next) {
        final tap = next.value;
        if (tap != null) {
          final launch = ref.read(launchTargetProvider.notifier)
            ..openedElsewhere();
          unawaited(
            openReminder(
              ref.read(routerProvider),
              ReminderPayload.push(tap.payload),
            ).whenComplete(launch.opened),
          );
        }
      })
      // Counts this open of the app towards asking for a rating.
      ..listen(ratingProvider, (_, _) {})
      ..listen(reminderTapsProvider, (_, next) {
        final tap = next.value;
        if (tap != null) {
          final launch = ref.read(launchTargetProvider.notifier)
            ..openedElsewhere();
          unawaited(
            openReminder(
              ref.read(routerProvider),
              tap.payload,
              openSurah: ref.read(reminderSurahOpenerProvider),
              skipAlarm: ref.read(reminderAlarmSkipperProvider),
              features: ref.read(featuresProvider),
            ).whenComplete(launch.opened),
          );
        }
      })
      ..listen(packNotificationTapsProvider, (_, next) {
        // The download's notification opens the page where it is controlled.
        if (next.value != null) {
          final launch = ref.read(launchTargetProvider.notifier)
            ..openedElsewhere();
          final router = ref.read(routerProvider);
          closeOpenSheets(router);
          router.go(AppRoute.settings.path);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            unawaited(router.push<void>(AppRoute.settingsOffline.path));
            launch.opened();
          });
        }
      })
      ..listen(adhanTapsProvider, (_, next) {
        final tap = next.value;
        if (tap != null) {
          final launch = ref.read(launchTargetProvider.notifier)
            ..openedElsewhere();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              unawaited(
                openReminder(
                  ref.read(routerProvider),
                  tap.payload,
                  openSurah: ref.read(reminderSurahOpenerProvider),
                  skipAlarm: ref.read(reminderAlarmSkipperProvider),
                  features: ref.read(featuresProvider),
                ).whenComplete(launch.opened),
              );
            }
          });
          WidgetsBinding.instance.ensureVisualUpdate();
        }
      });
    return MaterialApp.router(
      // The name the system shows (the recent apps list) follows the phone's
      // language, like the launcher's, not the language chosen in the app.
      onGenerateTitle: (context) =>
          systemAppTitle(WidgetsBinding.instance.platformDispatcher.locale),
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
      scrollBehavior: const AppScrollBehavior(),
      // The native launch screen stays until the first screen is ready.
      builder: (context, child) => _ReduceMotion(
        reduce: look.reduceMotion,
        child: AppSystemBars(
          child: SnackBarsOverModals(
            modals: ref.watch(modalRoutesProvider),
            child: LaunchGate(
              child: UpdateGate(
                child: PolicyUpdateGate(
                  child: AdhanSuggestionScope(
                    child: InAppAdhanScope(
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
