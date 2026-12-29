import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/quran_app.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/hints/hints.dart';
import 'package:mre_quran/core/maps/map_services.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/widgets/app_snack_bar.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/application/favorites_provider.dart';
import 'package:mre_quran/features/adhkar/application/reminders_provider.dart';
import 'package:mre_quran/features/bookmarks/application/bookmarks_provider.dart';
import 'package:mre_quran/features/home_widgets/application/home_widgets_providers.dart';
import 'package:mre_quran/features/mosques/application/mosque_providers.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer_guide/application/prayer_guide_providers.dart';
import 'package:mre_quran/features/recitation/application/playlist_memory_provider.dart';
import 'package:mre_quran/features/recitation/application/downloads_providers.dart';
import 'package:mre_quran/features/recitation/domain/audio_download.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/recitation/application/last_played_provider.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:mre_quran/features/recitation/presentation/mini_player.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/startup/application/startup_providers.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../helpers/memory_playlist_memory_repository.dart';
import '../helpers/adhan_fixtures.dart';
import '../helpers/adhkar_fixtures.dart';
import '../helpers/fake_audio_downloader.dart';
import '../helpers/fake_ayah_audio_store.dart';
import '../helpers/fake_home_widgets.dart';
import '../helpers/fake_maps.dart';
import '../helpers/fake_prayer_guide_source.dart';
import '../helpers/fake_quran_metadata_source.dart';
import '../helpers/fake_quran_text_source.dart';
import '../helpers/fake_recitation_engine.dart';
import '../helpers/memory_bookmarks_repository.dart';
import '../helpers/memory_last_played_repository.dart';
import '../helpers/memory_last_tab_repository.dart';
import '../helpers/memory_playlists_repository.dart';
import '../helpers/memory_reading_position_repository.dart';
import '../helpers/memory_recitation_prefs_repository.dart';
import '../helpers/memory_settings_repository.dart';
import '../helpers/mosque_fixtures.dart';
import '../helpers/no_hints_repository.dart';
import '../helpers/prayer_alarm_fixtures.dart';
import '../helpers/fake_istiadha_store.dart';

// Every page that carries the mini player: its last content must scroll fully
// above the player, and a snack bar must show above it too.

/// The pages without the player: the Mushaf has its own, and car mode, the
/// sleep screen, the adhan and the ayah video, which plays a voice of its own,
/// are full screens with their own controls.
const Set<AppRoute> _without = {
  AppRoute.reader,
  AppRoute.listenSleep,
  AppRoute.listenCar,
  AppRoute.adhan,
  AppRoute.ayahVideo,
  AppRoute.ayahVideoWatch,
};

String _path(AppRoute route) => switch (route) {
  AppRoute.listenPlaylist => AppRoute.playlistPath('p1'),
  AppRoute.adhkarSession => AppRoute.adhkarSessionPath(
    fixtureCatalog().collections.first.id,
  ),
  AppRoute.adhkarGroup => AppRoute.adhkarGroupPath(
    fixtureCatalogWithPrayer().groups.first.id,
  ),
  AppRoute.prayerGuideTopic => AppRoute.prayerGuideTopicPath('wudu'),
  AppRoute.reminderEdit => AppRoute.reminderEditPath(null),
  AppRoute.prayerAlarmEdit => AppRoute.prayerAlarmEditPath(null),
  _ => route.path,
};

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Rect _rect(Element element) {
  final box = element.renderObject! as RenderBox;
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
}

/// The vertical scroll views of the page on top. Not only those that can be
/// touched: the middle of a short one can lie under the player, and a page
/// still loading is inert, yet both must end above it.
List<ScrollableState> _scrollables(WidgetTester tester) => [
  for (final element in find.byType(Scrollable).evaluate())
    if ((element as StatefulElement).state case final ScrollableState state
        when axisDirectionToAxis(state.axisDirection) == Axis.vertical &&
            (ModalRoute.of(element)?.isCurrent ?? true) &&
            element.findAncestorWidgetOfExactType<MiniPlayer>() == null &&
            element.findAncestorWidgetOfExactType<EditableText>() == null)
      state,
];

Future<void> _scrollToEnd(WidgetTester tester) async {
  // Lazy lists learn their extent as they go.
  for (var i = 0; i < 6; i++) {
    for (final state in _scrollables(tester)) {
      if (state.position.hasContentDimensions) {
        state.position.jumpTo(state.position.maxScrollExtent);
      }
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
  await _settle(tester);
}

Future<void> _run(
  WidgetTester tester, {
  required Size size,
  String locale = 'ar',
  double textScale = 1,
  // Without a place the prayer pages ask for one; with it they are full.
  bool placed = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  // A phone with a home indicator.
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 34);
  tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 34);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  GoogleMapsFlutterPlatform.instance = FakeMaps();
  PackageInfo.setMockInitialValues(
    appName: 'Mushafi',
    packageName: 'net.mrecode.mre_quran',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );
  final settings = MemorySettingsRepository();
  settings.settings = settings.settings.copyWith(localeCode: locale);
  final container = ProviderContainer(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(settings),
      hintsRepositoryProvider.overrideWithValue(NoHintsRepository()),
      lastTabRepositoryProvider.overrideWithValue(MemoryLastTabRepository()),
      initialLocationProvider.overrideWithValue(AppRoute.tools.path),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      readingPositionRepositoryProvider.overrideWithValue(
        MemoryReadingPositionRepository(),
      ),
      quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
      bookmarksRepositoryProvider.overrideWithValue(
        MemoryBookmarksRepository(),
      ),
      adhkarSourceProvider.overrideWithValue(
        FakeAdhkarSource(fixtureCatalogWithPrayer()),
      ),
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
      prayerRepositoryProvider.overrideWithValue(
        MemoryPrayerRepository()
          ..place = placed ? PrayerPlace(30.04, 31.24) : null,
      ),
      locationSourceProvider.overrideWithValue(FakeLocationSource()),
      reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
      adhanPlatformProvider.overrideWithValue(FakeAdhanPlatform()),
      prayerGuideSourceProvider.overrideWithValue(FakePrayerGuideSource(null)),
      mosqueSourceProvider.overrideWithValue(
        FakeMosqueSource()
          ..byRadius = {
            3000: [
              for (var i = 0; i < 12; i++)
                mosqueAt('node/$i', 30.042 + i / 1000, 31.24, name: 'M$i'),
            ],
          },
      ),
      googleMapsAvailableProvider.overrideWith((ref) => true),
      homeWidgetsPlatformProvider.overrideWithValue(
        FakeHomeWidgets(pinnable: true),
      ),
      istiadhaStoreProvider.overrideWithValue(FakeIstiadhaStore()),
      recitationEngineProvider.overrideWithValue(FakeRecitationEngine()),
      ayahAudioStoreProvider.overrideWithValue(FakeAyahAudioStore()),
      downloadsRepositoryProvider.overrideWithValue(
        MemoryDownloadsRepository([
          for (var i = 100; i < 112; i++)
            DownloadEntry(
              id: 'd$i',
              reciterId: 'alafasy',
              from: AyahRef(i, 1),
              to: AyahRef(i, 3),
              createdAt: DateTime(2026),
              paused: true,
            ),
        ]),
      ),
      audioDownloaderProvider.overrideWithValue(FakeAudioDownloader()),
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
      playlistMemoryRepositoryProvider.overrideWithValue(
        MemoryPlaylistMemoryRepository(),
      ),
      lastPlayedRepositoryProvider.overrideWithValue(
        MemoryLastPlayedRepository(),
      ),
      recitationPlaylistsRepositoryProvider.overrideWithValue(
        MemoryPlaylistsRepository([
          Playlist(id: 'p1', name: 'P', updatedAt: DateTime(2026)),
        ]),
      ),
      printedEditionProvider.overrideWithValue(MushafEditions.hafs),
      clipMapProvider.overrideWith((ref) => ClipMap.identity),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const QuranApp()),
  );
  await _settle(tester);
  unawaited(
    container
        .read(recitationControllerProvider.notifier)
        .playFromAyah(const AyahRef(1, 1)),
  );
  await _settle(tester);

  final wrong = <String>[];
  final router = container.read(routerProvider);
  for (final route in AppRoute.values) {
    if (_without.contains(route)) continue;
    void fail(String why) => wrong.add('${route.name}: $why');
    void drain() {
      for (var e = tester.takeException(); e != null;) {
        fail('$e'.split('\n').first);
        e = tester.takeException();
      }
    }

    router.go(_path(route));
    await _settle(tester);
    await _scrollToEnd(tester);
    drain();

    final players = find.byType(MiniPlayer).hitTestable();
    if (players.evaluate().isEmpty) {
      fail('no player');
      continue;
    }
    final player = _rect(players.evaluate().single);
    final top = player.top;
    // Whether [rect] shares a column of the screen with the player: the
    // rail stands beside it, not under it.
    bool beside(Rect rect) =>
        rect.right <= player.left || rect.left >= player.right;

    // The page runs on under the player, so its words are looked for whether
    // or not they can be touched: at the end of the scroll none may be left
    // beneath it.
    for (final element in find.byType(RichText).evaluate()) {
      if (element.findAncestorWidgetOfExactType<MiniPlayer>() != null ||
          element.findAncestorWidgetOfExactType<SnackBar>() != null ||
          !(ModalRoute.of(element)?.isCurrent ?? true)) {
        continue;
      }
      final rect = _rect(element);
      final scroll = Scrollable.maybeOf(element, axis: Axis.vertical);
      var bottom = rect.bottom;
      if (scroll != null) {
        final view = _rect(scroll.context as Element);
        // Scrolled out of its view, so not drawn at all.
        if (rect.top >= view.bottom || rect.bottom <= view.top) continue;
        bottom = bottom.clamp(0.0, view.bottom);
      }
      // The shell's floating bar lies under the player, not over the page.
      if (!beside(rect) && bottom > top + 0.5 && rect.top < player.bottom) {
        fail('words reach $bottom, the player is at $top');
        break;
      }
    }

    // A snack bar, as a page or a sheet says one.
    final context = router.routerDelegate.navigatorKey.currentContext!;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(AppSnackBar('snack'));
    await _settle(tester);
    final bars = find.text('snack').hitTestable();
    if (bars.evaluate().isEmpty) {
      fail('no snack bar');
    } else {
      final said = find
          .ancestor(of: find.text('snack'), matching: find.byType(Material))
          .evaluate()
          .map(_rect)
          .first;
      if (said.bottom > top + 0.5) {
        fail('the snack bar ends at ${said.bottom}, the player is at $top');
      }
    }
    messenger.removeCurrentSnackBar();
    await _settle(tester);
    drain();
  }
  expect(wrong, isEmpty, reason: wrong.join('\n'));
  // Lets the app's own timers end with it.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(minutes: 1));
}

void main() {
  for (final (name, size, locale, scale) in [
    ('compact, Arabic', const Size(390, 844), 'ar', 1.0),
    ('compact, English', const Size(390, 844), 'en', 1.0),
    ('compact, large text', const Size(390, 844), 'ar', 2.0),
    ('compact, English, large text', const Size(360, 740), 'en', 2.0),
    ('landscape', const Size(844, 390), 'ar', 1.0),
    ('landscape, English, large text', const Size(844, 390), 'en', 2.0),
    ('medium', const Size(700, 1000), 'ar', 1.0),
    ('expanded', const Size(1280, 800), 'en', 1.0),
  ]) {
    for (final placed in [false, true]) {
      testWidgets(
        'every page clears the player: $name${placed ? ', with a place' : ''}',
        (tester) => _run(
          tester,
          size: size,
          locale: locale,
          textScale: scale,
          placed: placed,
        ),
      );
    }
  }

  testWidgets(
    'every page clears the player: iOS glass',
    (tester) => _run(tester, size: const Size(390, 844), placed: true),
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
