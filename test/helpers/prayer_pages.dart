import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/maps/map_services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/hints/hints.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alarm.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer/presentation/iqama_page.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_alarms_page.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_tuning_page.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import 'adhkar_fixtures.dart';
import 'memory_settings_repository.dart';
import 'no_hints_repository.dart';
import 'prayer_alarm_fixtures.dart';
import 'prayer_soon_fixtures.dart';
import 'adhan_fixtures.dart';

import 'package:mre_quran/core/maps/place_name_provider.dart';

/// What a prayer page test can look at after [pumpPrayerPage].
class PrayerPageHarness {
  /// Creates the harness.
  PrayerPageHarness({
    required this.repository,
    required this.scheduler,
    required this.soon,
    required this.alarms,
    required this.alarmClock,
    required this.appSettings,
  });

  /// The saved app settings.
  final MemorySettingsRepository appSettings;

  /// The saved prayer alarms.
  final MemoryPrayerAlarmsRepository alarms;

  /// The rings handed to Android's alarm clock.
  final FakePrayerAlarmPlatform alarmClock;

  /// The saved prayer choices and place.
  final MemoryPrayerRepository repository;

  /// What was scheduled.
  final FakeReminderScheduler scheduler;

  /// The countdown reminders handed to the platform.
  final FakePrayerSoonPlatform soon;
}

/// Pumps [home] (the tuning page unless given) over fake stores at [now] (nine
/// in the morning of 8 October 2026 unless given), with the pages that lead from the prayer times
/// routed too. With [use24Hour] the phone is set to the 24-hour clock; without
/// [exact] it does not allow exact alarms. With [hold] the saved choices
/// are read only once it completes, and the page is pumped once, unsettled.
/// Without [placed] no place is saved. Without [fillsScreen] a ringing alarm
/// may not fill the screen; without
/// [alarmClock] the phone has no alarm clock for the app (iOS before 26).
/// [location] is the phone's location, finding nothing unless given.
/// [overrides] are added to the fakes, and [routes] to the pages routed.
/// Without [googleMaps] the phone cannot draw Google's maps.
Future<PrayerPageHarness> pumpPrayerPage(
  WidgetTester tester, {
  Widget? home,
  PrayerPlace? place,
  bool placed = true,
  PrayerSettings settings = const PrayerSettings(),
  bool allowNotifications = true,
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
  DateTime? now,
  // A clock the test moves, in place of [now].
  DateTime Function()? clock,
  bool use24Hour = false,
  bool exact = true,
  Future<void>? hold,
  List<PrayerAlarm> alarms = const [],
  bool fillsScreen = true,
  bool alarmClock = true,
  bool extras = true,
  FakeLocationSource? location,
  FakePlaceNameSource? names,
  FakeAdhanPlatform? adhan,
  List<Override> overrides = const [],
  List<RouteBase> routes = const [],
  bool googleMaps = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final harness = PrayerPageHarness(
    repository: MemoryPrayerRepository()
      ..place = placed ? place ?? PrayerPlace(30.04, 31.24) : null
      ..settings = settings
      ..hold = hold,
    scheduler: FakeReminderScheduler(allow: allowNotifications)
      ..exactAllowed = exact,
    soon: FakePrayerSoonPlatform(),
    alarms: MemoryPrayerAlarmsRepository()..alarms = [...alarms],
    alarmClock: FakePrayerAlarmPlatform()
      ..fillsScreen = fillsScreen
      ..supported = alarmClock
      ..extras = extras,
    appSettings: MemorySettingsRepository()
      ..settings = AppSettings(localeCode: locale),
  );
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => home ?? const PrayerTuningPage()),
      GoRoute(
        path: AppRoute.prayerTuning.path,
        builder: (_, _) => const PrayerTuningPage(),
      ),
      GoRoute(path: AppRoute.iqama.path, builder: (_, _) => const IqamaPage()),
      GoRoute(
        path: AppRoute.prayerAlarms.path,
        builder: (_, _) => const PrayerAlarmsPage(),
      ),
      GoRoute(
        path: AppRoute.prayerAlarmEdit.path,
        builder: (_, state) {
          final id = state.pathParameters['id'];
          return PrayerAlarmEditorPage(alarmId: id == 'new' ? null : id);
        },
      ),
      ...routes,
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        googleMapsAvailableProvider.overrideWith((ref) => googleMaps),
        hintsRepositoryProvider.overrideWithValue(NoHintsRepository()),
        reminderSchedulerProvider.overrideWithValue(harness.scheduler),
        prayerSoonPlatformProvider.overrideWithValue(harness.soon),
        // A phone that cannot play the adhan by itself: the alerts at the
        // prayer time stay notices, and no call reaches a real channel.
        adhanPlatformProvider.overrideWithValue(
          adhan ?? FakeAdhanPlatform(supported: false),
        ),
        locationSourceProvider.overrideWithValue(
          location ?? FakeLocationSource(),
        ),
        placeNameSourceProvider.overrideWithValue(
          names ?? FakePlaceNameSource(),
        ),
        prayerRepositoryProvider.overrideWithValue(harness.repository),
        prayerAlarmsRepositoryProvider.overrideWithValue(harness.alarms),
        prayerAlarmPlatformProvider.overrideWithValue(harness.alarmClock),
        clockProvider.overrideWithValue(
          clock ?? () => now ?? DateTime(2026, 10, 8, 9),
        ),
        settingsRepositoryProvider.overrideWithValue(harness.appSettings),
        ...overrides,
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: Locale(locale),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: theme ?? AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            alwaysUse24HourFormat: use24Hour,
          ),
          child: child!,
        ),
      ),
    ),
  );
  if (hold != null) {
    await tester.pump();
  } else {
    await tester.pumpAndSettle();
  }
  return harness;
}

/// Scrolls the page until [finder] is built and on screen.
Future<void> revealOnPage(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}
