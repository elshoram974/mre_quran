import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/playlist_memory_provider.dart';
import 'package:mre_quran/features/recitation/application/last_played_provider.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/duration_table.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';
import 'package:mre_quran/features/recitation/presentation/listen_page.dart';
import 'package:mre_quran/features/recitation/presentation/playlist_detail_page.dart';
import 'package:mre_quran/features/recitation/presentation/playlists_page.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import 'memory_playlist_memory_repository.dart';
import 'fake_ayah_audio_store.dart';
import 'fake_quran_metadata_source.dart';
import 'fake_recitation_engine.dart';
import 'memory_last_played_repository.dart';
import 'memory_playlists_repository.dart';
import 'memory_recitation_prefs_repository.dart';
import 'memory_settings_repository.dart';
import 'fake_istiadha_store.dart';

/// What [pumpPlaylistsApp] built.
class PlaylistsHarness {
  PlaylistsHarness(this.container, this.engine, this.repo, this.router);

  final ProviderContainer container;
  final FakeRecitationEngine engine;
  final MemoryPlaylistsRepository repo;
  final GoRouter router;

  RecitationController get controller =>
      container.read(recitationControllerProvider.notifier);
  RecitationState get state => container.read(recitationControllerProvider);
}

/// A playlist for tests: [spans] are `(from, to)` pairs.
Playlist testPlaylist(
  String id,
  String name,
  List<(AyahRef, AyahRef)> spans, {
  DateTime? at,
}) => Playlist(
  id: id,
  name: name,
  entries: [
    for (var i = 0; i < spans.length; i++)
      PlaylistEntry(id: '$id-e$i', from: spans[i].$1, to: spans[i].$2),
  ],
  updatedAt: at ?? DateTime(2026, 1, 1),
);

/// Pumps the Listen tab with the playlist routes, every outside thing faked.
Future<PlaylistsHarness> pumpPlaylistsApp(
  WidgetTester tester, {
  String location = '/',
  List<Playlist> playlists = const <Playlist>[],
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  // Tall enough for the Listen tab down to the playlists.
  Size size = const Size(390, 1100),
  double textScale = 1,
  MushafEdition edition = MushafEditions.hafs,
  ClipMap? clipMap,
  Widget? home,
  List<Override> overrides = const [],
  MemoryPlaylistsRepository? repository,
  FakeAyahAudioStore? store,
  DurationTable? Function(Reciter reciter)? durations,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final engine = FakeRecitationEngine();
  final repo = repository ?? MemoryPlaylistsRepository(playlists);
  final container = ProviderContainer(
    overrides: [
      recitationEngineProvider.overrideWithValue(engine),
      istiadhaStoreProvider.overrideWithValue(FakeIstiadhaStore()),
      // The bar's lengths are what the fake player says, unless given.
      durationTableProvider.overrideWith(
        (ref, reciter) => durations?.call(reciter),
      ),
      ayahAudioStoreProvider.overrideWithValue(store ?? FakeAyahAudioStore()),
      recitationHandlerProvider.overrideWith(
        (ref) async => RecitationHandler(),
      ),
      recitationLabelsProvider.overrideWith(
        (ref) => RecitationLabels(
          languageCode: locale.languageCode,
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
        MemoryLastPlayedRepository(null),
      ),
      recitationPlaylistsRepositoryProvider.overrideWithValue(repo),
      settingsRepositoryProvider.overrideWithValue(
        MemorySettingsRepository()
          ..settings = AppSettings(localeCode: locale.languageCode),
      ),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      printedEditionProvider.overrideWithValue(edition),
      clipMapProvider.overrideWith((ref) => clipMap ?? ClipMap.identity),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => home ?? const Scaffold(body: ListenPage()),
      ),
      GoRoute(
        path: AppRoute.listen.path,
        builder: (context, state) => home ?? const Scaffold(body: ListenPage()),
      ),
      GoRoute(
        path: AppRoute.listenPlaylists.path,
        builder: (context, state) => const PlaylistsPage(),
      ),
      GoRoute(
        path: AppRoute.reader.path,
        builder: (context, state) => const Scaffold(body: SizedBox()),
      ),
      GoRoute(
        path: AppRoute.listenPlaylist.path,
        builder: (context, state) =>
            PlaylistDetailPage(playlistId: state.pathParameters['id']!),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        theme: theme ?? AppTheme.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await settlePlaylists(tester);
  return PlaylistsHarness(container, engine, repo, router);
}

/// Lets loading providers, sheets and short animations finish.
Future<void> settlePlaylists(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}
