import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/recitation/application/playlist_memory_provider.dart';
import 'package:mre_quran/features/recitation/application/last_played_provider.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_storage_providers.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';
import 'package:mre_quran/features/recitation/presentation/listen_page.dart';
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

/// What [pumpListenPage] built, for a test to drive and inspect.
class ListenPageHarness {
  ListenPageHarness(
    this.container,
    this.engine,
    this.store,
    this.last,
    this.playlists,
  );

  final ProviderContainer container;
  final FakeRecitationEngine engine;
  final FakeAyahAudioStore store;
  final MemoryLastPlayedRepository last;
  final MemoryPlaylistsRepository playlists;

  RecitationController get controller =>
      container.read(recitationControllerProvider.notifier);
  RecitationState get state => container.read(recitationControllerProvider);
}

/// Pumps the [ListenPage] with every outside thing faked.
Future<ListenPageHarness> pumpListenPage(
  WidgetTester tester, {
  LastPlayed? lastPlayed,
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 844),
  double textScale = 1,
  FakeAyahAudioStore? store,
  MushafEdition edition = MushafEditions.hafs,
  ClipMap? clipMap,
  Widget? home,
  List<Playlist> playlists = const <Playlist>[],
  List<Override> overrides = const <Override>[],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final engine = FakeRecitationEngine();
  final audio = store ?? FakeAyahAudioStore();
  final last = MemoryLastPlayedRepository(lastPlayed);
  final lists = MemoryPlaylistsRepository(playlists);
  final container = ProviderContainer(
    overrides: [
      recitationEngineProvider.overrideWithValue(engine),
      istiadhaStoreProvider.overrideWithValue(FakeIstiadhaStore()),
      // The bar's lengths are what the fake player says.
      durationTableProvider.overrideWith((ref, _) => null),
      // In place: an isolate never finishes under a test's clock.
      heardRunnerProvider.overrideWithValue(<R>(work) async => await work()),
      ayahAudioStoreProvider.overrideWithValue(audio),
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
      lastPlayedRepositoryProvider.overrideWithValue(last),
      recitationPlaylistsRepositoryProvider.overrideWithValue(lists),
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
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home ?? const Scaffold(body: ListenPage()),
      ),
    ),
  );
  await settle(tester);
  return ListenPageHarness(container, engine, audio, last, lists);
}

/// Lets loading providers and short animations finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
