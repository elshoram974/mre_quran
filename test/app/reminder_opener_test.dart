import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mre_quran/app/reminder_opener.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/features/reminders/presentation/reminders_page.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// The Mushaf and the Tools tab, with its adhkar section under it.
GoRouter _toolsRouter() => GoRouter(
  initialLocation: AppRoute.reader.path,
  routes: [
    GoRoute(
      path: AppRoute.reader.path,
      builder: (_, _) => const Scaffold(body: Text('Reader')),
    ),
    GoRoute(
      path: AppRoute.tools.path,
      builder: (_, _) => const Scaffold(body: Text('Tools')),
      routes: [
        GoRoute(
          path: AppRoute.toolsAdhkar.segment,
          builder: (_, _) => const Scaffold(body: Text('Adhkar')),
        ),
      ],
    ),
  ],
);

void main() {
  test('the dismiss button of an upcoming alarm names the one ring', () async {
    final at = DateTime(2026, 10, 9, 4, 50);
    const key = 'alarm:a:2026-10-09:fajr:-30';
    final notice = ReminderPayload.upcomingAlarm(key, at);
    expect(ReminderPayload.skippedRing(notice), isNull);
    final action = ReminderPayload.skipAlarm(notice);
    expect(ReminderPayload.skippedRing(action), (key: key, at: at));
    expect(ReminderPayload.skippedRing('alarm-skip:x'), isNull);
  });

  testWidgets('that button dismisses the ring, then shows the alarms', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold()),
        GoRoute(
          path: AppRoute.prayerAlarms.path,
          builder: (_, _) => const Scaffold(body: Text('Alarms')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    final dismissed = <String>[];
    unawaited(
      openReminder(
        router,
        ReminderPayload.skipAlarm(
          ReminderPayload.upcomingAlarm('k', DateTime(2026, 10, 9)),
        ),
        skipAlarm: (key, at) async => dismissed.add(key),
      ),
    );
    await tester.pumpAndSettle();
    expect(dismissed, ['k']);
    expect(find.text('Alarms'), findsOneWidget);
  });

  testWidgets('the adhan\'s own notice opens the prayer times', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold()),
        GoRoute(
          path: AppRoute.prayerTimes.path,
          builder: (_, _) => const Scaffold(body: Text('Prayer times')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await openReminder(
      router,
      ReminderPayload.adhanNotice(DateTime(2026, 12, 21, 18, 5), fajr: false),
    );
    await tester.pumpAndSettle();
    expect(find.text('Prayer times'), findsOneWidget);
  });

  testWidgets('an empty dhikr-widget tap opens the adhkar over the Tools tab', (
    tester,
  ) async {
    final router = _toolsRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await openReminder(router, ReminderPayload.adhkarHome);
    await tester.pumpAndSettle();
    expect(find.text('Adhkar'), findsOneWidget);
    // Back leads to the tab.
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Tools'), findsOneWidget);
  });

  testWidgets('a sheet left open goes before what the tap opens; a foreign '
      'payload leaves it', (tester) async {
    final router = _toolsRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    final context = router.routerDelegate.navigatorKey.currentContext!;
    for (final name in ['First sheet', 'Second sheet']) {
      unawaited(
        showModalBottomSheet<void>(
          context: context,
          builder: (_) => Text(name),
        ),
      );
      await tester.pumpAndSettle();
    }
    expect(find.text('Second sheet'), findsOneWidget);

    await openReminder(router, 'not:ours');
    await tester.pumpAndSettle();
    expect(find.text('Second sheet'), findsOneWidget);

    await openReminder(router, ReminderPayload.adhkarHome);
    await tester.pumpAndSettle();
    expect(find.text('First sheet'), findsNothing);
    expect(find.text('Second sheet'), findsNothing);
    expect(find.text('Adhkar'), findsOneWidget);
  });

  testWidgets('a tap is done once its page is open, not when the page is '
      'closed, so the launch screen can wait for it', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold()),
        GoRoute(
          path: AppRoute.prayerAlarms.path,
          builder: (_, _) => const Scaffold(body: Text('Alarms')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    var done = false;
    unawaited(
      openReminder(
        router,
        ReminderPayload.prayerAlarms,
      ).whenComplete(() => done = true),
    );
    await tester.pumpAndSettle();
    expect(find.text('Alarms'), findsOneWidget);
    expect(done, isTrue);
  });

  testWidgets('a prayer-widget tap opens the Adhan settings', (tester) async {
    final router = GoRouter(
      initialLocation: AppRoute.reader.path,
      routes: [
        GoRoute(
          path: AppRoute.reader.path,
          builder: (_, _) => const Scaffold(body: Text('Reader')),
        ),
        GoRoute(
          path: AppRoute.adhan.path,
          builder: (_, _) => const Scaffold(body: Text('Adhan settings')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    unawaited(openReminder(router, ReminderPayload.adhanSettings));
    await tester.pumpAndSettle();

    expect(find.text('Adhan settings'), findsOneWidget);
  });

  group('a notification\'s settings button', () {
    GoRouter router() => GoRouter(
      initialLocation: AppRoute.reader.path,
      routes: [
        for (final (route, name) in [
          (AppRoute.reader, 'Reader'),
          (AppRoute.settings, 'Settings tab'),
          (AppRoute.prayerTimes, 'Prayer times'),
        ])
          GoRoute(
            path: route.path,
            builder: (_, _) => Scaffold(body: Text(name)),
          ),
        GoRoute(
          path: AppRoute.reminders.path,
          builder: (_, _) => const RemindersPage(),
        ),
      ],
    );

    testWidgets(
      'of a reminder opens the reminders page over the Settings tab',
      (tester) async {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final routes = router();
        addTearDown(routes.dispose);
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp.router(
              routerConfig: routes,
              locale: const Locale('ar'),
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        unawaited(openReminder(routes, ReminderPayload.remindersSettings));
        await tester.pumpAndSettle();
        // The Settings tab stays under the page.
        expect(find.text('Settings tab', skipOffstage: false), findsOneWidget);
        // The reminders page: its title, and the reminders made by the person.
        expect(find.text('التذكيرات'), findsOneWidget);
        expect(find.text('تذكيراتي'), findsOneWidget);
      },
    );

    testWidgets('of a prayer alert opens the prayer times', (tester) async {
      final routes = router();
      addTearDown(routes.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: routes));
      await openReminder(routes, ReminderPayload.prayerSettings);
      await tester.pumpAndSettle();
      expect(find.text('Prayer times'), findsOneWidget);
    });

    testWidgets('of an alarm\'s notice opens the alarms page', (tester) async {
      final routes = GoRouter(
        initialLocation: AppRoute.reader.path,
        routes: [
          GoRoute(
            path: AppRoute.reader.path,
            builder: (_, _) => const Scaffold(body: Text('Reader')),
          ),
          GoRoute(
            path: AppRoute.prayerAlarms.path,
            builder: (_, _) => const Scaffold(body: Text('Prayer alarms')),
          ),
        ],
      );
      addTearDown(routes.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: routes));
      unawaited(openReminder(routes, ReminderPayload.prayerAlarms));
      await tester.pumpAndSettle();
      expect(find.text('Prayer alarms'), findsOneWidget);
    });

    test('the reminder before each prayer, the iqama and sunrise have a '
        'sound of their own; no other channel does', () {
      final soon = ReminderChannel.values
          .where((channel) => channel.isPrayerSoon)
          .toList();
      // Fajr, Dhuhr, the Friday prayer, Asr, Maghrib and Isha.
      expect(soon, hasLength(6));
      expect(soon.map((channel) => channel.id).toSet(), hasLength(6));
      expect(soon.map((channel) => channel.sound).toSet(), hasLength(6));
      for (final channel in soon) {
        expect(channel.sound, startsWith('prayer_near_'));
        // A channel keeps the sound it was made with: the old id is not reused.
        expect(channel.id, isNot(ReminderChannel.legacyPrayerSoonId));
      }
      expect(ReminderChannel.iqama.sound, 'iqama_phrase');
      expect(ReminderChannel.sunrise.sound, 'sunrise_birds');
      // The channels made at default importance (no banner) are not reused:
      // a channel keeps its importance.
      final live = {for (final channel in ReminderChannel.values) channel.id};
      expect(live.intersection(ReminderChannel.legacyIds.toSet()), isEmpty);
      for (final channel in ReminderChannel.values) {
        if (!channel.isPrayerSoon &&
            channel != ReminderChannel.iqama &&
            channel != ReminderChannel.sunrise) {
          expect(channel.sound, isNull, reason: channel.name);
        }
      }
    });

    test('leads where each kind of notification is set', () {
      expect(ReminderChannel.prayer.settings, ReminderPayload.prayerSettings);
      expect(
        ReminderChannel.prayerSoonFajr.settings,
        ReminderPayload.prayerSettings,
      );
      expect(
        ReminderChannel.adhkar.settings,
        ReminderPayload.remindersSettings,
      );
      expect(
        ReminderChannel.fasting.settings,
        ReminderPayload.remindersSettings,
      );
      for (final channel in ReminderChannel.values) {
        expect(ReminderPayload.isSettings(channel.settings), isTrue);
      }
      expect(ReminderPayload.isSettings(ReminderPayload.prayerTimes), isFalse);
    });
  });
  group('a prayer hadith\'s notice', () {
    GoRouter hadithRouter() => GoRouter(
      initialLocation: AppRoute.reader.path,
      routes: [
        GoRoute(
          path: AppRoute.reader.path,
          builder: (_, _) => const Scaffold(body: Text('Reader')),
        ),
        GoRoute(
          path: AppRoute.prayerTimes.path,
          builder: (_, _) => const Scaffold(body: Text('Prayer times')),
        ),
        GoRoute(
          path: AppRoute.prayerHadith.path,
          builder: (_, state) =>
              Scaffold(body: Text('Hadith ${state.pathParameters['id']}')),
        ),
      ],
    );

    testWidgets('opens that hadith over the prayer times, and back goes to '
        'them', (tester) async {
      final router = hadithRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await openReminder(
        router,
        ReminderPayload.prayerHadith('wudu-sins-leave'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hadith wudu-sins-leave'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Prayer times'), findsOneWidget);
    });

    testWidgets('opens nothing when the feature is off', (tester) async {
      final router = hadithRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await openReminder(
        router,
        ReminderPayload.prayerHadith('wudu-sins-leave'),
        features: Features({
          for (final feature in AppFeature.values)
            if (feature != AppFeature.prayerHadith) feature,
        }),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reader'), findsOneWidget);
    });

    test('has its settings with the prayer times, where its switch is', () {
      expect(
        ReminderChannel.prayerHadith.settings,
        ReminderPayload.prayerSettings,
      );
      expect(ReminderChannel.prayerHadith.id, 'prayer_hadith_v1');
      expect(
        ReminderChannel.values.map((channel) => channel.id).toSet(),
        hasLength(ReminderChannel.values.length),
      );
    });
  });
}
