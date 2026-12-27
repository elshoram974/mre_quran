import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/features/features_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/maps/map_services.dart';
import 'package:go_router/go_router.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/application/favorites_provider.dart';
import 'package:mre_quran/features/adhkar/application/reminders_provider.dart';
import 'package:mre_quran/features/adhkar/application/weekly_reminders_provider.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/adhkar/domain/weekly_reminder.dart';
import 'package:mre_quran/features/adhkar/presentation/adhkar_favorites_page.dart';
import 'package:mre_quran/features/adhkar/presentation/adhkar_group_page.dart';
import 'package:mre_quran/features/adhkar/presentation/adhkar_session_page.dart';
import 'package:mre_quran/features/fasting/application/fasting_reminders_provider.dart';
import 'package:mre_quran/features/fasting/domain/sunnah_fasts.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer_guide/application/prayer_guide_providers.dart';
import 'package:mre_quran/features/reminders/application/custom_reminders_provider.dart';
import 'package:mre_quran/features/reminders/presentation/reminder_editor_page.dart';
import 'package:mre_quran/features/reminders/presentation/reminders_page.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/tools/application/tools_search_providers.dart';
import 'package:mre_quran/features/tools/presentation/tools_page.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import 'adhkar_fixtures.dart';
import 'fake_prayer_guide_source.dart';
import 'fake_quran_metadata_source.dart';
import 'fake_quran_text_source.dart';
import 'memory_custom_reminders_repository.dart';
import 'memory_fasting_repository.dart';
import 'memory_settings_repository.dart';

import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';

import 'prayer_alarm_fixtures.dart';

/// Pumps the Tools tab with fake stores, at 09:00 on a fixed day unless [now]
/// says otherwise. With [prayerDay] the prayer times are known. With
/// [at] (a page under the tab, such as [AppRoute.toolsAdhkar]) that
/// page opens over the tab. Without [searchPrayerGuide] the tab's search
/// looks through the adhkar and the duas only. With [hold] the bundled adhkar
/// and prayer guide are read only once it completes, and the page is pumped
/// once, unsettled. [settings] stands in for the saved settings.
Future<FakeReminderScheduler> pumpAdhkarApp(
  WidgetTester tester, {
  String at = '/tools',
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
  bool allowNotifications = true,
  AdhkarCatalog? catalog,
  MemoryFavoritesRepository? favorites,
  FakeLocationSource? location,
  double adhkarFontScale = 1,
  List<WeeklyReminder>? weeklyReminders,
  MemoryFastingRepository? fasting,
  MemoryCustomRemindersRepository? customReminders,
  MemoryRemindersRepository? reminders,
  PrayerDay? prayerDay,
  DateTime? now,
  bool searchPrayerGuide = true,
  MemorySettingsRepository? settings,
  Future<void>? hold,
  Features? features,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  // The bundle keeps the weekly reminders it read as a future of the test
  // that read them, which no later test runs; each test reads them afresh.
  rootBundle.evict(weeklyRemindersAsset);
  final scheduler = FakeReminderScheduler(allow: allowNotifications);
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: AppRoute.tools.path,
        builder: (_, _) => const Scaffold(body: ToolsPage()),
        routes: toolsRoutes(),
      ),
      GoRoute(
        path: AppRoute.adhkarSession.path,
        builder: (_, state) =>
            AdhkarSessionPage(collectionId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoute.adhkarFavorites.path,
        builder: (_, _) => const AdhkarFavoritesPage(),
      ),
      GoRoute(
        path: AppRoute.adhkarGroup.path,
        builder: (_, state) =>
            AdhkarGroupPage(groupId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoute.reminders.path,
        builder: (_, _) => const RemindersPage(),
      ),
      // The features the tab opens stand in as their names.
      for (final route in [
        AppRoute.mosques,
        AppRoute.qibla,
        AppRoute.prayerAlarms,
        AppRoute.prayerCalendar,
        AppRoute.listen,
      ])
        GoRoute(
          path: route.path,
          builder: (_, _) => Scaffold(body: Text(route.name)),
        ),
      GoRoute(
        path: AppRoute.reminderEdit.path,
        builder: (_, state) => ReminderEditorPage(
          reminderId: state.pathParameters['id'] == 'new'
              ? null
              : state.pathParameters['id'],
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        googleMapsAvailableProvider.overrideWith((ref) => true),
        adhkarSourceProvider.overrideWithValue(FakeAdhkarSource(catalog, hold)),
        prayerGuideSourceProvider.overrideWithValue(
          FakePrayerGuideSource(hold),
        ),
        adhkarProgressRepositoryProvider.overrideWithValue(
          MemoryAdhkarProgressRepository(),
        ),
        remindersRepositoryProvider.overrideWithValue(
          reminders ?? MemoryRemindersRepository(),
        ),
        customRemindersRepositoryProvider.overrideWithValue(
          customReminders ?? MemoryCustomRemindersRepository(),
        ),
        weeklyRemindersRepositoryProvider.overrideWithValue(
          MemoryRemindersRepository(),
        ),
        // The fasting reminders are off unless a test is about them.
        prayerAlarmsRepositoryProvider.overrideWithValue(
          MemoryPrayerAlarmsRepository(),
        ),
        prayerAlarmPlatformProvider.overrideWithValue(
          FakePrayerAlarmPlatform(),
        ),
        fastingRepositoryProvider.overrideWithValue(
          fasting ??
              (MemoryFastingRepository()
                ..settings = const FastingSettings(fasts: {})),
        ),
        if (weeklyReminders != null)
          weeklyReminderCatalogProvider.overrideWith(
            (ref) async => weeklyReminders,
          ),
        reminderSchedulerProvider.overrideWithValue(scheduler),
        adhkarFavoritesRepositoryProvider.overrideWithValue(
          favorites ?? MemoryFavoritesRepository(),
        ),
        prayerRepositoryProvider.overrideWithValue(MemoryPrayerRepository()),
        if (prayerDay != null) prayerDayProvider.overrideWithValue(prayerDay),
        locationSourceProvider.overrideWithValue(
          location ??
              FakeLocationSource(requestResult: PrayerPlace(30.04, 31.24)),
        ),
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
        settingsRepositoryProvider.overrideWithValue(
          settings ??
              (MemorySettingsRepository()
                ..settings = MemorySettingsRepository().settings.copyWith(
                  adhkarFontScale: adhkarFontScale,
                )),
        ),
        clockProvider.overrideWithValue(() => now ?? DateTime(2026, 10, 8, 9)),
        if (features != null)
          initialFeaturesProvider.overrideWithValue(features),
        ...overrides,
        if (!searchPrayerGuide)
          toolsSearchSourcesProvider.overrideWith(
            (ref) => [
              for (final section in AdhkarSection.values)
                AdhkarToolsSearchSource(
                  section,
                  () => ref.read(adhkarSearchIndexProvider.future),
                ),
            ],
          ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: Locale(locale),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: theme ?? AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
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
  return scheduler;
}

/// Taps [finder] after scrolling it into view, as a person would.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await scrollToFind(tester, finder);
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
}

/// Scrolls the page until [finder] is built: a long page builds only what is
/// near the screen.
Future<void> scrollToFind(WidgetTester tester, Finder finder) async {
  final page = find.byType(Scrollable).first;
  for (var i = 0; i < 20 && finder.evaluate().isEmpty; i++) {
    await tester.drag(page, const Offset(0, -200));
    await tester.pumpAndSettle();
  }
}

/// Opens the morning list as a page, the way "show as a list" does.
Future<void> openList(WidgetTester tester, {String id = 'morning'}) async {
  GoRouter.of(tester.element(find.byType(ToolsPage))).push('/adhkar/$id');
  await tester.pumpAndSettle();
}
