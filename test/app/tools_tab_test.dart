import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/app_shortcuts.dart';
import 'package:mre_quran/app/quran_app.dart';
import 'package:mre_quran/app/reminder_opener.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/application/favorites_provider.dart';
import 'package:mre_quran/features/adhkar/application/reminders_provider.dart';
import 'package:mre_quran/features/adhkar/presentation/adhkar_section_page.dart';
import 'package:mre_quran/features/bookmarks/application/bookmarks_provider.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/core/widgets/app_search_button.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/startup/application/startup_providers.dart';
import 'package:mre_quran/features/recitation/presentation/listen_page.dart';
import 'package:mre_quran/features/tools/application/tools_feature_search.dart';
import 'package:mre_quran/features/tools/application/tools_search_providers.dart';
import 'package:mre_quran/features/tools/domain/tools_feature.dart';
import 'package:mre_quran/features/tools/presentation/tools_page.dart';

import '../helpers/adhan_fixtures.dart';
import '../helpers/adhkar_fixtures.dart';
import '../helpers/fake_quran_metadata_source.dart';
import '../helpers/fake_quran_text_source.dart';
import '../helpers/memory_bookmarks_repository.dart';
import '../helpers/memory_last_tab_repository.dart';
import '../helpers/memory_reading_position_repository.dart';
import '../helpers/memory_settings_repository.dart';

import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';

import '../helpers/prayer_alarm_fixtures.dart';

/// The whole app, opened at [start], with fake stores.
Future<ProviderContainer> _pump(
  WidgetTester tester,
  String start, {
  String locale = 'ar',
  List<dynamic> extra = const [],
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final settings = MemorySettingsRepository();
  settings.settings = settings.settings.copyWith(localeCode: locale);
  final container = ProviderContainer(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(settings),
      lastTabRepositoryProvider.overrideWithValue(MemoryLastTabRepository()),
      initialLocationProvider.overrideWithValue(start),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      readingPositionRepositoryProvider.overrideWithValue(
        MemoryReadingPositionRepository(),
      ),
      quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
      bookmarksRepositoryProvider.overrideWithValue(
        MemoryBookmarksRepository(),
      ),
      adhkarSourceProvider.overrideWithValue(FakeAdhkarSource(null)),
      adhkarProgressRepositoryProvider.overrideWithValue(
        MemoryAdhkarProgressRepository(),
      ),
      remindersRepositoryProvider.overrideWithValue(
        MemoryRemindersRepository(),
      ),
      adhkarFavoritesRepositoryProvider.overrideWithValue(
        MemoryFavoritesRepository(),
      ),
      prayerAlarmsRepositoryProvider.overrideWithValue(
        MemoryPrayerAlarmsRepository(),
      ),
      prayerAlarmPlatformProvider.overrideWithValue(FakePrayerAlarmPlatform()),
      prayerRepositoryProvider.overrideWithValue(MemoryPrayerRepository()),
      locationSourceProvider.overrideWithValue(FakeLocationSource()),
      reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
      adhanPlatformProvider.overrideWithValue(FakeAdhanPlatform()),
      ...extra.cast(),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const QuranApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('the Listen feature found by search opens the tab, and Back '
      'never traps', (tester) async {
    final container = await _pump(
      tester,
      AppRoute.tools.path,
      extra: [
        toolsSearchSourcesProvider.overrideWithValue(const [
          FeaturesToolsSearchSource(),
        ]),
      ],
    );
    await tester.tap(find.byType(AppSearchButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'استماع');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.textContaining('الاستماع للقرآن').last);
    await tester.pumpAndSettle();
    expect(find.byType(ListenPage), findsOneWidget);
    // Back leaves the Listen tab: it is a tab, nothing is stacked over it.
    final router = container.read(routerProvider);
    expect(router.canPop(), isFalse);
  });

  testWidgets('the Listen feature opens the Listen tab', (tester) async {
    await _pump(tester, AppRoute.tools.path);
    final tile = find.byKey(const ValueKey(ToolsFeature.listen));
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ToolsPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('الاستماع للقرآن'), findsOneWidget);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byType(ListenPage), findsOneWidget);
  });

  for (final (locale, label) in [('ar', 'أدوات'), ('en', 'Tools')]) {
    testWidgets('the tab is named "$label" in the bar and over the page', (
      tester,
    ) async {
      await _pump(tester, AppRoute.tools.path, locale: locale);
      expect(find.byType(ToolsPage), findsOneWidget);
      // The chosen tab's chip and the bar's title.
      expect(find.text(label), findsNWidgets(2));
      expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
    });
  }

  testWidgets('a link to the old Adhkar tab opens the Tools tab', (
    tester,
  ) async {
    await _pump(tester, '/duas');
    expect(find.byType(ToolsPage), findsOneWidget);
  });

  testWidgets('a link to a section opens it over the tab; back returns to the '
      'tab', (tester) async {
    final container = await _pump(tester, AppRoute.toolsDuas.path);
    expect(find.byType(AdhkarSectionPage), findsOneWidget);
    container.read(routerProvider).pop();
    await tester.pumpAndSettle();
    expect(find.byType(AdhkarSectionPage), findsNothing);
    expect(find.byType(ToolsPage), findsOneWidget);
  });

  testWidgets('a notice for a list opens its steps over the Tools tab', (
    tester,
  ) async {
    final container = await _pump(tester, AppRoute.reader.path);
    unawaited(
      openReminder(
        container.read(routerProvider),
        ReminderPayload.forCollection('evening'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('الخطوة ١ من'), findsOneWidget);
    expect(find.byType(ToolsPage, skipOffstage: false), findsOneWidget);
  });

  testWidgets('a notice or widget with no list opens the adhkar section over '
      'the Tools tab', (tester) async {
    final container = await _pump(tester, AppRoute.reader.path);
    await openReminder(
      container.read(routerProvider),
      ReminderPayload.adhkarHome,
    );
    await tester.pumpAndSettle();
    final page = tester.widget<AdhkarSectionPage>(
      find.byType(AdhkarSectionPage),
    );
    expect(page.section.name, 'adhkar');
    expect(find.byType(ToolsPage, skipOffstage: false), findsOneWidget);
  });

  testWidgets('the adhkar shortcut opens the adhkar section over the Tools '
      'tab', (tester) async {
    final container = await _pump(tester, AppRoute.reader.path);
    await AppShortcut.adhkar.open(container.read(routerProvider));
    await tester.pumpAndSettle();
    final page = tester.widget<AdhkarSectionPage>(
      find.byType(AdhkarSectionPage),
    );
    expect(page.section.name, 'adhkar');
    expect(find.byType(ToolsPage, skipOffstage: false), findsOneWidget);
  });
}
