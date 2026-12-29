import 'dart:typed_data';

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/sharing/sharer.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/ayah_video/application/ayah_video_providers.dart';
import 'package:mre_quran/features/ayah_video/application/video_editor.dart';
import 'package:mre_quran/features/ayah_video/application/video_maker.dart';
import 'package:mre_quran/features/ayah_video/data/background_store.dart';
import 'package:mre_quran/features/ayah_video/data/made_videos_store.dart';
import 'package:mre_quran/features/ayah_video/data/preview_sound.dart';
import 'package:mre_quran/features/ayah_video/data/sound_files.dart';
import 'package:mre_quran/features/ayah_video/data/video_exporter.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/video_sound.dart';
import 'package:mre_quran/features/ayah_video/domain/video_timeline.dart';
import 'package:mre_quran/features/ayah_video/domain/word_times.dart';
import 'package:mre_quran/features/ayah_video/presentation/ayah_video_page.dart';
import 'package:mre_quran/features/ayah_video/presentation/video_viewer_page.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import 'fake_quran_metadata_source.dart';
import 'fake_quran_text_source.dart';
import 'fake_recitation_engine.dart';
import 'memory_recitation_prefs_repository.dart';
import 'memory_settings_repository.dart';

/// A phone's video code that writes a small file for a film.
class FakeVideoExporter implements VideoExporter {
  FakeVideoExporter({this.supported = true});

  /// Whether this phone can make videos.
  final bool supported;

  final List<VideoJob> jobs = [];
  final List<String> loops = [];

  /// Whether films open here, each with the number of its opening.
  bool textures = false;

  /// Holds the making until it is completed, when it is set.
  Completer<void>? hold;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<void> export(
    VideoJob job, {
    void Function(double progress)? onProgress,
  }) async {
    jobs.add(job);
    onProgress?.call(.64);
    await hold?.future;
    File(job.output).writeAsBytesSync(List.filled(4000, 1));
  }

  @override
  Future<void> cancel() async => hold?.completeError(
    const VideoExportException('stopped', cancelled: true),
  );

  @override
  Future<VideoLoop> openLoop(
    String path, {
    int startMs = 0,
    int endMs = 0,
    bool sound = false,
    bool loop = true,
    double speed = 1,
  }) async {
    loops.add(path);
    if (!textures) throw const VideoExportException('no textures in a test');
    return (texture: loops.length, width: 720.0, height: 1280.0, turns: 0);
  }

  @override
  Future<void> closeLoop([int? texture]) async {
    if (texture != null) closed.add(texture);
  }

  /// The textures a screen gave up.
  final List<int> closed = [];

  /// What the player answers when asked where it is.
  VideoState? state;

  /// Every play and pause, and every place moved to.
  final List<bool> plays = [];
  final List<int> seeks = [];

  /// What was saved to the phone, by name.
  final List<String> saved = [];

  /// Where a save goes.
  SavedPlace? place = SavedPlace.downloads;

  @override
  Future<VideoState?> videoState() async => state;

  @override
  Future<void> playVideo(bool playing) async => plays.add(playing);

  @override
  Future<void> seekVideo(int ms) async => seeks.add(ms);

  @override
  Future<SavedPlace?> saveToPhone(String path, String name) async {
    saved.add(name);
    return place;
  }

  @override
  Future<bool> hasSpeeds() async => true;

  @override
  Future<int?> filmLength(String path) async => 8000;

  @override
  Future<void> exportAudio(List<VoicePart> voices, String output) async =>
      heard.add((voices: voices, output: output));

  /// What was made into sound.
  final List<({List<VoicePart> voices, String output})> heard = [];

  @override
  Future<Uint8List?> filmFrame(String path, int ms, {int? side}) async =>
      frames?.call(path, ms);

  /// What a film looks like at a moment; nothing unless a test says.
  Uint8List? Function(String path, int ms)? frames;
}

/// A player that only remembers.
class FakePreviewSound implements PreviewSound {
  final StreamController<bool> _changes = StreamController.broadcast();
  List<VoicePart> parts = const [];
  List<NatureSound> nature = const [];

  @override
  bool playing = false;

  @override
  int positionMs = 0;

  @override
  Future<void> load(List<VoicePart> parts, {bool more = false}) async {
    this.parts = parts;
    this.more = more;
    loads++;
  }

  @override
  Future<void> extend(List<VoicePart> parts, {required bool more}) async {
    this.parts = parts;
    this.more = more;
  }

  /// Whether more is still to come, and how often it started again.
  bool more = false;
  int loads = 0;

  @override
  Future<void> under(List<NatureSound> sounds, {FilmSound? film}) async {
    nature = sounds;
    this.film = film;
  }

  /// The film's sound last asked for.
  FilmSound? film;

  @override
  void play() {
    // A player let go of does nothing.
    if (!disposed) _changes.add(playing = true);
  }

  @override
  Future<void> pause() async {
    if (!disposed) _changes.add(playing = false);
  }

  @override
  Future<void> seek(int ms) async => positionMs = ms;

  @override
  Stream<bool> get playingChanges => _changes.stream;

  @override
  Future<void> dispose() async => disposed = true;

  /// Whether it was let go of.
  bool disposed = false;
}

/// A share sheet that remembers the films it was given.
class FakeVideoSharer implements Sharer {
  final List<String> videos = [];
  final List<String> sounds = <String>[];

  @override
  Future<void> shareVideos(List<String> paths) async => videos.addAll(paths);

  @override
  Future<void> shareVideo(String path) async => videos.add(path);

  @override
  Future<void> shareAudio(String path) async => sounds.add(path);

  @override
  Future<void> shareText(String text) async {}

  @override
  Future<void> shareImages(List<SharedImage> images, {String? text}) async {}
}

/// The editor with everything outside it faked.
class AyahVideoHarness {
  AyahVideoHarness(this.tester, this.container, this.start);

  final WidgetTester tester;
  final ProviderContainer container;
  final VideoStart start;

  FakeVideoExporter get exporter =>
      container.read(videoExporterProvider) as FakeVideoExporter;
  FakeVideoSharer get sharer =>
      container.read(sharerProvider) as FakeVideoSharer;
  FakePreviewSound get sound =>
      container.read(previewSoundProvider) as FakePreviewSound;
  AyahVideoDesign get design =>
      container.read(videoEditorProvider(start)).requireValue;

  /// Lets the video be made, until [done] or five seconds.
  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 100 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await settle();
  }

  /// Goes to the tab of the ayahs; the screen opens on the backgrounds.
  Future<void> openAyahs() async {
    final tab = find.text('الآيات');
    await tester.ensureVisible(tab);
    await tester.tap(tab);
    await settle(6);
  }

  /// Lets files be read and pictures be drawn, then the screen settle.
  Future<void> settle([int turns = 12]) async {
    for (var i = 0; i < turns; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
  }
}

/// Pumps the editor on [range] in a folder of its own.
Future<AyahVideoHarness> pumpAyahVideo(
  WidgetTester tester, {
  AyahRange range = const AyahRange.single(AyahRef(27, 88)),
  Locale locale = const Locale('ar'),
  bool dark = false,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool online = true,
  bool supported = true,
  Widget? home,
  Directory? folder,
  List<Override> overrides = const [],
  Future<void> Function(int ayah)? arrives,
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.reset);
  final place = folder ?? Directory.systemTemp.createTempSync('ayah_video');
  if (folder == null) addTearDown(() => place.deleteSync(recursive: true));
  Future<Directory> where() async => place;
  final start = (
    editionId: MushafEditions.hafs.id,
    range: range,
    madeId: null,
    reciterId: null,
  );
  final container = ProviderContainer(
    overrides: [
      recitationEngineProvider.overrideWithValue(FakeRecitationEngine()),
      recitationPrefsRepositoryProvider.overrideWithValue(
        MemoryRecitationPrefsRepository(),
      ),
      settingsRepositoryProvider.overrideWithValue(
        MemorySettingsRepository()
          ..settings = AppSettings(localeCode: locale.languageCode),
      ),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
      videoExporterProvider.overrideWithValue(
        FakeVideoExporter(supported: supported),
      ),
      // Let go as the real one is, when nobody listens.
      previewSoundProvider.overrideWith((ref) {
        final sound = FakePreviewSound();
        ref.onDispose(sound.dispose);
        return sound;
      }),
      sharerProvider.overrideWithValue(FakeVideoSharer()),
      soundFilesProvider.overrideWithValue(SoundFiles(directory: where)),
      madeVideosStoreProvider.overrideWithValue(
        MadeVideosStore(directory: where),
      ),
      backgroundStoreProvider.overrideWithValue(
        BackgroundStore(
          directory: where,
          fetch: (_, _) async => throw const SocketException('offline'),
        ),
      ),
      videoWorkFolderProvider.overrideWithValue(where),
      recitedAyahProvider.overrideWith((ref, key) async {
        if (!online) throw const AyahAudioException(AyahAudioFailure.network);
        await arrives?.call(key.ayah.ayah);
        final words = await ref.watch(
          videoWordsProvider((editionId: key.editionId, ayah: key.ayah)).future,
        );
        final ms = words.length * 900;
        return (
          ref: key.ayah,
          words: words,
          parts: [(path: '${key.reciterId}.mp3', startMs: 0, endMs: ms)],
          times: WordTimes.estimated(words, to: ms),
        );
      }),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark : AppTheme.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => home ?? AyahVideoPage(start: start),
            ),
            GoRoute(
              path: AppRoute.ayahVideo.path,
              builder: (_, _) => AyahVideoPage(start: start),
            ),
            GoRoute(
              path: AppRoute.ayahVideoWatch.path,
              builder: (_, state) => VideoViewerPage(
                madeId: state.uri.queryParameters['made'],
                backgroundId: state.uri.queryParameters['background'],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  final harness = AyahVideoHarness(tester, container, start);
  await harness.settle();
  return harness;
}
