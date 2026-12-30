import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/widgets/app_art.dart';
import 'package:mre_quran/app/quran_app.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/app/shell/expanding_nav_bar.dart';
import 'package:mre_quran/app/shell/expanding_nav_rail.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/bookmarks/application/bookmarks_provider.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_page.dart';
import 'package:mre_quran/features/mushaf/presentation/reader_bar.dart';
import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/recitation/application/playlist_memory_provider.dart';
import 'package:mre_quran/features/recitation/application/last_played_provider.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';
import 'package:mre_quran/features/recitation/presentation/car_mode_page.dart';
import 'package:mre_quran/features/recitation/presentation/sleep_timer_sheet.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/presentation/full_player_sheet.dart';
import 'package:mre_quran/features/recitation/presentation/listen_page.dart';
import 'package:mre_quran/features/recitation/presentation/playlist_detail_page.dart';
import 'package:mre_quran/features/recitation/presentation/playlists_page.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_storage_page.dart';
import 'package:mre_quran/features/recitation/presentation/mini_player.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/startup/application/startup_providers.dart';

import '../helpers/memory_playlist_memory_repository.dart';
import '../helpers/adhan_fixtures.dart';
import '../helpers/adhkar_fixtures.dart';
import '../helpers/fake_ayah_audio_store.dart';
import '../helpers/fake_quran_metadata_source.dart';
import '../helpers/fake_quran_text_source.dart';
import '../helpers/fake_recitation_engine.dart';
import '../helpers/memory_bookmarks_repository.dart';
import '../helpers/memory_last_played_repository.dart';
import '../helpers/memory_last_tab_repository.dart';
import '../helpers/memory_playlists_repository.dart';
import '../helpers/playlists_app.dart' show testPlaylist;
import '../helpers/memory_reading_position_repository.dart';
import '../helpers/memory_recitation_prefs_repository.dart';
import '../helpers/memory_settings_repository.dart';
import '../helpers/prayer_alarm_fixtures.dart';
import '../helpers/fake_istiadha_store.dart';
import '../helpers/fake_heard_audio.dart';

class _App {
  _App(this.container, this.lastTab, this.engine, this.heard);
  final ProviderContainer container;
  final MemoryLastTabRepository lastTab;
  final FakeRecitationEngine engine;
  final FakeHeardAudio heard;

  RecitationController get controller =>
      container.read(recitationControllerProvider.notifier);
}

Future<_App> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  String locale = 'ar',
  String start = '/reader',
  double textScale = 1,
  bool dark = false,
  bool ios = false,
  LastPlayed? lastPlayed,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (textScale != 1) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  if (ios) {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
  }
  if (dark) {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }
  final settings = MemorySettingsRepository();
  settings.settings = settings.settings.copyWith(localeCode: locale);
  final lastTab = MemoryLastTabRepository();
  final engine = FakeRecitationEngine();
  final heard = FakeHeardAudio();
  final container = ProviderContainer(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(settings),
      lastTabRepositoryProvider.overrideWithValue(lastTab),
      initialLocationProvider.overrideWithValue(start),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      readingPositionRepositoryProvider.overrideWithValue(
        MemoryReadingPositionRepository(),
      ),
      quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
      bookmarksRepositoryProvider.overrideWithValue(
        MemoryBookmarksRepository(),
      ),
      prayerAlarmsRepositoryProvider.overrideWithValue(
        MemoryPrayerAlarmsRepository(),
      ),
      prayerAlarmPlatformProvider.overrideWithValue(FakePrayerAlarmPlatform()),
      prayerRepositoryProvider.overrideWithValue(MemoryPrayerRepository()),
      locationSourceProvider.overrideWithValue(FakeLocationSource()),
      reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
      adhanPlatformProvider.overrideWithValue(FakeAdhanPlatform()),
      playlistMemoryRepositoryProvider.overrideWithValue(
        MemoryPlaylistMemoryRepository(),
      ),
      recitationPlaylistsRepositoryProvider.overrideWithValue(
        MemoryPlaylistsRepository([
          testPlaylist('a', 'قائمة الليل', [
            (const AyahRef(2, 255), const AyahRef(2, 255)),
          ]),
        ]),
      ),
      istiadhaStoreProvider.overrideWithValue(FakeIstiadhaStore()),
      recitationEngineProvider.overrideWithValue(engine),
      heardAudioProvider.overrideWithValue(heard),
      ayahAudioStoreProvider.overrideWithValue(FakeAyahAudioStore()),
      recitationHandlerProvider.overrideWith(
        (ref) async => RecitationHandler(),
      ),
      recitationLabelsProvider.overrideWith(
        (ref) => RecitationLabels(
          languageCode: locale,
          surahName: (s) => 'S$s',
          formatNumber: (n) => '$n',
        ),
      ),
      recitationPrefsRepositoryProvider.overrideWithValue(
        MemoryRecitationPrefsRepository(),
      ),
      lastPlayedRepositoryProvider.overrideWithValue(
        MemoryLastPlayedRepository(lastPlayed),
      ),
      printedEditionProvider.overrideWithValue(MushafEditions.hafs),
      clipMapProvider.overrideWith((ref) => ClipMap.identity),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const QuranApp()),
  );
  await tester.pumpAndSettle();
  return _App(container, lastTab, engine, heard);
}

Future<void> _startPlaying(WidgetTester tester, _App app) async {
  await app.controller.playAyah(const AyahRef(1, 1));
  await tester.pumpAndSettle();
}

/// A tab of the bar or the rail, found by its outlined icon or its filled
/// one (the chosen tab's).
Finder _tab(IconData icon) {
  final bar = find.byType(ExpandingNavBar);
  final nav = bar.evaluate().isNotEmpty ? bar : find.byType(ExpandingNavRail);
  final filled = {
    Icons.headphones_outlined: Icons.headphones_rounded,
    Icons.grid_view_outlined: Icons.grid_view_rounded,
    Icons.mosque_outlined: Icons.mosque_rounded,
    Icons.settings_outlined: Icons.settings_rounded,
    Icons.auto_stories_outlined: Icons.auto_stories_rounded,
  }[icon];
  return find
      .descendant(
        of: nav,
        matching: find.byWidgetPredicate(
          (w) => w is Icon && (w.icon == icon || w.icon == filled),
        ),
      )
      .first;
}

void main() {
  testWidgets('the full player opens its playlist from the Mushaf, once, and '
      'Back returns to it', (tester) async {
    final app = await _pump(tester);
    await app.controller.playPlaylist('a');
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    final router = app.container.read(routerProvider);
    Future<void> open() async {
      showFullPlayer(tester.element(find.byType(Scaffold).last)).ignore();
      await settle();
      final card = find.byKey(const ValueKey('player-playlist'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await settle();
      expect(tester.takeException(), isNull);
      expect(find.byType(FullPlayerSheet), findsNothing);
      expect(find.byType(PlaylistDetailPage), findsOneWidget);
    }

    await open();
    // On that page already, it opens no second one.
    await open();
    router.pop();
    await settle();
    expect(find.byType(PlaylistDetailPage), findsNothing);
    expect(router.state.matchedLocation, AppRoute.reader.path);
    expect(find.byType(MushafPage), findsOneWidget);
  });

  group('saving what is heard (D-297)', () {
    final toggle = find.byKey(const ValueKey('keep-heard'));
    bool saved(_App app) =>
        app.container.read(recitationPrefsProvider).value!.keepHeard;
    Matcher switched(bool on) =>
        isSemantics(hasToggledState: true, isToggled: on);
    Future<void> press(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('the Listen bar turns it off only after asking, and on at '
        'once', (tester) async {
      final app = await _pump(tester, start: AppRoute.listen.path);
      expect(tester.getSemantics(toggle), switched(true));

      await press(tester, toggle);
      expect(find.text('إيقاف حفظ ما تستمع إليه؟'), findsOneWidget);
      await press(tester, find.text('إلغاء'));
      expect(saved(app), isTrue);
      expect(tester.getSemantics(toggle), switched(true));

      await press(tester, toggle);
      await press(tester, find.text('إيقاف الحفظ'));
      expect(saved(app), isFalse);
      expect(app.heard.keeps.last, isFalse, reason: 'the player is told');
      expect(tester.getSemantics(toggle), switched(false));

      await press(tester, toggle);
      expect(find.text('إيقاف حفظ ما تستمع إليه؟'), findsNothing);
      expect(saved(app), isTrue);
      expect(app.heard.keeps.last, isTrue);
    });

    testWidgets('the player turns it off with Listen never opened', (
      tester,
    ) async {
      final app = await _pump(tester);
      await app.controller.playAyah(const AyahRef(1, 1));
      Future<void> settle() async {
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await settle();
      showFullPlayer(tester.element(find.byType(Scaffold).last)).ignore();
      await settle();
      expect(tester.widget<FilterChip>(toggle).selected, isTrue);
      await tester.tap(toggle);
      await settle();
      await tester.tap(find.text('إيقاف الحفظ'));
      await settle();
      expect(tester.widget<FilterChip>(toggle).selected, isFalse);
      expect(saved(app), isFalse);
      expect(app.heard.keeps.last, isFalse);
    });

    for (final (locale, ios) in [
      ('ar', false),
      ('en', false),
      ('ar', true),
      ('en', true),
    ]) {
      testWidgets('fits a narrow bar with large text, $locale '
          '${ios ? 'on iOS' : ''}', (tester) async {
        await _pump(
          tester,
          size: const Size(320, 640),
          locale: locale,
          textScale: 2,
          ios: ios,
          start: AppRoute.listen.path,
        );
        expect(toggle, findsOneWidget);
        expect(tester.takeException(), isNull);
        final bar = tester.getRect(toggle);
        expect(bar.left, greaterThanOrEqualTo(0));
        expect(bar.right, lessThanOrEqualTo(320));
        debugDefaultTargetPlatformOverride = null;
      });
    }
  });

  group('quick modes', () {
    const saved = LastPlayed(
      reciterId: 'alafasy',
      kind: LastPlayedKind.surah,
      surah: 18,
      ayah: 5,
    );

    testWidgets('the car tile continues the last recitation and opens the '
        'car page; Back returns', (tester) async {
      final app = await _pump(
        tester,
        start: AppRoute.listen.path,
        lastPlayed: saved,
      );
      await tester.tap(find.byKey(const ValueKey('modeCar')));
      await tester.pumpAndSettle();
      expect(find.byType(CarModePage), findsOneWidget);
      expect(app.container.read(recitationControllerProvider).item!.surah, 18);
      expect(AppRoute.listenCar.path, '/listen/car');
      app.container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(find.byType(CarModePage), findsNothing);
      expect(find.byType(ListenPage), findsOneWidget);
    });

    testWidgets('the car tile with nothing played opens the car page '
        'without starting anything', (tester) async {
      final app = await _pump(tester, start: AppRoute.listen.path);
      await tester.tap(find.byKey(const ValueKey('modeCar')));
      await tester.pumpAndSettle();
      expect(find.byType(CarModePage), findsOneWidget);
      expect(
        app.container.read(recitationControllerProvider).isActive,
        isFalse,
      );
    });

    testWidgets('the sleep tile continues the last recitation and opens the '
        'timer', (tester) async {
      final app = await _pump(
        tester,
        start: AppRoute.listen.path,
        lastPlayed: saved,
      );
      await tester.tap(find.byKey(const ValueKey('modeSleep')));
      await tester.pumpAndSettle();
      expect(find.byType(SleepTimerSheet), findsOneWidget);
      expect(app.container.read(recitationControllerProvider).item!.surah, 18);
    });

    testWidgets('the tiles carry pictures and name themselves in English', (
      tester,
    ) async {
      await _pump(tester, start: AppRoute.listen.path, locale: 'en');
      for (final key in const ['modeCar', 'modeSleep']) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(AppArt),
          ),
          findsOneWidget,
        );
      }
      expect(find.text('Car'), findsOneWidget);
      expect(find.text('Sleep'), findsOneWidget);
    });
  });
  test('Listen is the second tab, after the Mushaf', () {
    expect(AppRoute.tabs, [
      AppRoute.reader,
      AppRoute.listen,
      AppRoute.tools,
      AppRoute.prayerTimes,
      AppRoute.settings,
    ]);
  });

  test('the playlist routes are paths over the Listen tab', () {
    expect(AppRoute.listenPlaylists.path, '/listen/playlists');
    expect(AppRoute.playlistPath('a'), '/listen/playlists/a');
  });

  testWidgets('a playlist opens from the Listen tab and back returns to it', (
    tester,
  ) async {
    await _pump(tester, start: AppRoute.listen.path);
    final tile = find.byKey(const ValueKey('playlist-tile-a'));
    // Below the fold, where the list has not built it yet.
    await tester.scrollUntilVisible(
      tile,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byType(PlaylistDetailPage), findsOneWidget);
    expect(find.text('البقرة ٢٥٥'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ListenPage).hitTestable(), findsOneWidget);
    expect(find.byType(PlaylistDetailPage), findsNothing);
  });

  testWidgets('the playlists page is its own route', (tester) async {
    await _pump(tester, start: '/listen/playlists');
    expect(find.byType(PlaylistsPage), findsOneWidget);
    expect(find.text('قائمة الليل'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (locale, label) in [('ar', 'استماع'), ('en', 'Listen')]) {
    testWidgets('the Listen tab opens the Listen page in $locale', (
      tester,
    ) async {
      final app = await _pump(tester, locale: locale);
      await tester.tap(_tab(Icons.headphones_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(ListenPage).hitTestable(), findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text(label)),
        findsOneWidget,
      );
      expect(app.lastTab.path, AppRoute.listen.path);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the app opens on the saved Listen tab', (tester) async {
    await _pump(tester, start: AppRoute.listen.path);
    expect(find.byType(ListenPage).hitTestable(), findsOneWidget);
  });

  for (final (name, ios, locale, label, scale) in [
    ('Material', false, 'ar', 'التخزين', 1.0),
    ('Material en large text', false, 'en', 'Storage', 2.0),
    ('glass', true, 'ar', 'التخزين', 1.0),
    ('glass large text', true, 'ar', 'التخزين', 2.0),
  ]) {
    testWidgets('storage is named in the Listen bar at any scroll: $name', (
      tester,
    ) async {
      await _pump(
        tester,
        start: AppRoute.listen.path,
        ios: ios,
        locale: locale,
        textScale: scale,
      );
      final storage = find.byKey(const ValueKey('listenStorageLink'));
      expect(storage.hitTestable(), findsOneWidget);
      expect(
        find.descendant(of: storage, matching: find.text(label)),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(label), findsOneWidget);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(storage.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(storage);
      await tester.pumpAndSettle();
      expect(find.byType(RecitationStoragePage), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('storage is only on the Listen bar', (tester) async {
    await _pump(tester, start: AppRoute.tools.path);
    expect(find.byKey(const ValueKey('listenStorageLink')), findsNothing);
  });

  testWidgets('back from Listen returns to the Mushaf', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _pump(tester, start: AppRoute.listen.path);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ListenPage).hitTestable(), findsNothing);
    expect(find.text('إغلاق التطبيق؟'), findsNothing);
  });

  for (final ios in [false, true]) {
    testWidgets(
      'five destinations fit a phone on its side, ${ios ? 'glass' : 'Material'}',
      (tester) async {
        final app = await _pump(
          tester,
          size: const Size(852, 393),
          start: AppRoute.tools.path,
          ios: ios,
          textScale: 2,
        );
        await _startPlaying(tester, app);
        expect(_miniPlayerBox(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  group('the mini player', () {
    testWidgets('shows on Tools, Adhan and Settings only while a recitation '
        'is active', (tester) async {
      final app = await _pump(tester, start: AppRoute.tools.path);
      expect(find.byType(MiniPlayer), findsNothing);
      expect(_miniPlayerBox(), findsNothing);
      for (final icon in [
        Icons.grid_view_outlined,
        Icons.mosque_outlined,
        Icons.settings_outlined,
      ]) {
        await tester.tap(_tab(icon));
        await tester.pumpAndSettle();
        expect(_miniPlayerBox(), findsNothing);
      }
      await _startPlaying(tester, app);
      for (final icon in [
        Icons.settings_outlined,
        Icons.mosque_outlined,
        Icons.grid_view_outlined,
      ]) {
        await tester.tap(_tab(icon));
        await tester.pumpAndSettle();
        expect(_miniPlayerBox(), findsOneWidget, reason: '$icon');
      }
      await app.controller.stop();
      await tester.pumpAndSettle();
      expect(_miniPlayerBox(), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('is hidden on the Mushaf and on Listen with its card in view', (
      tester,
    ) async {
      final app = await _pump(tester);
      await _startPlaying(tester, app);
      expect(_miniPlayerBox(), findsNothing);
      await tester.tap(_tab(Icons.headphones_outlined));
      await tester.pumpAndSettle();
      expect(_miniPlayerBox(), findsNothing);
      await tester.tap(_tab(Icons.grid_view_outlined));
      await tester.pumpAndSettle();
      expect(_miniPlayerBox(), findsOneWidget);
      await tester.tap(_tab(Icons.auto_stories_outlined));
      await tester.pumpAndSettle();
      expect(_miniPlayerBox(), findsNothing);
    });

    for (final (name, size) in [
      ('compact', const Size(390, 844)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1194, 834)),
    ]) {
      for (final (variant, ios, dark, locale, scale) in [
        ('Material ar', false, false, 'ar', 1.0),
        ('Material en dark 2.0x', false, true, 'en', 2.0),
        ('glass ar 2.0x', true, false, 'ar', 2.0),
        ('glass en dark', true, true, 'en', 1.0),
      ]) {
        testWidgets('shows on Listen once the card is scrolled away: $name, '
            '$variant', (tester) async {
          final app = await _pump(
            tester,
            size: size,
            start: AppRoute.listen.path,
            ios: ios,
            dark: dark,
            locale: locale,
            textScale: scale,
          );
          await _startPlaying(tester, app);
          expect(_miniPlayerBox(), findsNothing);
          final position = _listenScroll(tester);
          position.jumpTo(1400);
          await tester.pumpAndSettle();
          expect(_miniPlayerBox(), findsOneWidget);
          // The scroll is where it was left.
          expect(position.pixels, 1400);
          final player = tester.getRect(find.byType(MiniPlayer));
          final page = tester.getRect(find.byType(CustomScrollView));
          // The page runs on behind the player: no band is painted under it.
          expect(page.bottom, greaterThan(player.bottom));
          final bar = find.byType(ExpandingNavBar);
          if (bar.evaluate().isNotEmpty) {
            expect(
              player.bottom,
              lessThanOrEqualTo(tester.getRect(bar).top + 0.01),
            );
          }
          // Paused, it stays.
          await app.controller.pause();
          await tester.pumpAndSettle();
          expect(_miniPlayerBox(), findsOneWidget);
          position.jumpTo(0);
          await tester.pumpAndSettle();
          expect(_miniPlayerBox(), findsNothing);
          expect(position.pixels, 0);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('starting far down Listen keeps the content in place', (
      tester,
    ) async {
      final app = await _pump(tester, start: AppRoute.listen.path);
      final position = _listenScroll(tester);
      position.jumpTo(700);
      await tester.pumpAndSettle();
      final search = find.byIcon(Icons.record_voice_over_rounded);
      final anchor = find.byKey(const ValueKey('playlist-tile-a'));
      final target = anchor.evaluate().isNotEmpty ? anchor : search;
      final before = tester.getTopLeft(target).dy;
      await _startPlaying(tester, app);
      expect(tester.getTopLeft(target).dy, closeTo(before, 0.01));
      expect(_miniPlayerBox(), findsOneWidget);
    });

    testWidgets('its close button stops the recitation', (tester) async {
      final app = await _pump(tester, start: AppRoute.tools.path);
      await _startPlaying(tester, app);
      await tester.tap(
        find.descendant(
          of: find.byType(MiniPlayer),
          matching: find.byTooltip('إيقاف'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        app.container.read(recitationControllerProvider).isActive,
        isFalse,
      );
      expect(_miniPlayerBox(), findsNothing);
    });

    for (final path in [
      AppRoute.listenPlaylists.path,
      AppRoute.playlistPath('a'),
      AppRoute.recitationStorage.path,
      AppRoute.settingsView.path,
    ]) {
      for (final ios in [false, true]) {
        testWidgets('shows on the pushed page $path, '
            '${ios ? 'glass' : 'Material'}', (tester) async {
          final app = await _pump(
            tester,
            start: AppRoute.listen.path,
            ios: ios,
            textScale: 2,
          );
          await _startPlaying(tester, app);
          unawaited(app.container.read(routerProvider).push(path));
          await tester.pumpAndSettle();
          expect(_miniPlayerBox(), findsOneWidget);
          final player = tester.getRect(find.byType(MiniPlayer));
          expect(player.bottom, lessThanOrEqualTo(844));
          await app.controller.stop();
          await tester.pumpAndSettle();
          expect(_miniPlayerBox(), findsNothing);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('does not show over the car page', (tester) async {
      final app = await _pump(tester, start: AppRoute.listen.path);
      await _startPlaying(tester, app);
      unawaited(
        app.container.read(routerProvider).push(AppRoute.listenCar.path),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CarModePage), findsOneWidget);
      expect(_miniPlayerBox(), findsNothing);
    });

    for (final (name, size) in [
      ('compact', const Size(390, 844)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1194, 834)),
    ]) {
      for (final (variant, ios, dark, locale, scale) in [
        ('Material ar', false, false, 'ar', 1.0),
        ('Material en dark 2.0x', false, true, 'en', 2.0),
        ('glass ar', true, false, 'ar', 1.0),
        ('glass en dark 2.0x', true, true, 'en', 2.0),
      ]) {
        testWidgets('does not overlap the page or the navigation: $name, '
            '$variant', (tester) async {
          final app = await _pump(
            tester,
            size: size,
            start: AppRoute.settings.path,
            ios: ios,
            dark: dark,
            locale: locale,
            textScale: scale,
          );
          await _startPlaying(tester, app);
          final player = tester.getRect(find.byType(MiniPlayer));
          expect(player.left, greaterThanOrEqualTo(0));
          expect(player.top, greaterThanOrEqualTo(0));
          expect(player.right, lessThanOrEqualTo(size.width));
          expect(player.bottom, lessThanOrEqualTo(size.height));
          // The page's scroll view ends where the player begins.
          final page = tester.getRect(
            find.byType(Scrollable).hitTestable().first,
          );
          // The page runs on behind the player: no band is painted under it.
          expect(page.bottom, greaterThan(player.bottom));
          // The bar sits below it.
          final bar = find.byType(ExpandingNavBar);
          if (bar.evaluate().isNotEmpty) {
            expect(
              player.bottom,
              lessThanOrEqualTo(tester.getRect(bar).top + 0.01),
            );
          }
          final rail = find.byType(ExpandingNavRail);
          if (rail.evaluate().isNotEmpty) {
            // Beside the rail: aligned to the content, not under it.
            final railBox = tester.getRect(rail);
            expect(
              locale == 'ar'
                  ? player.right <= railBox.left + 0.01
                  : player.left >= railBox.right - 0.01,
              isTrue,
            );
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}

ScrollPosition _listenScroll(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

/// The player's body: nothing when it draws nothing.
Finder _miniPlayerBox() => find.descendant(
  of: find.byType(MiniPlayer),
  matching: find.byType(ReaderFloatingSurface),
);
