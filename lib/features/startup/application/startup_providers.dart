import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/router.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import '../../adhan/application/adhan_providers.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../settings/domain/app_settings.dart';
import '../data/last_tab_repository.dart';

/// Provides the last-tab store.
final lastTabRepositoryProvider = Provider<LastTabRepository>(
  (ref) => LocalLastTabRepository(SharedPreferencesAsync()),
);

/// Route the router opens first. `main` overrides it with the resolved value.
final initialLocationProvider = Provider<String>((ref) => AppRoute.reader.path);

/// Chooses the first route from the startup setting and the saved tab.
///
/// A tab saved under a path that has since moved opens at its new path; a
/// saved path that is not a current top-level tab falls back to the Mushaf.
String resolveInitialLocation(StartupBehavior behavior, String? lastTabPath) {
  if (behavior == StartupBehavior.reader) return AppRoute.reader.path;
  final saved = AppRoute.moved[lastTabPath] ?? lastTabPath;
  final known = AppRoute.tabs.any((tab) => tab.path == saved);
  return known ? saved! : AppRoute.reader.path;
}

/// Whether the Mushaf has put its first page on screen: its artwork, the
/// text standing in for it, or a notice that it cannot be had.
final readerPaintedProvider = NotifierProvider<ReaderPainted, bool>(
  ReaderPainted.new,
);

/// Notes the Mushaf's first page on screen.
class ReaderPainted extends Notifier<bool> {
  @override
  bool build() => false;

  /// Called by a page view once it shows something other than a
  /// placeholder.
  void painted() {
    if (!state) state = true;
  }
}

/// What the launch screen waits to see drawn.
enum LaunchTarget {
  /// The Mushaf's page.
  mushaf,

  /// A screen still being opened over it, from a notification, a widget or
  /// a shortcut.
  opening,

  /// Another screen, open: the tab the app starts on, or what was opened.
  screen,
}

/// Where the launch is heading.
final launchTargetProvider =
    NotifierProvider<LaunchTargetNotifier, LaunchTarget>(
      LaunchTargetNotifier.new,
    );

/// Owns [launchTargetProvider].
class LaunchTargetNotifier extends Notifier<LaunchTarget> {
  @override
  LaunchTarget build() {
    // A reminder that started the app is opening already: the router opens
    // it after the first frame.
    if (ref.watch(reminderSchedulerProvider).launchPayload != null) {
      return LaunchTarget.opening;
    }
    return ref.watch(initialLocationProvider) == AppRoute.reader.path
        ? LaunchTarget.mushaf
        : LaunchTarget.screen;
  }

  /// Notes that another screen is being opened over the Mushaf. Follow it
  /// with [opened] once the router has been told where to go.
  void openedElsewhere() => state = LaunchTarget.opening;

  /// Notes that the screen being opened is now the router's.
  void opened() {
    if (ref.mounted && state == LaunchTarget.opening) {
      state = LaunchTarget.screen;
    }
  }
}

/// Whether the first screen is ready to be seen, so the splash can give way
/// without any loading showing. On the Mushaf: the Quran text is read and its
/// page is on screen; they load at the same time, both behind the splash. On
/// any other screen: it is open (LaunchGate then waits for it to draw).
final startupReadyProvider = Provider<bool>((ref) {
  // What a tap on the adhan's or an alarm's notice asked for is not known
  // until Android answers; the Mushaf is not shown ahead of it.
  final tapped = ref.watch(adhanLaunchProvider);
  if (tapped.isLoading) return false;
  switch (ref.watch(launchTargetProvider)) {
    case LaunchTarget.opening:
      return false;
    case LaunchTarget.screen:
      return true;
    case LaunchTarget.mushaf:
      if (tapped.value != null) return false;
      final text = ref.watch(quranTextProvider);
      final read = text.hasValue || text.hasError;
      return read && ref.watch(readerPaintedProvider);
  }
});
