import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/layout/adaptive_layout.dart';
import 'package:mre_quran/core/network/network_status.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/playlist_memory_provider.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/application/last_played_provider.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/recitation_prefs.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_bar.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import 'memory_playlist_memory_repository.dart';
import 'fake_ayah_audio_store.dart';
import 'fake_quran_metadata_source.dart';
import 'fake_recitation_engine.dart';
import 'memory_last_played_repository.dart';
import 'memory_recitation_prefs_repository.dart';
import 'memory_settings_repository.dart';
import 'fake_istiadha_store.dart';

/// What [pumpRecitationBar] built, for a test to drive and inspect.
class RecitationBarHarness {
  RecitationBarHarness(this.container, this.engine, this.store, this.prefs);

  final ProviderContainer container;
  final FakeRecitationEngine engine;
  final FakeAyahAudioStore store;
  final MemoryRecitationPrefsRepository prefs;

  RecitationController get controller =>
      container.read(recitationControllerProvider.notifier);
  RecitationState get state => container.read(recitationControllerProvider);
}

/// Pumps a [RecitationBar] at the foot of a screen with every outside thing
/// faked: the engine, the saved files, the stored choices and the Mushaf
/// edition (the printed one, [edition]).
Future<RecitationBarHarness> pumpRecitationBar(
  WidgetTester tester, {
  AyahRef? selected = const AyahRef(2, 255),
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 844),
  double textScale = 1,
  MushafEdition edition = MushafEditions.hafs,
  bool dense = false,
  RecitationPrefs prefs = const RecitationPrefs(),
  Widget Function(BuildContext context)? body,
  List<Override> overrides = const <Override>[],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final engine = FakeRecitationEngine();
  final store = FakeAyahAudioStore();
  final memory = MemoryRecitationPrefsRepository(prefs);
  final container = ProviderContainer(
    overrides: [
      recitationEngineProvider.overrideWithValue(engine),
      istiadhaStoreProvider.overrideWithValue(FakeIstiadhaStore()),
      // The bar's lengths are what the fake player says.
      durationTableProvider.overrideWith((ref, _) => null),
      ayahAudioStoreProvider.overrideWithValue(store),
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
      recitationPrefsRepositoryProvider.overrideWithValue(memory),
      playlistMemoryRepositoryProvider.overrideWithValue(
        MemoryPlaylistMemoryRepository(),
      ),
      lastPlayedRepositoryProvider.overrideWithValue(
        MemoryLastPlayedRepository(),
      ),
      settingsRepositoryProvider.overrideWithValue(
        MemorySettingsRepository()
          ..settings = AppSettings(localeCode: locale.languageCode),
      ),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      printedEditionProvider.overrideWithValue(edition),
      clipMapProvider.overrideWith((ref) => ClipMap.identity),
      networkKindProvider.overrideWithValue(() async => NetworkKind.wifi),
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
        home: Scaffold(
          body: body != null
              ? Builder(builder: body)
              : Align(
                  alignment: AlignmentDirectional.bottomCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: ShellNavigation.bottomBarMaxWidth,
                    ),
                    child: RecitationBar(selected: selected, dense: dense),
                  ),
                ),
        ),
      ),
    ),
  );
  await tester.pump();
  return RecitationBarHarness(container, engine, store, memory);
}
