import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/playlist_memory_provider.dart';
import 'package:mre_quran/features/recitation/application/last_played_provider.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_engine.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/duration_table.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:mre_quran/features/recitation/domain/sleep_timer.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/domain/recitation_prefs.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';

import '../../../helpers/memory_playlist_memory_repository.dart';
import '../../../helpers/fake_ayah_audio_store.dart';
import '../../../helpers/fake_quran_metadata_source.dart';
import '../../../helpers/fake_recitation_engine.dart';
import '../../../helpers/memory_last_played_repository.dart';
import '../../../helpers/memory_playlists_repository.dart';
import '../../../helpers/memory_recitation_prefs_repository.dart';
import '../../../helpers/per_ayah_reciters.dart';
import '../../../helpers/fake_istiadha_store.dart';

Future<void> _pump() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  usePerAyahReciters();
  TestWidgetsFlutterBinding.ensureInitialized();

  final reciter = RecitersCatalogue.byId('alafasy')!;
  late FakeRecitationEngine engine;
  late FakeIstiadhaStore separators;
  late FakeAyahAudioStore store;
  late RecitationHandler handler;
  late MemoryRecitationPrefsRepository prefs;
  late MemoryLastPlayedRepository lastPlayedRepo;
  late DateTime now;
  final sleepTimers = <_FakeTimer>[];
  late ProviderContainer container;
  late RecitationLabels labels;
  int handlerBuilds = 0;
  int failHandlerBuilds = 0;

  RecitationController controller() =>
      container.read(recitationControllerProvider.notifier);
  RecitationState current() => container.read(recitationControllerProvider);

  void build({
    RecitationPrefs initial = const RecitationPrefs(),
    ClipMap? map,
    MushafEdition edition = MushafEditions.hafs,
    Future<int? Function(AyahRef)> Function()? letters,
    List<Playlist> playlists = const <Playlist>[],
    Random? random,
    LastPlayed? lastPlayed,
    DurationTable? table,
  }) {
    lastPlayedRepo = MemoryLastPlayedRepository(lastPlayed);
    now = DateTime(2026, 1, 1, 22);
    sleepTimers.clear();
    handlerBuilds = 0;
    labels = RecitationLabels(
      languageCode: 'ar',
      surahName: (s) => 'س$s',
      formatNumber: (n) => formatDigits(n, arabic: true),
    );
    engine = FakeRecitationEngine();
    separators = FakeIstiadhaStore();
    store = FakeAyahAudioStore();
    handler = RecitationHandler();
    prefs = MemoryRecitationPrefsRepository(initial);
    container = ProviderContainer(
      overrides: [
        recitationEngineProvider.overrideWithValue(engine),
        istiadhaStoreProvider.overrideWithValue(separators),
        // Lengths are what the engine reports, unless a test ships some.
        durationTableProvider.overrideWith((ref, _) => table),
        ayahAudioStoreProvider.overrideWithValue(store),
        recitationHandlerProvider.overrideWith((ref) async {
          handlerBuilds++;
          await Future<void>.delayed(Duration.zero);
          if (failHandlerBuilds > 0) {
            failHandlerBuilds--;
            throw StateError('service did not start');
          }
          return handler;
        }),
        recitationLabelsProvider.overrideWith((ref) => labels),
        recitationPrefsRepositoryProvider.overrideWithValue(prefs),
        playlistMemoryRepositoryProvider.overrideWithValue(
          MemoryPlaylistMemoryRepository(),
        ),
        lastPlayedRepositoryProvider.overrideWithValue(lastPlayedRepo),
        sleepClockProvider.overrideWithValue(() => now),
        sleepTickerProvider.overrideWithValue((period, onTick) {
          final timer = _FakeTimer(onTick);
          sleepTimers.add(timer);
          return timer;
        }),
        recitationPlaylistsRepositoryProvider.overrideWithValue(
          MemoryPlaylistsRepository(playlists),
        ),
        if (random != null)
          playlistShuffleRandomProvider.overrideWithValue(random),
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        printedEditionProvider.overrideWithValue(edition),
        clipMapProvider.overrideWith((ref) => map ?? ClipMap.identity),
        recitationLettersProvider.overrideWith(
          (ref) => letters != null
              ? letters()
              : Future<int? Function(AyahRef)>.value((AyahRef a) => 100),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(recitationControllerProvider, (_, _) {});
  }

  RecitationQueue ayahs(int count) => RecitationQueue(<RecitationItem>[
    for (var a = 1; a <= count; a++)
      RecitationItem(reciter: reciter, surah: 3, ayah: a),
  ]);

  test('nothing starts before the first play', () async {
    build();
    expect(current().status, RecitationStatus.idle);
    expect(engine.setCalls, isEmpty);
    expect(handler.commands, isNull);
  });

  test('playing loads the first clip and the next one gaplessly', () async {
    build();
    await controller().playQueue(ayahs(3));
    await _pump();
    expect(current().status, RecitationStatus.playing);
    expect(current().index, 0);
    expect(engine.setCalls, hasLength(1));
    expect(engine.playlist, hasLength(3));
    expect(handler.commands, controller());

    engine.stepTo(1);
    await _pump();
    expect(current().index, 1);
    expect(engine.playlist, hasLength(3));
    expect(current().position, Duration.zero);
  });

  test('pause, resume, seek, speed and stop', () async {
    build();
    await controller().playQueue(ayahs(2));
    await _pump();

    await controller().pause();
    expect(current().status, RecitationStatus.paused);
    expect(handler.playbackState.value.playing, isFalse);

    await controller().resume();
    expect(current().status, RecitationStatus.playing);
    expect(handler.playbackState.value.playing, isTrue);

    await controller().seekInQueue(const Duration(seconds: 2));
    expect(engine.lastSeek, const Duration(seconds: 2));
    expect(current().position, const Duration(seconds: 2));

    await controller().setSpeed(5);
    expect(engine.speed, RecitationPrefs.maxSpeed);
    expect(prefs.prefs.speed, RecitationPrefs.maxSpeed);

    await controller().stop();
    expect(current().status, RecitationStatus.idle);
    expect(current().queue.isEmpty, isTrue);
    expect(engine.stopCalls, 1);
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.idle,
    );
  });

  test('a span can play each ayah its own number of times, without touching '
      'the saved choice', () async {
    build();
    await controller().playSpan(
      from: const AyahRef(3, 2),
      to: const AyahRef(3, 3),
      repeatEach: 3,
    );
    await _pump();
    expect(current().repeatEach, 3);
    for (var i = 1; i < 8; i++) {
      engine.stepTo(i);
      await _pump();
      if (engine.playlist.length == i + 1) break;
    }
    // Two ayahs, three times each, and nothing after them.
    expect(engine.playlist, hasLength(6));
    expect(prefs.prefs.repeat, RecitationPrefs.defaultRepeat);

    await controller().playQueue(ayahs(2));
    await _pump();
    expect(current().repeatEach, RecitationPrefs.defaultRepeat);
    expect(engine.playlist, hasLength(2));
  });

  group('notification buttons', () {
    RecitationQueue surah(int number, int count, {int from = 1}) =>
        RecitationQueue(<RecitationItem>[
          for (var a = from; a <= count; a++)
            RecitationItem(reciter: reciter, surah: number, ayah: a),
        ], continuesToNextSurah: true);

    test('next and previous move by surah in a surah queue', () async {
      build();
      await controller().playQueue(surah(3, 4));
      await _pump();

      await controller().nextSection();
      await _pump();
      expect(current().item!.surah, 4);
      expect(current().item!.ayah, 1);
      expect(current().status, RecitationStatus.playing);

      // At the surah's start, previous goes to the surah before.
      await controller().previousSection();
      await _pump();
      expect(current().item!.surah, 3);
      expect(current().item!.ayah, 1);
    });

    test('previous returns to the start of the surah first', () async {
      build();
      await controller().playQueue(surah(3, 4, from: 3));
      await _pump();

      await controller().previousSection();
      await _pump();
      expect(current().item!.surah, 3);
      expect(current().item!.ayah, 1);
    });

    test('a paused recitation stays paused on next', () async {
      build();
      await controller().playQueue(surah(3, 4));
      await _pump();
      await controller().pause();

      await controller().nextSection();
      await _pump();
      expect(current().item!.surah, 4);
      expect(current().status, RecitationStatus.paused);
    });

    test('in a passage across surahs they move between its surahs', () async {
      build();
      await controller().playQueue(
        RecitationQueue(<RecitationItem>[
          for (final (s, a) in <(int, int)>[(3, 1), (3, 2), (4, 1), (4, 2)])
            RecitationItem(reciter: reciter, surah: s, ayah: a),
        ]),
      );
      await _pump();

      await controller().nextSection();
      await _pump();
      expect(current().index, 2);
      await controller().nextSection();
      await _pump();
      expect(current().index, 2, reason: 'nothing after the last surah');
      await controller().previousSection();
      await _pump();
      expect(current().index, 0);
    });

    test('in a passage of one surah they move by ayah', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();

      await controller().nextSection();
      await _pump();
      expect(current().index, 1);
      await controller().previousSection();
      await _pump();
      expect(current().index, 0);
    });

    test('back and forward move through the queue, within its ends', () async {
      build();
      await controller().playQueue(ayahs(10));
      await _pump();
      final total = current().queueDuration!;
      expect(total, greaterThan(const Duration(seconds: 15)));

      await controller().skipBy(const Duration(seconds: 15));
      await _pump();
      final at = current().queuePosition;
      expect(at, const Duration(seconds: 15));

      await controller().skipBy(const Duration(seconds: -60));
      await _pump();
      expect(current().queuePosition, Duration.zero);
      expect(current().index, 0);
    });
  });

  test('jumpTo plays that recording now and ignores a bad index', () async {
    build();
    await controller().playQueue(ayahs(5));
    await _pump();
    await controller().jumpTo(3);
    await _pump();
    expect(current().index, 3);
    expect(current().item!.ayah, 4);
    expect(current().status, RecitationStatus.playing);
    expect(engine.setCalls, hasLength(2));

    await controller().jumpTo(3);
    await controller().jumpTo(-1);
    await controller().jumpTo(5);
    await _pump();
    expect(current().index, 3);
    expect(engine.setCalls, hasLength(2));
  });

  test('jumpTo does nothing when nothing is queued', () async {
    build();
    await controller().jumpTo(0);
    expect(current().status, RecitationStatus.idle);
    expect(engine.setCalls, isEmpty);
  });

  test('next and previous', () async {
    build();
    await controller().playQueue(ayahs(3));
    await _pump();

    await controller().next();
    await _pump();
    expect(current().index, 1);
    expect(engine.setCalls, hasLength(2));

    // Early in the clip, previous goes back one.
    await controller().previous();
    await _pump();
    expect(current().index, 0);

    // Late in the clip, it restarts the clip.
    engine.tick(const Duration(seconds: 5));
    await controller().previous();
    expect(engine.lastSeek, Duration.zero);
    expect(current().index, 0);
  });

  test('previous goes to the ayah before where listening began', () async {
    build();
    await controller().playFromAyah(const AyahRef(2, 3));
    await _pump();

    // Late in the ayah it restarts it, and pressed again there goes back.
    engine.tick(const Duration(seconds: 5));
    await controller().previous();
    expect(current().item!.ayah, 3);
    await controller().previous();
    await _pump();
    expect(current().item!.ayah, 2);
    expect(current().status, RecitationStatus.playing);

    // It goes on from there as before.
    await controller().next();
    await _pump();
    expect(current().item!.ayah, 3);
  });

  test('previous at a surah\'s first ayah goes to the one before', () async {
    build();
    await controller().playSurah(3);
    await _pump();

    await controller().previous();
    await _pump();
    expect((current().item!.surah, current().item!.ayah), (2, 286));
    await controller().next();
    await _pump();
    expect((current().item!.surah, current().item!.ayah), (3, 1));
  });

  test('repeat plays each ayah N times', () async {
    build(initial: const RecitationPrefs(repeat: 2));
    await controller().playQueue(ayahs(2));
    await _pump();
    expect(engine.playlist, hasLength(4));

    engine.stepTo(1);
    await _pump();
    expect(current().index, 0, reason: 'second time of the first ayah');
    engine.stepTo(2);
    await _pump();
    expect(current().index, 1);
    engine.stepTo(3);
    await _pump();
    expect(current().index, 1);
    engine.finish();
    await _pump();
    expect(current().status, RecitationStatus.idle);
  });

  test('setRepeat is clamped and saved', () async {
    build();
    await controller().setRepeat(500);
    expect(prefs.prefs.repeat, RecitationPrefs.maxRepeat);
    await controller().setRepeat(0);
    expect(prefs.prefs.repeat, RecitationPrefs.minRepeat);
  });

  test('a surah goes on with the next surah and its basmala', () async {
    build();
    await controller().playSurah(113);
    await _pump();
    expect(current().queue.length, 5, reason: 'the basmala is not an item');
    // Ayah 1 takes two places in the engine's playlist: basmala, ayah.
    for (var i = 1; i <= 5; i++) {
      engine.stepTo(i);
      await _pump();
    }
    expect(current().index, 4);
    expect(current().queue.length, greaterThan(5));
    final after = current().queue.items[5];
    expect((after.surah, after.ayah, after.hasBasmala), (114, 1, true));

    engine.stepTo(6);
    await _pump();
    expect(current().item!.surah, 114);
  });

  test('a surah stops at its end when auto-next is off', () async {
    build(initial: const RecitationPrefs(autoNextSurah: false));
    await controller().playSurah(113);
    await _pump();
    for (var i = 1; i <= 5; i++) {
      engine.stepTo(i);
      await _pump();
    }
    expect(current().queue.length, 5);
    engine.finish();
    await _pump();
    expect(current().status, RecitationStatus.idle);
  });

  test('a queue that does not continue stops at its end', () async {
    build();
    await controller().playQueue(ayahs(1));
    await _pump();
    engine.finish();
    await _pump();
    expect(current().status, RecitationStatus.idle);
  });

  test(
    'offline and not saved: error, then the next saved item plays',
    () async {
      build();
      store
        ..failure = AyahAudioFailure.network
        ..saved.add('alafasy/3/3');
      engine.failWhen = (source) => source is NetworkRecitationSource;
      await controller().playQueue(ayahs(3));
      await _pump();
      expect(current().index, 2);
      expect(current().status, RecitationStatus.playing);
      expect(current().error, isNull);
      expect(engine.playlist.single, isA<FileRecitationSource>());
    },
  );

  test('offline with nothing saved after it: offline error', () async {
    build();
    store.failure = AyahAudioFailure.network;
    engine.failWhen = (source) => source is NetworkRecitationSource;
    await controller().playQueue(ayahs(3));
    await _pump();
    expect(current().status, RecitationStatus.error);
    expect(current().error, RecitationErrorKind.offline);
    expect(handler.playbackState.value.playing, isFalse);
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.error,
    );

    store.failure = AyahAudioFailure.notFound;
    await controller().resume();
    await _pump();
    expect(current().error, RecitationErrorKind.notFound);

    store.failure = AyahAudioFailure.busy;
    await controller().resume();
    await _pump();
    expect(current().error, RecitationErrorKind.busy);

    store.failure = null;
    engine.failWhen = null;
    await controller().resume();
    await _pump();
    expect(current().status, RecitationStatus.playing);
    expect(current().error, isNull);
  });

  test('a stream that fails is saved and played from the phone', () async {
    build();
    await controller().playQueue(ayahs(2));
    await _pump();
    expect(engine.playlist.first, isA<NetworkRecitationSource>());
    engine.fail(StateError('stream broke'));
    await _pump();
    expect(engine.setCalls.last, isA<FileRecitationSource>());
    expect(current().status, RecitationStatus.playing);
  });

  test('the current ayah is the Mushaf edition ayah', () async {
    build(
      map: ClipMap({
        const AyahRef(3, 1): [const AyahRef(3, 1), const AyahRef(3, 2)],
      }),
    );
    expect(container.read(currentAyahProvider), isNull);
    await container.read(clipMapProvider.future);
    await controller().playQueue(
      RecitationQueue(<RecitationItem>[
        RecitationItem(reciter: reciter, surah: 3, ayah: 1, hasBasmala: true),
        for (var a = 2; a <= 3; a++)
          RecitationItem(reciter: reciter, surah: 3, ayah: a),
      ]),
    );
    await _pump();
    // While the basmala plays, ayah 1 is the one shown.
    expect(current().item!.hasBasmala, isTrue);
    expect(container.read(currentAyahProvider), const AyahRef(3, 1));

    engine.stepTo(1);
    await _pump();
    expect(container.read(currentAyahProvider), const AyahRef(3, 1));
    engine.stepTo(2);
    await _pump();
    expect(container.read(currentAyahProvider), const AyahRef(3, 1));
    engine.stepTo(3);
    await _pump();
    expect(container.read(currentAyahProvider), const AyahRef(3, 3));
  });

  test('a Warsh ayah of two Hafs ayahs plays both clips in order', () async {
    build(
      map: ClipMap({
        const AyahRef(2, 1): [const AyahRef(2, 1), const AyahRef(2, 2)],
      }),
    );
    await controller().playAyah(const AyahRef(2, 1));
    await _pump();
    expect(current().queue.items.map((i) => i.ayah), [1, 2]);
    expect(engine.playlist, hasLength(2));
  });

  test('playFromAyah runs to the end of the surah and continues', () async {
    build();
    await controller().playFromAyah(const AyahRef(113, 4));
    await _pump();
    expect(current().queue.items.map((i) => i.ayah), [4, 5]);
    expect(current().queue.continuesToNextSurah, isTrue);
  });

  test('the notification shows the item, reciter, album and juz', () async {
    build();
    await controller().playQueue(
      RecitationQueue(<RecitationItem>[
        RecitationItem(reciter: reciter, surah: 2, ayah: 255),
      ], title: 'قائمتي'),
    );
    await _pump();
    final media = handler.mediaItem.value!;
    expect(media.title, 'سورة س2');
    expect(media.artist, '${reciter.name('ar')} · الجزء ٣');
    expect(media.album, 'قائمتي');
    expect(media.extras, containsPair('surah', 2));
    expect(media.extras, containsPair('juz', 3));

    engine.length(const Duration(seconds: 9));
    await _pump();
    expect(handler.mediaItem.value!.duration, const Duration(seconds: 9));
  });

  test('buffering shows as loading, ready as playing', () async {
    build();
    await controller().playQueue(ayahs(1));
    await _pump();
    engine.buffering();
    expect(current().status, RecitationStatus.loading);
    // The button still says pause: the player wants to play.
    expect(handler.playbackState.value.playing, isTrue);
    expect(
      handler.playbackState.value.controls.map((c) => c.action),
      contains(MediaControl.pause.action),
    );
    engine.stepTo(0);
    engine.ready();
    expect(current().status, RecitationStatus.playing);
  });

  test('paused and error differ in the notification', () async {
    build();
    await controller().playQueue(ayahs(1));
    await _pump();
    await controller().pause();
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.ready,
    );
    expect(
      handler.playbackState.value.controls.map((c) => c.action),
      contains(MediaControl.play.action),
    );
  });

  test('a second next during a load wins and the first stays quiet', () async {
    build();
    await controller().playQueue(ayahs(4));
    await _pump();
    engine.loadGate = Completer<void>();
    final first = controller().next();
    final second = controller().next();
    await _pump();
    engine.loadGate!.complete();
    await Future.wait([first, second]);
    await _pump();
    expect(current().index, 2);
    expect(current().status, RecitationStatus.playing);
    expect(current().error, isNull);
  });

  test('a load replaced by stop is not an error', () async {
    build();
    await controller().playQueue(ayahs(2));
    await _pump();
    engine.loadGate = Completer<void>();
    final load = controller().next();
    await _pump();
    await controller().stop();
    engine.loadGate!.complete();
    await load;
    await _pump();
    expect(current().status, RecitationStatus.idle);
    expect(current().error, isNull);
  });

  test('a next clip is recorded before its append finishes', () async {
    build();
    engine.appendGate = Completer<void>();
    await controller().playQueue(ayahs(3));
    await _pump();
    engine.stepTo(1);
    expect(current().index, 1, reason: 'the player already moved on');
    engine.appendGate!.complete();
    await _pump();
  });

  test('a failed append is rolled back', () async {
    build();
    engine.appendError = StateError('no');
    await controller().playQueue(ayahs(3));
    await _pump();
    engine.stepTo(1);
    await _pump();
    expect(current().index, 0, reason: 'nothing was appended');
  });

  test('an append that finishes after a new load is dropped', () async {
    build();
    engine.appendGate = Completer<void>();
    await controller().playQueue(ayahs(4));
    await _pump();
    await controller().next();
    await _pump();
    engine.appendGate!.complete();
    await _pump();
    // The new playlist got its own next clip: step to it.
    engine.stepTo(1);
    await _pump();
    expect(current().index, 2);
  });

  test('a clip is recovered once, then deleted and the error shown', () async {
    build();
    engine.failWhen = (_) => true;
    await controller().playQueue(ayahs(2));
    await _pump();
    expect(current().status, RecitationStatus.error);
    expect(current().error, RecitationErrorKind.other);
    expect(store.deleted, ['alafasy/3/1']);
    expect(engine.setCalls, hasLength(2), reason: 'network, then the file');
  });

  test(
    'a player error recovers the clip that failed, not the current',
    () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      engine.stepTo(1);
      await _pump();
      expect(current().index, 1);

      // The clip loaded for later fails: the current one keeps playing.
      final loads = engine.setCalls.length;
      engine.fail(StateError('x'), index: 2);
      await _pump();
      expect(engine.setCalls, hasLength(loads));
      expect(current().index, 1);
      expect(current().status, RecitationStatus.playing);

      // The current one fails: that one is reloaded.
      engine.fail(StateError('x'), index: 1);
      await _pump();
      expect(engine.setCalls, hasLength(loads + 1));
      expect(current().index, 1);
      expect(engine.setCalls.last, isA<FileRecitationSource>());
    },
  );

  test('two first plays at once start the service once', () async {
    build();
    await Future.wait([
      controller().playQueue(ayahs(2)),
      controller().playQueue(ayahs(3)),
    ]);
    await _pump();
    expect(handlerBuilds, 1);
    expect(current().queue.length, 3);
    expect(current().status, RecitationStatus.playing);
  });

  test('a service that fails to start can be tried again', () async {
    build();
    failHandlerBuilds = 1;
    await controller().playQueue(ayahs(1));
    expect(current().status, RecitationStatus.error);
    expect(current().error, RecitationErrorKind.other);

    await controller().playQueue(ayahs(1));
    await _pump();
    expect(handlerBuilds, 2);
    expect(current().status, RecitationStatus.playing);
  });

  test('unclassified failures show as other', () async {
    build();
    store.failure = AyahAudioFailure.integrity;
    engine.failWhen = (source) => source is NetworkRecitationSource;
    await controller().playQueue(ayahs(1));
    await _pump();
    expect(current().error, RecitationErrorKind.other);
  });

  test('the notification follows the language at each new queue', () async {
    build();
    await controller().playQueue(ayahs(1));
    await _pump();
    expect(handler.mediaItem.value!.title, 'سورة س3');

    labels = RecitationLabels(
      languageCode: 'en',
      surahName: (s) => 'S$s',
      formatNumber: (n) => formatDigits(n, arabic: false),
    );
    container.invalidate(recitationLabelsProvider);
    await controller().playQueue(ayahs(1));
    await _pump();
    expect(handler.mediaItem.value!.title, 'Surah S3');
  });

  test('changeReciter puts the whole queue in the new voice, same place, and '
      'remembers it', () async {
    build();
    final other = RecitersCatalogue.of('hafs').last;
    await controller().playQueue(ayahs(3), startIndex: 1);
    await _pump();
    await controller().changeReciter(other);
    await _pump();
    expect(current().status, RecitationStatus.playing);
    expect(current().queue.length, 3);
    expect(current().index, 1);
    expect(current().item!.ayah, 2);
    expect(current().queue.items.every((i) => i.reciter == other), isTrue);
    expect(
      container.read(recitationPrefsProvider).value!.lastReciterByQiraa['hafs'],
      other.id,
    );
  });

  test('changeReciter while idle only remembers the reciter', () async {
    build();
    final other = RecitersCatalogue.of('hafs').last;
    await container.read(recitationPrefsProvider.future);
    await controller().changeReciter(other);
    await _pump();
    expect(current().status, RecitationStatus.idle);
    expect(engine.setCalls, isEmpty);
    expect(container.read(currentReciterProvider), other);
  });

  test('changeReciter keeps a paused recitation paused', () async {
    build();
    final other = RecitersCatalogue.of('hafs').last;
    await controller().playQueue(ayahs(3), startIndex: 1);
    await _pump();
    await controller().pause();
    await _pump();
    expect(current().status, RecitationStatus.paused);
    await controller().changeReciter(other);
    await _pump();
    expect(current().status, RecitationStatus.paused);
    expect(current().item!.reciter, other);
    expect(engine.isPlaying, isFalse);
  });

  test('changeReciter goes on from where it was after a few seconds, else '
      'starts again', () async {
    build();
    final other = RecitersCatalogue.byId('basfar')!;
    await controller().playQueue(ayahs(3));
    await _pump();
    engine.tick(const Duration(seconds: 8));
    await _pump();
    await controller().changeReciter(other);
    await _pump();
    expect(engine.lastSeek, const Duration(seconds: 8));

    final again = RecitersCatalogue.of('hafs').first;
    engine.lastSeek = null;
    engine.tick(const Duration(seconds: 1));
    await _pump();
    await controller().changeReciter(again);
    await _pump();
    expect(engine.lastSeek, isNull);
  });

  test('changeReciter to the reciter already playing does nothing', () async {
    build();
    await controller().playQueue(ayahs(2));
    await _pump();
    final calls = engine.setCalls.length;
    await controller().changeReciter(reciter);
    await _pump();
    expect(engine.setCalls.length, calls);
    expect(current().status, RecitationStatus.playing);
  });

  test(
    'changeReciter after an error changes the queue but does not retry',
    () async {
      build();
      final other = RecitersCatalogue.of('hafs').last;
      store.failure = AyahAudioFailure.network;
      engine.failWhen = (source) => source is NetworkRecitationSource;
      await controller().playQueue(ayahs(3));
      await _pump();
      expect(current().status, RecitationStatus.error);
      final calls = engine.setCalls.length;
      await controller().changeReciter(other);
      await _pump();
      expect(current().status, RecitationStatus.error);
      expect(engine.setCalls.length, calls);
      expect(current().queue.items.every((i) => i.reciter == other), isTrue);
      // Retry plays in the new voice.
      store.failure = null;
      engine.failWhen = null;
      await controller().resume();
      await _pump();
      expect(current().status, RecitationStatus.playing);
      expect(current().item!.reciter, other);
    },
  );

  group('changeReciter keeps the recitation it changes', () {
    final other = RecitersCatalogue.of('hafs').last;

    test('the playlist, its entries, the repeat and the sleep timer', () async {
      build(
        playlists: [
          Playlist(
            id: 'p1',
            name: 'ورد',
            updatedAt: DateTime(2026),
            entries: [
              PlaylistEntry(
                id: 'e1',
                from: const AyahRef(112, 1),
                to: const AyahRef(112, 2),
              ),
              PlaylistEntry(
                id: 'e2',
                from: const AyahRef(113, 2),
                to: const AyahRef(113, 3),
                reciterId: 'husary',
              ),
            ],
          ),
        ],
      );
      await controller().playPlaylist('p1', repeat: 3);
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.minutes(20));
      await controller().changeReciter(other);
      await _pump();
      expect(current().queue.playlistId, 'p1');
      expect(current().entryId, 'e1');
      expect(current().repeatQueue, 3);
      expect(current().sleep, isNotNull);
      expect(
        [for (final i in current().queue.items) i.reciterId],
        [other.id, other.id, 'husary', 'husary'],
        reason: 'an entry with its own reciter keeps it',
      );
      expect(lastPlayedRepo.value!.playlistId, 'p1');
      expect(lastPlayedRepo.value!.entryId, 'e1');

      // Heard in that entry's own voice, it is the one asked to change.
      await controller().jumpTo(2);
      await _pump();
      await controller().changeReciter(reciter);
      await _pump();
      expect(current().item!.reciter, reciter);
      expect(current().entryId, 'e2');
    });

    test('paused, without ever starting to play', () async {
      build();
      await controller().playQueue(ayahs(3), startIndex: 1);
      await _pump();
      await controller().pause();
      final played = <bool>[];
      final subscription = engine.playingStream.listen(played.add);
      addTearDown(subscription.cancel);
      await controller().changeReciter(other);
      await _pump();
      expect(played, isNot(contains(true)));
      expect(current().status, RecitationStatus.paused);
      expect(current().item!.reciter, other);
    });

    test('the basmala comes back after a reciter without one', () async {
      final without = RecitersCatalogue.all.firstWhere(
        (r) => !r.hasBasmalaRecording,
      );
      build();
      await controller().playSpan(
        from: const AyahRef(3, 1),
        to: const AyahRef(3, 2),
        reciterId: without.id,
      );
      await _pump();
      expect(current().item!.hasBasmala, isFalse);
      await controller().changeReciter(reciter);
      await _pump();
      expect(current().item!.hasBasmala, isTrue);
      expect(current().queue.items.last.hasBasmala, isFalse);
    });
  });

  test('a second play asked at once is ignored and the state is loading '
      'at once', () async {
    build();
    final first = controller().playAyah(const AyahRef(3, 2));
    expect(current().status, RecitationStatus.loading);
    final second = controller().playAyah(const AyahRef(3, 2));
    await Future.wait([first, second]);
    await _pump();
    expect(engine.setCalls, hasLength(1));
    expect(current().status, RecitationStatus.playing);
  });

  group('the basmala is part of ayah 1', () {
    // The first plays stream; once heard they are on the phone.
    String url(RecitationSource s) => switch (s) {
      NetworkRecitationSource(:final uri) => uri.path,
      FileRecitationSource(:final path) => path,
    };

    test(
      'a surah opens as one item whose audio is basmala then ayah',
      () async {
        build();
        await controller().playSurah(113);
        await _pump();
        expect(current().queue.length, 5);
        expect(current().index, 0);
        expect(url(engine.setCalls.first), endsWith('/bismillah.mp3'));
        expect(engine.playlist, hasLength(4));
        expect(url(engine.playlist[1]), endsWith('/113001.mp3'));
        expect(handler.mediaItem.value!.title, 'سورة س113');

        engine.stepTo(1);
        await _pump();
        expect(current().index, 0, reason: 'still the same item');
        expect(handler.mediaItem.value!.title, 'سورة س113');
        engine.stepTo(2);
        await _pump();
        expect(current().index, 1);
      },
    );

    test('position and length are those of both recordings', () async {
      build();
      await controller().playSurah(113);
      await _pump();
      engine.length(const Duration(seconds: 3));
      engine.tick(const Duration(seconds: 1));
      expect(current().position, const Duration(seconds: 1));
      expect(current().duration, isNull, reason: 'the ayah is not known yet');

      engine.stepTo(1);
      await _pump();
      expect(current().position, const Duration(seconds: 3));
      engine.length(const Duration(seconds: 5));
      engine.tick(const Duration(seconds: 2));
      expect(current().duration, const Duration(seconds: 8));
      expect(current().position, const Duration(seconds: 5));
    });

    test('the basmala is a step of its own for next and previous', () async {
      build();
      await controller().playSurah(113);
      await _pump();
      expect(current().basmalaPlaying, isTrue);
      await controller().next();
      await _pump();
      expect(current().index, 0);
      expect(current().basmalaPlaying, isFalse);
      expect(
        url(engine.setCalls.last),
        matches(RegExp(r'(113001|113/1)\.mp3$')),
      );

      await controller().next();
      await _pump();
      expect(current().index, 1);

      await controller().previous();
      await _pump();
      expect(current().index, 0);
      expect(current().basmalaPlaying, isFalse);

      await controller().previous();
      await _pump();
      expect(current().index, 0);
      expect(current().basmalaPlaying, isTrue);
    });

    test('a repeat plays the basmala by itself, then its ayah', () async {
      build(initial: const RecitationPrefs(repeat: 2));
      await controller().playSurah(113);
      await _pump();
      final seen = <bool>[current().basmalaPlaying];
      for (final slot in [1, 2, 3]) {
        engine.stepTo(slot);
        await _pump();
        expect(current().index, 0, reason: 'slot $slot');
        seen.add(current().basmalaPlaying);
      }
      expect(seen, [true, true, false, false]);
      engine.stepTo(4);
      await _pump();
      expect(current().index, 1);
    });

    test('a seek into the basmala from a repeated ayah loads it', () async {
      build(initial: const RecitationPrefs(repeat: 2));
      await controller().playSurah(113);
      await _pump();
      engine.length(const Duration(seconds: 3));
      for (final slot in [1, 2]) {
        engine.stepTo(slot);
        await _pump();
      }
      engine.length(const Duration(seconds: 5));
      engine.stepTo(3);
      await _pump();
      engine.length(const Duration(seconds: 5));

      await controller().seekInQueue(const Duration(seconds: 1));
      await _pump();
      expect(current().basmalaPlaying, isTrue);
      expect(current().index, 0);
      expect(
        url(engine.setCalls.last),
        matches(RegExp(r'(bismillah|0/0)\.mp3$')),
      );
    });

    test('seeking crosses from one recording to the other', () async {
      build();
      await controller().playSurah(113);
      await _pump();
      engine.length(const Duration(seconds: 3));
      engine.stepTo(1);
      await _pump();
      engine.length(const Duration(seconds: 5));

      await controller().seekInQueue(const Duration(seconds: 1));
      expect(
        (engine.lastSeek, engine.lastSeekIndex),
        (const Duration(seconds: 1), 0),
      );
      await _pump();
      await controller().seekInQueue(const Duration(seconds: 5));
      expect(
        (engine.lastSeek, engine.lastSeekIndex),
        (const Duration(seconds: 2), 1),
      );
    });

    test('surah 9 and a reciter with no basmala have no pair', () async {
      build();
      await controller().playSurah(9);
      await _pump();
      expect(
        engine.playlist,
        hasLength(4),
        reason: 'basmala-less ayah 1 and the three after it',
      );
      expect(url(engine.setCalls.first), endsWith('/009001.mp3'));
    });
  });

  test('stop removes the item and the notification state', () async {
    build();
    await controller().playQueue(ayahs(2));
    await _pump();
    expect(handler.mediaItem.value, isNotNull);
    await controller().stop();
    expect(handler.mediaItem.value, isNull);
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.idle,
    );
    expect(handler.playbackState.value.playing, isFalse);
  });

  test(
    'the controller needs no widget: a second container-less read works',
    () {
      build();
      expect(current().status, RecitationStatus.idle);
    },
  );

  group('the whole queue', () {
    test('is laid out from the first clips heard, then estimated', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(113, 1),
        to: const AyahRef(113, 5),
      );
      await _pump();
      expect(current().timeline.length, 5);
      expect(current().queueEstimated, isTrue);
      // 100 letters at the default rate for every ayah, and the basmala.
      expect(current().queueDuration, isNotNull);

      engine.length(const Duration(seconds: 3));
      engine.stepTo(1);
      await _pump();
      engine.length(const Duration(seconds: 5));
      // Item 0, at the queue's start, takes its length: basmala 3 s + ayah
      // 5 s. The other four keep the 28 s they were first laid out with.
      expect(current().timeline.lengthOf(0), const Duration(seconds: 8));
      expect(current().queueDuration, const Duration(seconds: 8 + 4 * 28));
      expect(current().queueEstimated, isTrue);

      // Hearing the others, shorter than thought, does not move the bar.
      for (var i = 1; i < 5; i++) {
        engine.stepTo(i + 1);
        await _pump();
        engine.length(const Duration(seconds: 6));
        expect(current().queueDuration, const Duration(seconds: 8 + 4 * 28));
      }
    });

    test('the bar stands still and never goes back while clips are heard '
        'shorter and longer than thought', () async {
      build();
      await controller().playQueue(ayahs(6));
      await _pump();
      late final Duration total;
      var last = Duration.zero;
      for (var i = 0; i < 6; i++) {
        if (i > 0) engine.stepTo(i);
        await _pump();
        // The next ayah starts just where the last one ended: no leap.
        expect(current().queuePosition, last);
        // 40 percent off the estimate, one way and the other.
        final length = Duration(seconds: i.isEven ? 17 : 39);
        engine.length(length);
        await _pump();
        // The first takes its length at once, with the thumb at the start.
        if (i == 0) total = current().queueDuration!;
        expect(current().queueDuration, total);
        for (var part = 0; part <= 4; part++) {
          engine.tick(length * (part / 4));
          final now = current().queuePosition;
          if (i > 0) expect(now, greaterThanOrEqualTo(last));
          expect(
            now,
            lessThanOrEqualTo(
              current().timeline.offsetOf(i) + current().timeline.lengthOf(i),
            ),
          );
          // A quarter of the ayah moves a quarter of its own part.
          expect(
            (now - last).inMilliseconds,
            lessThanOrEqualTo(
              current().timeline.lengthOf(i).inMilliseconds ~/ 4 + 1,
            ),
          );
          last = now;
        }
      }
    });

    test('shipped lengths are the layout, and it is no estimate', () async {
      // 5 s for every ayah, in the table's 20 ms units.
      final units = Uint16List(6236)..fillRange(0, 6236, 250);
      build(table: DurationTable(units.buffer.asUint8List(), surahs: false));
      await controller().playQueue(ayahs(3));
      await _pump();
      expect(current().queueDuration, const Duration(seconds: 15));
      expect(current().queueEstimated, isFalse);
      engine.length(const Duration(seconds: 5));
      engine.tick(const Duration(seconds: 2));
      expect(current().queuePosition, const Duration(seconds: 2));
    });

    test('a jump of 15 seconds inside the item is 15 seconds of it', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      engine.stepTo(1);
      await _pump();
      engine.length(const Duration(seconds: 100));
      engine.tick(const Duration(seconds: 20));
      await controller().skipBy(const Duration(seconds: 15));
      expect(engine.lastSeek, const Duration(seconds: 35));
    });

    test('is unknown only while nothing is known', () async {
      build(letters: () => Completer<int? Function(AyahRef)>().future);
      await controller().playQueue(ayahs(3));
      await _pump();
      expect(current().queueDuration, isNull);
      expect(current().queuePosition, Duration.zero);

      engine.length(const Duration(seconds: 4));
      await _pump();
      expect(current().queueDuration, const Duration(seconds: 12));
      expect(current().queueEstimated, isTrue);
    });

    test(
      'the position is the start of the item plus the place in it',
      () async {
        build();
        await controller().playQueue(ayahs(3));
        await _pump();
        engine.length(const Duration(seconds: 10));
        engine.stepTo(1);
        await _pump();
        engine.length(const Duration(seconds: 10));
        engine.tick(const Duration(seconds: 4));
        // Item 1 keeps the 28 s it was laid out with: 4 of its 10 s are 11.2
        // of them, after the 10 s of item 0.
        expect(current().queuePosition, const Duration(milliseconds: 21200));
      },
    );

    test('the position runs through the basmala into the ayah', () async {
      build();
      await controller().playSurah(113);
      await _pump();
      engine.length(const Duration(seconds: 3));
      engine.stepTo(1);
      await _pump();
      engine.length(const Duration(seconds: 5));
      engine.tick(const Duration(seconds: 2));
      expect(current().queuePosition, const Duration(seconds: 5));
    });

    test('a queue played again is laid out from what was heard', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      for (var i = 0; i < 3; i++) {
        if (i > 0) engine.stepTo(i);
        await _pump();
        engine.length(const Duration(seconds: 7));
      }
      await controller().stop();
      await controller().playQueue(ayahs(3));
      await _pump();
      expect(current().queueDuration, const Duration(seconds: 21));
      expect(current().queueEstimated, isFalse);
    });

    test(
      'shipped lengths are laid out once, from a start in the middle',
      () async {
        final units = Uint16List(6236)..fillRange(0, 6236, 250);
        build(table: DurationTable(units.buffer.asUint8List(), surahs: false));
        final seen = <Duration?>{};
        container.listen(
          recitationControllerProvider.select((s) => s.queueDuration),
          (_, total) => seen.add(total),
        );
        await controller().playQueue(ayahs(4), startIndex: 2);
        await _pump();
        expect(seen.nonNulls, [const Duration(seconds: 20)]);
        expect(current().queuePosition, const Duration(seconds: 10));
        await controller().changeReciter(RecitersCatalogue.byId('husary')!);
        await _pump();
        expect(seen.nonNulls, [const Duration(seconds: 20)]);
      },
    );

    test(
      'a surah added to the queue leaves what was laid out as it was',
      () async {
        build();
        await controller().playSurah(113);
        await _pump();
        final before = current().timeline;
        for (var i = 1; i <= 6; i++) {
          engine.stepTo(i);
          await _pump();
        }
        expect(current().item!.surah, 114);
        for (var i = 0; i < before.length; i++) {
          expect(current().timeline.lengthOf(i), before.lengthOf(i));
        }
      },
    );

    test('a saved file is measured by its size, not estimated', () async {
      build();
      final dir = Directory.systemTemp.createTempSync('queue_lengths');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/b.mp3')
        ..writeAsBytesSync(List<int>.filled(160000, 1));
      store.saved.add('alafasy/3/2');
      store.realFiles['alafasy/3/2'] = file;
      await controller().playQueue(ayahs(3));
      await _pump();
      // The size is read from a real file, which can take longer on a busy
      // machine than the pumps above.
      const measured = Duration(seconds: 10);
      for (var i = 0; i < 200; i++) {
        if (current().timeline.lengthOf(1) == measured) break;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(current().timeline.lengthOf(1), measured);
    });

    test(
      'seeking into another item jumps there and shows the target',
      () async {
        build();
        await controller().playQueue(ayahs(4));
        await _pump();
        engine.length(const Duration(seconds: 10));
        await _pump();
        final timeline = current().timeline;
        // Two fifths into item 2.
        final into = timeline.lengthOf(2) * 0.4;
        final target = timeline.offsetOf(2) + into;

        engine.loadGate = Completer<void>();
        final seeking = controller().seekInQueue(target);
        await _pump();
        // The jump is under way, and the bar is already at the target.
        expect(current().index, 2);
        expect(current().position, into);
        expect(current().queuePosition, target);
        engine.tick(Duration.zero);
        expect(current().queuePosition, target, reason: 'no snap back');
        engine.loadGate!.complete();
        await seeking;
        engine.length(const Duration(seconds: 10));
        await _pump();
        // It is 10 s long in truth: two fifths of it, and the bar stays.
        expect(engine.lastSeek, const Duration(seconds: 4));
        expect(current().position, const Duration(seconds: 4));
        expect(current().queuePosition, target);
      },
    );

    test('a place past the real end of the item is kept inside it', () async {
      build();
      await controller().playQueue(ayahs(4));
      await _pump();
      engine.length(const Duration(seconds: 10));
      final timeline = current().timeline;
      await controller().seekInQueue(
        timeline.offsetOf(2) +
            timeline.lengthOf(2) -
            const Duration(milliseconds: 1),
      );
      await _pump();
      // The item is 8 s long in truth: the place lands inside it.
      engine.length(const Duration(seconds: 8));
      await _pump();
      expect(current().index, 2);
      expect(engine.lastSeek, const Duration(milliseconds: 7800));
    });

    test('seeking into the ayah of a pair goes to the ayah clip', () async {
      build();
      await controller().playSurah(113);
      await _pump();
      engine.length(const Duration(seconds: 3));
      engine.stepTo(1);
      await _pump();
      engine.length(const Duration(seconds: 5));
      await controller().next();
      await _pump();
      expect(current().index, 1);

      // Back into the first item, 6 s in: after its 3 s basmala.
      await controller().seekInQueue(const Duration(seconds: 6));
      await _pump();
      expect(current().index, 0);
      engine.length(const Duration(seconds: 3));
      await _pump();
      expect(
        (engine.lastSeek, engine.lastSeekIndex),
        (const Duration(seconds: 3), 1),
      );
    });

    test('seeking inside the current item is a seek of the engine', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      engine.length(const Duration(seconds: 10));
      await controller().seekInQueue(const Duration(seconds: 6));
      expect(engine.lastSeek, const Duration(seconds: 6));
      expect(current().index, 0);
      expect(current().queuePosition, const Duration(seconds: 6));
    });

    test('a target past the ends is clamped to the queue', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      engine.length(const Duration(seconds: 10));
      await controller().seekInQueue(const Duration(hours: 5));
      await _pump();
      expect(current().index, 2);
      await controller().seekInQueue(const Duration(seconds: -9));
      await _pump();
      expect(current().index, 0);
    });

    test('a newer seek wins and the older one never regresses it', () async {
      build();
      await controller().playQueue(ayahs(4));
      await _pump();
      engine.length(const Duration(seconds: 10));
      final timeline = current().timeline;
      engine.loadGate = Completer<void>();
      final first = controller().seekInQueue(
        timeline.offsetOf(1) + const Duration(seconds: 1),
      );
      final second = controller().seekInQueue(
        timeline.offsetOf(3) + const Duration(seconds: 2),
      );
      await _pump();
      engine.loadGate!.complete();
      await Future.wait([first, second]);
      await _pump();
      expect(current().index, 3);
      expect(current().position, const Duration(seconds: 2));
    });

    test('the notification bar is the surah, from its first ayah', () async {
      build();
      await controller().playFromAyah(const AyahRef(113, 4));
      await _pump();
      engine.length(const Duration(seconds: 10));
      await _pump();
      final bar = handler.mediaItem.value!.duration!;
      // The three ayahs ahead of where listening started are on the bar too.
      expect(bar, greaterThan(current().queueDuration!));
      expect(
        handler.playbackState.value.updatePosition,
        greaterThan(Duration.zero),
      );

      // A seek back past the start opens the whole surah there.
      await handler.seek(Duration.zero);
      await _pump();
      expect(current().queue.items.first.ayah, 1);
      expect(current().index, 0);
    });

    test('the notification shows the queue, not one item', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      engine.length(const Duration(seconds: 10));
      engine.tick(const Duration(seconds: 3));
      await controller().pause();
      expect(handler.mediaItem.value!.duration, current().queueDuration);
      expect(
        handler.playbackState.value.updatePosition,
        current().queuePosition,
      );
      // A seek from the notification is a seek in the queue.
      await handler.seek(
        current().timeline.offsetOf(2) + const Duration(seconds: 1),
      );
      await _pump();
      expect(current().index, 2);
    });
  });

  group('a range', () {
    List<(int, int, bool)> shown() => [
      for (final i in current().queue.items) (i.surah, i.ayah, i.hasBasmala),
    ];

    test('plays its ayahs and stops at its end', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(2, 5),
        to: const AyahRef(2, 7),
        title: 'ثلاث',
      );
      await _pump();
      expect(shown(), [(2, 5, false), (2, 6, false), (2, 7, false)]);
      expect(current().queue.title, 'ثلاث');
      expect(current().queue.continuesToNextSurah, isFalse);
      for (final i in [1, 2]) {
        engine.stepTo(i);
        await _pump();
      }
      engine.finish();
      await _pump();
      expect(current().status, RecitationStatus.idle);
    });

    test('the first ayah of the surah brings its basmala', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(2, 1),
        to: const AyahRef(2, 2),
      );
      await _pump();
      expect(shown(), [(2, 1, true), (2, 2, false)]);
    });

    test(
      'a reversed range is swapped and one past the surah is clamped',
      () async {
        build();
        await controller().playSpan(
          from: const AyahRef(113, 9),
          to: const AyahRef(113, 4),
        );
        await _pump();
        expect(shown(), [(113, 4, false), (113, 5, false)]);

        await controller().playSpan(
          from: const AyahRef(113, 0),
          to: const AyahRef(113, 99),
        );
        await _pump();
        expect(current().queue.length, 5);
        expect(current().queue.items.first.hasBasmala, isTrue);
      },
    );

    test('one ayah is a range of one', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(36, 3),
        to: const AyahRef(36, 3),
      );
      await _pump();
      expect(shown(), [(36, 3, false)]);
    });

    test('a surah past 114 is the last', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(300, 1),
        to: const AyahRef(300, 2),
      );
      await _pump();
      expect(current().item!.surah, 114);
    });
  });

  group('Ayat al-Kursi', () {
    // Under the Warsh Mushaf the edition counts 2:254 where Hafs counts 2:255.
    final warsh = ClipMap({
      const AyahRef(2, 254): [const AyahRef(2, 255)],
      const AyahRef(2, 255): [const AyahRef(2, 256)],
    });

    for (final edition in [MushafEditions.hafs, MushafEditions.warsh]) {
      test(
        'playHafsAyah(2, 255) plays clip 002255 under ${edition.id}',
        () async {
          build(
            edition: edition,
            map: edition == MushafEditions.warsh ? warsh : null,
          );
          await controller().playHafsAyah(2, 255);
          await _pump();
          expect(current().item!.ayahRef, const AyahRef(2, 255));
          expect(path(engine.setCalls.first), endsWith('002255.mp3'));
        },
      );
    }

    test(
      'playAyah takes the edition ayah: Warsh 2:254 is clip 002255',
      () async {
        build(edition: MushafEditions.warsh, map: warsh);
        await controller().playAyah(const AyahRef(2, 254));
        await _pump();
        expect(path(engine.setCalls.first), endsWith('002255.mp3'));
      },
    );

    test(
      'playAyah(2, 255) under Warsh is the next ayah, as the bug was',
      () async {
        build(edition: MushafEditions.warsh, map: warsh);
        await controller().playAyah(const AyahRef(2, 255));
        await _pump();
        expect(path(engine.setCalls.first), endsWith('002256.mp3'));
      },
    );
  });

  group('an ayah Warsh counts as two', () {
    // Hafs 2:255 is Warsh 2:253 and 2:254.
    final warsh = ClipMap({
      const AyahRef(2, 253): [const AyahRef(2, 255)],
      const AyahRef(2, 254): [const AyahRef(2, 255)],
      const AyahRef(2, 255): [const AyahRef(2, 256)],
    });
    const divide = Duration(milliseconds: 11610);

    Future<void> open() async {
      build(edition: MushafEditions.warsh, map: warsh);
      await container.read(clipMapProvider.future);
    }

    test('the second one alone starts where it begins', () async {
      await open();
      await controller().playAyah(const AyahRef(2, 254));
      await _pump();
      expect(path(engine.setCalls.single), endsWith('002255.mp3'));
      expect(engine.setCalls.single.start, divide);
      expect(engine.setCalls.single.end, isNull);
      expect(container.read(currentAyahProvider), const AyahRef(2, 254));
    });

    test('the first one alone stops there', () async {
      await open();
      await controller().playAyah(const AyahRef(2, 253));
      await _pump();
      expect(engine.setCalls.single.start, isNull);
      expect(engine.setCalls.single.end, divide);
      expect(container.read(currentAyahProvider), const AyahRef(2, 253));
    });

    test('playing on from the second leaves the first out', () async {
      await open();
      await controller().playFromAyah(const AyahRef(2, 254));
      await _pump();
      expect(engine.setCalls.single.start, divide);
      expect(current().queue.items.first.half, AyahHalf.second);
      expect(current().queue.items[1].half, isNull);
      expect(container.read(currentAyahProvider), const AyahRef(2, 254));
    });

    test('playing on from the first plays the file whole', () async {
      await open();
      await controller().playFromAyah(const AyahRef(2, 253));
      await _pump();
      expect(engine.setCalls.single.start, isNull);
      expect(engine.setCalls.single.end, isNull);
    });

    test('a span opens and closes on the halves chosen', () async {
      await open();
      await controller().playSpan(
        from: const AyahRef(2, 255),
        to: const AyahRef(2, 256),
        fromHalf: AyahHalf.second,
      );
      await _pump();
      expect(current().queue.items.map((i) => i.half), [AyahHalf.second, null]);

      await controller().playSpan(
        from: const AyahRef(2, 254),
        to: const AyahRef(2, 255),
        toHalf: AyahHalf.first,
      );
      await _pump();
      expect(current().queue.items.map((i) => i.half), [null, AyahHalf.first]);
    });

    test('its place is kept as a place in the whole file', () async {
      await open();
      await controller().playAyah(const AyahRef(2, 254));
      await _pump();
      engine.tick(const Duration(seconds: 3));
      await controller().pause();
      await _pump();
      expect(
        lastPlayedRepo.value!.positionMs,
        (divide + const Duration(seconds: 3)).inMilliseconds,
      );
    });
  });

  group('repeat', () {
    test('the queue repeats N times and then ends', () async {
      build();
      await controller().playQueue(ayahs(2), repeat: 2);
      await _pump();
      expect(current().repeatQueue, 2);
      final seen = <int>[];
      for (final slot in [1, 2, 3]) {
        engine.stepTo(slot);
        await _pump();
        seen.add(current().index);
      }
      expect(seen, [1, 0, 1], reason: 'the second lap starts over');
      engine.finish();
      await _pump();
      expect(current().status, RecitationStatus.idle);
    });

    test('forever never ends', () async {
      build();
      await controller().playQueue(ayahs(2), repeat: 0);
      await _pump();
      for (var slot = 1; slot <= 9; slot++) {
        engine.stepTo(slot);
        await _pump();
        expect(current().index, slot.isOdd ? 1 : 0, reason: 'slot $slot');
      }
      expect(current().status, RecitationStatus.playing);
    });

    test('next at the end of a repeating queue starts it again', () async {
      build();
      await controller().playQueue(ayahs(2), repeat: 0);
      await _pump();
      await controller().next();
      await _pump();
      expect(current().index, 1);
      await controller().next();
      await _pump();
      expect(current().index, 0);
    });

    test('a repeating surah plays itself again, not the next surah', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(113, 1),
        to: const AyahRef(113, 5),
        repeat: 2,
      );
      await _pump();
      // The pair takes two places, then four ayahs: six in all.
      for (var slot = 1; slot <= 5; slot++) {
        engine.stepTo(slot);
        await _pump();
      }
      expect(current().index, 4);
      expect(current().queue.length, 5, reason: 'not extended into 114');
      engine.stepTo(6);
      await _pump();
      expect(current().index, 0);
      expect(current().item!.surah, 113);
    });

    test('a surah played once goes on to the next one', () async {
      build();
      await controller().playSurah(113);
      await _pump();
      for (var slot = 1; slot <= 5; slot++) {
        engine.stepTo(slot);
        await _pump();
      }
      expect(current().queue.length, greaterThan(5));
    });

    test('setQueueRepeat is clamped and belongs to the active queue', () async {
      build();
      await controller().setQueueRepeat(3);
      expect(current().repeatQueue, 1, reason: 'nothing is queued');
      await controller().playQueue(ayahs(2));
      await _pump();
      await controller().setQueueRepeat(500);
      expect(current().repeatQueue, RecitationState.maxRepeatQueue);
      await controller().setQueueRepeat(0);
      expect(current().repeatQueue, 0);
      await controller().setQueueRepeat(-3);
      expect(current().repeatQueue, 1);
      await controller().setQueueRepeat(3);
      expect(prefs.prefs, const RecitationPrefs());
      await controller().playQueue(ayahs(2));
      await _pump();
      expect(current().repeatQueue, 1, reason: 'the next queue starts once');
    });

    test('every way to play starts a queue at once', () async {
      build();
      Future<void> check(Future<void> Function() play) async {
        await controller().playQueue(ayahs(2), repeat: 4);
        await _pump();
        expect(current().repeatQueue, 4);
        await play();
        await _pump();
        expect(current().repeatQueue, 1);
      }

      await check(() => controller().playSurah(113));
      await check(() => controller().playFromAyah(const AyahRef(113, 2)));
      await check(() => controller().playAyah(const AyahRef(113, 2)));
      await check(() => controller().playHafsAyah(113, 2));
      await check(() => controller().playQueue(ayahs(3)));
      await check(
        () => controller().playSpan(
          from: const AyahRef(113, 1),
          to: const AyahRef(113, 2),
        ),
      );
      await controller().playSpan(
        from: const AyahRef(113, 1),
        to: const AyahRef(113, 2),
        repeat: 2,
      );
      await _pump();
      expect(current().repeatQueue, 2);
      await controller().stop();
      expect(current().repeatQueue, 1);
    });

    test('going on to the next surah works after a repeated passage', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(113, 1),
        to: const AyahRef(113, 5),
        repeat: 2,
      );
      await _pump();
      await controller().playSurah(113);
      await _pump();
      for (var slot = 1; slot <= 5; slot++) {
        engine.stepTo(slot);
        await _pump();
      }
      expect(current().queue.length, greaterThan(5));
    });

    test('the saved each-ayah choice is in the state of a new queue', () async {
      build(initial: const RecitationPrefs(repeat: 3));
      await controller().playQueue(ayahs(2));
      await _pump();
      expect(current().repeatEach, 3);
      await controller().stop();
      expect(current().repeatEach, 3);
    });

    test('a changed repeat reloads what is loaded ahead', () async {
      build();
      await controller().playQueue(ayahs(4));
      await _pump();
      expect(engine.playlist, hasLength(4));
      await controller().setRepeat(3);
      await _pump();
      expect(engine.removedAfter, [0]);
      expect(current().repeatEach, 3);
      expect(prefs.prefs.repeat, 3);
      engine.stepTo(1);
      await _pump();
      expect(
        current().index,
        0,
        reason: 'the first ayah goes on to its 2nd time',
      );
      engine.stepTo(2);
      await _pump();
      expect(current().index, 0);
      engine.stepTo(3);
      await _pump();
      expect(current().index, 1);
    });

    test(
      'a changed queue repeat reaches the end that is already loaded',
      () async {
        build();
        await controller().playQueue(ayahs(1));
        await _pump();
        expect(engine.playlist, hasLength(1), reason: 'nothing follows');
        await controller().setQueueRepeat(0);
        await _pump();
        expect(engine.playlist, hasLength(2));
      },
    );
  });

  group('laps and races', () {
    Future<void> toLapTwoItem1() async {
      await controller().playQueue(ayahs(3), repeat: 3);
      await _pump();
      engine.length(const Duration(seconds: 10));
      for (var slot = 1; slot <= 7; slot++) {
        engine.stepTo(slot);
        await _pump();
        engine.length(const Duration(seconds: 10));
      }
      expect(current().index, 1);
    }

    test(
      'previous keeps the lap, so the queue still ends on the 3rd',
      () async {
        build();
        await toLapTwoItem1();
        await controller().previous();
        await _pump();
        expect(current().index, 0);
        engine.stepTo(1);
        await _pump();
        engine.stepTo(2);
        await _pump();
        engine.finish();
        await _pump();
        expect(current().status, RecitationStatus.idle);
      },
    );

    test('jumpTo keeps the lap', () async {
      build();
      await toLapTwoItem1();
      await controller().jumpTo(2);
      await _pump();
      engine.finish();
      await _pump();
      expect(current().status, RecitationStatus.idle);
    });

    test('seekInQueue into another item keeps the lap', () async {
      build();
      await toLapTwoItem1();
      await controller().seekInQueue(
        current().timeline.offsetOf(2) + const Duration(seconds: 1),
      );
      await _pump();
      expect(current().index, 2);
      engine.finish();
      await _pump();
      expect(current().status, RecitationStatus.idle);
    });

    test('a seek in the item is never undone by an older one', () async {
      build();
      await controller().playQueue(ayahs(4));
      await _pump();
      engine.length(const Duration(seconds: 10));
      final at = current().timeline.offsetOf(2);
      await controller().seekInQueue(at + const Duration(seconds: 4));
      await _pump();
      // Another seek in the same item before its length has arrived.
      await controller().seekInQueue(at + const Duration(seconds: 1));
      engine.length(const Duration(seconds: 10));
      await _pump();
      expect(engine.lastSeek, const Duration(seconds: 1));
      expect(current().position, const Duration(seconds: 1));
    });

    test('previous also drops a place still waiting', () async {
      build();
      await controller().playQueue(ayahs(4));
      await _pump();
      engine.length(const Duration(seconds: 10));
      await controller().seekInQueue(
        current().timeline.offsetOf(2) + const Duration(seconds: 4),
      );
      await _pump();
      await controller().previous();
      engine.length(const Duration(seconds: 10));
      await _pump();
      expect(engine.lastSeek, Duration.zero);
      expect(current().position, Duration.zero);
    });

    test(
      'a place that cannot be reached lets the position move again',
      () async {
        build();
        await controller().playQueue(
          RecitationQueue(<RecitationItem>[
            RecitationItem(reciter: reciter, surah: 3, ayah: 1),
            RecitationItem(
              reciter: reciter,
              surah: 2,
              ayah: 1,
              hasBasmala: true,
            ),
          ]),
        );
        await _pump();
        engine.length(const Duration(seconds: 10));
        engine.appendError = StateError('no');
        await controller().seekInQueue(
          current().timeline.offsetOf(1) + const Duration(seconds: 20),
        );
        await _pump();
        engine.length(const Duration(seconds: 3));
        await _pump();
        engine.tick(const Duration(seconds: 1));
        expect(current().position, const Duration(seconds: 1));
      },
    );

    test('a place that waits too long is given up', () async {
      build();
      final before = RecitationController.pendingSeekTimeout;
      RecitationController.pendingSeekTimeout = const Duration(
        milliseconds: 40,
      );
      addTearDown(() => RecitationController.pendingSeekTimeout = before);
      await controller().playQueue(ayahs(3));
      await _pump();
      engine.length(const Duration(seconds: 10));
      await controller().seekInQueue(
        current().timeline.offsetOf(2) + const Duration(seconds: 4),
      );
      await _pump();
      // The stream never says how long it is.
      engine.tick(const Duration(seconds: 1));
      expect(current().position, const Duration(seconds: 4), reason: 'waiting');
      await Future<void>.delayed(const Duration(milliseconds: 80));
      engine.tick(const Duration(seconds: 2));
      expect(current().position, const Duration(seconds: 2));
    });

    test('the bar does not jump when the first clip is measured', () async {
      build();
      await controller().playQueue(ayahs(4));
      await _pump();
      engine.tick(const Duration(seconds: 5));
      final before =
          current().queuePosition.inMilliseconds /
          current().queueDuration!.inMilliseconds;
      final totalBefore = current().queueDuration!;
      engine.length(const Duration(seconds: 5));
      final after =
          current().queuePosition.inMilliseconds /
          current().queueDuration!.inMilliseconds;
      expect(current().queuePosition, const Duration(seconds: 5));
      expect((after - before).abs(), lessThan(0.05));
      expect(
        current().queueDuration!.inMilliseconds,
        greaterThan(totalBefore.inMilliseconds * 0.5),
      );
    });

    test('a pair clamps a place past its real end to inside it', () async {
      build();
      await controller().playQueue(
        RecitationQueue(<RecitationItem>[
          RecitationItem(reciter: reciter, surah: 3, ayah: 1),
          RecitationItem(reciter: reciter, surah: 2, ayah: 1, hasBasmala: true),
          RecitationItem(reciter: reciter, surah: 3, ayah: 3),
        ]),
      );
      await _pump();
      engine.length(const Duration(seconds: 10));
      final target =
          current().timeline.offsetOf(1) + const Duration(seconds: 20);
      await controller().seekInQueue(target);
      await _pump();
      expect(current().index, 1);
      engine.length(const Duration(seconds: 3));
      await _pump();
      expect(engine.lastSeekIndex, 1, reason: 'sent to the ayah recording');
      engine.length(const Duration(seconds: 5));
      await _pump();
      expect(current().position, const Duration(milliseconds: 7800));
      expect(engine.lastSeek, const Duration(milliseconds: 4800));
    });

    test(
      'each ayah repeated inside a repeated queue, with a basmala',
      () async {
        build(initial: const RecitationPrefs(repeat: 2));
        await controller().playQueue(
          RecitationQueue(<RecitationItem>[
            RecitationItem(
              reciter: reciter,
              surah: 2,
              ayah: 1,
              hasBasmala: true,
            ),
            RecitationItem(reciter: reciter, surah: 2, ayah: 2),
          ]),
          repeat: 2,
        );
        await _pump();
        const items = [0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 1];
        expect(current().index, items[0]);
        for (var slot = 1; slot < items.length; slot++) {
          engine.stepTo(slot);
          await _pump();
          expect(current().index, items[slot], reason: 'place $slot');
        }
        engine.finish();
        await _pump();
        expect(current().status, RecitationStatus.idle);
      },
    );

    test('a changed repeat with the basmala playing repeats it', () async {
      build();
      await controller().playQueue(
        RecitationQueue(<RecitationItem>[
          RecitationItem(reciter: reciter, surah: 2, ayah: 1, hasBasmala: true),
          RecitationItem(reciter: reciter, surah: 2, ayah: 2),
        ]),
      );
      await _pump();
      expect(engine.playlist, hasLength(3));
      await controller().setRepeat(2);
      await _pump();
      expect(engine.removedAfter, [0]);
      expect(engine.playlist, hasLength(4));
      expect(
        path(engine.playlist[1]),
        matches(RegExp(r'(bismillah|0/0)\.mp3$')),
      );
      for (final (slot, index) in [(1, 0), (2, 0), (3, 0), (4, 1)]) {
        engine.stepTo(slot);
        await _pump();
        expect(current().index, index, reason: 'place $slot');
      }
    });

    test(
      'a reload during an append waits for it and drops the stale place',
      () async {
        build();
        await controller().playQueue(ayahs(4));
        await _pump();
        engine.appendGate = Completer<void>();
        engine.stepTo(1);
        await _pump();
        final reloading = controller().setRepeat(2);
        await _pump();
        engine.appendGate!.complete();
        await reloading;
        await _pump();
        // The place now playing, then its own second play.
        expect(engine.playlist, hasLength(5));
        expect(path(engine.playlist[2]), endsWith('/3/2.mp3'));
        engine.stepTo(2);
        await _pump();
        expect(current().index, 1);
        engine.stepTo(3);
        await _pump();
        expect(current().index, 2);
      },
    );

    test('a reload while a recording loads does nothing', () async {
      build();
      engine.loadGate = Completer<void>();
      final playing = controller().playQueue(ayahs(3));
      await _pump();
      await controller().setRepeat(3);
      expect(engine.removedAfter, isEmpty);
      engine.loadGate!.complete();
      await playing;
      await _pump();
      engine.stepTo(1);
      await _pump();
      expect(current().index, 0, reason: 'the new count applies');
    });
  });

  test('seeking into another ayah while paused stays paused', () async {
    build();
    await controller().playQueue(ayahs(3));
    await _pump();
    engine.length(const Duration(seconds: 10));
    await _pump();
    await controller().pause();
    final played = <bool>[];
    final subscription = engine.playingStream.listen(played.add);
    addTearDown(subscription.cancel);
    await controller().seekInQueue(const Duration(seconds: 15));
    await _pump();
    expect(current().index, 1);
    expect(played, isNot(contains(true)));
    expect(engine.isPlaying, isFalse);
    expect(current().status, RecitationStatus.paused);
  });

  test('the next surah joins the seek bar only when it starts', () async {
    build();
    await controller().playSurah(113);
    await _pump();
    for (var i = 1; i < 5; i++) {
      engine.stepTo(i);
      await _pump();
    }
    final total = current().queueDuration;
    engine.stepTo(5);
    await _pump();
    expect(current().index, 4, reason: 'the last ayah');
    expect(current().queue.length, greaterThan(5), reason: 'loaded ahead');
    expect(current().timeline.length, 5);
    expect(current().queueDuration, total);
    expect(engine.playlist.length, 9, reason: 'gapless into the next');

    engine.stepTo(6);
    await _pump();
    expect(current().item!.surah, 114);
    expect(current().timeline.length, current().queue.length);
    expect(current().queueDuration, greaterThan(total!));
  });

  group('a span across surahs', () {
    test('resumed, it still ends where it ended', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(112, 3),
        to: const AyahRef(113, 2),
      );
      await _pump();
      await controller().stop();
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().queue.continuesToNextSurah, isFalse);
      expect(
        [for (final i in current().queue.items) '${i.surah}:${i.ayah}'],
        ['112:3', '112:4', '113:1', '113:2'],
      );
    });

    List<String> shown() => [
      for (final i in current().queue.items)
        '${i.surah}:${i.ayah}${i.hasBasmala ? '+b' : ''}',
    ];

    test('crosses two surahs, the second opening with its basmala', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(112, 3),
        to: const AyahRef(113, 2),
      );
      await _pump();
      expect(shown(), ['112:3', '112:4', '113:1+b', '113:2']);
      expect(current().queue.continuesToNextSurah, isFalse);
    });

    test(
      'crosses three, with no basmala for surah 9 or the first ayahs',
      () async {
        build();
        await controller().playSpan(
          from: const AyahRef(112, 4),
          to: const AyahRef(114, 2),
        );
        await _pump();
        expect(shown(), [
          '112:4',
          '113:1+b',
          '113:2',
          '113:3',
          '113:4',
          '113:5',
          '114:1+b',
          '114:2',
        ]);
        await controller().playSpan(
          from: const AyahRef(8, 75),
          to: const AyahRef(9, 2),
        );
        await _pump();
        expect(shown(), ['8:75', '9:1', '9:2']);
        await controller().playSpan(
          from: const AyahRef(1, 7),
          to: const AyahRef(2, 1),
        );
        await _pump();
        expect(shown(), ['1:7', '2:1+b']);
      },
    );

    test('a reversed span is swapped and the ends are kept inside', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(113, 3),
        to: const AyahRef(112, 2),
      );
      await _pump();
      expect(shown(), ['112:2', '112:3', '112:4', '113:1+b', '113:2', '113:3']);
      await controller().playSpan(
        from: const AyahRef(113, 5),
        to: const AyahRef(300, 99),
      );
      await _pump();
      expect(shown().first, '113:5');
      expect(shown().last, '114:6');
    });

    test('it is played again after a repeat, and then ends', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(112, 4),
        to: const AyahRef(113, 1),
        repeat: 2,
      );
      await _pump();
      // 112:4, then the pair of 113:1: three places a lap.
      final seen = <int>[];
      for (final slot in [1, 2, 3, 4, 5]) {
        engine.stepTo(slot);
        await _pump();
        seen.add(current().index);
      }
      expect(seen, [1, 1, 0, 1, 1]);
      engine.finish();
      await _pump();
      expect(current().status, RecitationStatus.idle);
      expect(current().queue.length, 0);
    });

    test('another reciter can be asked for', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(112, 3),
        to: const AyahRef(112, 4),
        reciterId: 'husary',
      );
      await _pump();
      expect({for (final i in current().queue.items) i.reciterId}, {'husary'});
      await controller().playSpan(
        from: const AyahRef(112, 3),
        to: const AyahRef(112, 4),
        reciterId: 'nobody',
      );
      await _pump();
      expect(current().item!.reciterId, reciter.id);
    });
  });

  group('the isti’adha between passages (D-295)', () {
    Playlist passages(List<(AyahRef, AyahRef)> spans) => Playlist(
      id: 'p1',
      name: 'ورد',
      updatedAt: DateTime(2026),
      entries: [
        for (final (i, span) in spans.indexed)
          PlaylistEntry(id: 'e$i', from: span.$1, to: span.$2),
      ],
    );
    final apart = passages(const [
      (AyahRef(2, 255), AyahRef(2, 255)),
      (AyahRef(3, 5), AyahRef(3, 6)),
    ]);
    String said() => FakeIstiadhaStore.pathOf(current().item!.reciter);
    String? pathAt(int place) => switch (engine.playlist[place]) {
      FileRecitationSource(:final path) => path,
      _ => null,
    };

    test('is said before a passage that does not follow the one heard, and '
        'is no part of its time', () async {
      build(playlists: [apart]);
      await controller().playPlaylist('p1');
      await _pump();
      expect(current().istiadhaPlaying, isFalse, reason: 'not at the start');
      expect(pathAt(1), said());
      expect(separators.prefetched, isNotEmpty);

      engine.stepTo(1);
      await _pump();
      expect(current().istiadhaPlaying, isTrue);
      expect(current().item!.ayahRef, const AyahRef(3, 5));
      engine.length(const Duration(seconds: 5));
      engine.tick(const Duration(seconds: 2));
      await _pump();
      expect(current().position, Duration.zero);
      expect(current().duration, isNull);

      engine.stepTo(2);
      await _pump();
      expect(current().istiadhaPlaying, isFalse);
      engine.length(const Duration(seconds: 9));
      expect(current().duration, const Duration(seconds: 9));
      expect(pathAt(3), isNot(said()), reason: '3:6 follows 3:5');
    });

    test('passages that follow one another are one recitation', () async {
      build(
        playlists: [
          passages(const [
            (AyahRef(112, 3), AyahRef(112, 4)),
            (AyahRef(113, 1), AyahRef(113, 2)),
          ]),
        ],
      );
      await controller().playPlaylist('p1');
      await _pump();
      for (var i = 1; i < engine.playlist.length; i++) {
        expect(pathAt(i), isNot(said()));
      }
      expect(separators.prefetched, isEmpty);
    });

    test('next says the passage itself, previous the one before', () async {
      build(playlists: [apart]);
      await controller().playPlaylist('p1');
      await _pump();
      engine.stepTo(1);
      await _pump();
      await controller().next();
      await _pump();
      expect(current().istiadhaPlaying, isFalse);
      expect(current().item!.ayahRef, const AyahRef(3, 5));
      expect(pathAt(0), isNot(said()));

      await controller().playPlaylist('p1');
      await _pump();
      engine.stepTo(1);
      await _pump();
      await controller().previous();
      await _pump();
      expect(current().item!.ayahRef, const AyahRef(2, 255));
    });

    test('a place asked for while it is said is in the passage', () async {
      build(playlists: [apart]);
      await controller().playPlaylist('p1');
      await _pump();
      engine.stepTo(1);
      await _pump();
      await controller().seekInQueue(
        current().timeline.offsetOf(1) + const Duration(seconds: 2),
      );
      await _pump();
      expect(current().istiadhaPlaying, isFalse);
      expect(current().item!.ayahRef, const AyahRef(3, 5));
      expect(pathAt(0), isNot(said()));
    });

    test('a repeated list says it when it starts over', () async {
      build(playlists: [apart]);
      await controller().playPlaylist('p1', repeat: 0);
      await _pump();
      engine.stepTo(1);
      engine.stepTo(2);
      await _pump();
      engine.stepTo(3);
      await _pump();
      expect(current().item!.ayahRef, const AyahRef(3, 6));
      expect(pathAt(4), said(), reason: 'back from 3:6 to 2:255');
    });

    test('one passage repeated says nothing', () async {
      build(
        playlists: [
          passages(const [(AyahRef(2, 1), AyahRef(2, 2))]),
        ],
      );
      await controller().playPlaylist('p1', repeat: 0);
      await _pump();
      engine.stepTo(1);
      await _pump();
      for (var i = 0; i < engine.playlist.length; i++) {
        expect(pathAt(i), isNot(said()));
      }
    });

    test('one that will not play is passed over', () async {
      build(playlists: [apart]);
      await controller().playPlaylist('p1');
      await _pump();
      engine.stepTo(1);
      await _pump();
      engine.fail(StateError('unreadable'), index: 1);
      await _pump();
      expect(current().error, isNull);
      expect(current().istiadhaPlaying, isFalse);
      expect(current().item!.ayahRef, const AyahRef(3, 5));
    });

    test('one that fails to load is left, and no ayah is deleted', () async {
      build(playlists: [apart]);
      // Nothing is loaded ahead, so it is loaded when its turn comes.
      engine.appendError = StateError('not now');
      await controller().playPlaylist('p1');
      await _pump();
      engine.failWhen = (source) =>
          source is FileRecitationSource && source.path == said();
      engine.appendError = null;
      engine.finish();
      await _pump();
      expect(current().error, isNull);
      expect(current().item!.ayahRef, const AyahRef(3, 5));
      expect(current().istiadhaPlaying, isFalse);
      expect(store.deleted, isEmpty);
    });

    test('with no file to be had, the passage follows at once', () async {
      build(playlists: [apart]);
      separators.missing = true;
      await controller().playPlaylist('p1');
      await _pump();
      engine.stepTo(1);
      await _pump();
      expect(current().istiadhaPlaying, isFalse);
      expect(current().item!.ayahRef, const AyahRef(3, 5));
    });
  });

  group('a playlist', () {
    Playlist playlist({List<PlaylistEntry>? entries}) => Playlist(
      id: 'p1',
      name: 'ورد',
      updatedAt: DateTime(2026),
      entries:
          entries ??
          [
            PlaylistEntry(
              id: 'e1',
              from: const AyahRef(112, 3),
              to: const AyahRef(112, 4),
            ),
            PlaylistEntry(
              id: 'e2',
              from: const AyahRef(113, 1),
              to: const AyahRef(113, 2),
              reciterId: 'husary',
            ),
            PlaylistEntry(
              id: 'e3',
              from: const AyahRef(114, 5),
              to: const AyahRef(114, 6),
            ),
          ],
    );

    List<String> shown() => [
      for (final i in current().queue.items) '${i.surah}:${i.ayah}',
    ];

    test('plays its entries in one queue named after it', () async {
      build(playlists: [playlist()]);
      await controller().playPlaylist('p1');
      await _pump();
      final queue = current().queue;
      expect(queue.title, 'ورد');
      expect(queue.playlistId, 'p1');
      expect(queue.continuesToNextSurah, isFalse);
      expect(shown(), ['112:3', '112:4', '113:1', '113:2', '114:5', '114:6']);
      expect(
        [for (final i in queue.items) i.entryId],
        ['e1', 'e1', 'e2', 'e2', 'e3', 'e3'],
      );
      expect(
        [for (final i in queue.items) i.reciterId],
        [reciter.id, reciter.id, 'husary', 'husary', reciter.id, reciter.id],
      );
      expect(current().entryId, 'e1');
    });

    test('the state says which entry is playing', () async {
      build(playlists: [playlist()]);
      await controller().playPlaylist('p1');
      await _pump();
      await controller().jumpTo(3);
      await _pump();
      expect(current().entryId, 'e2');
      await controller().jumpTo(5);
      await _pump();
      expect(current().entryId, 'e3');
    });

    test('starts at an entry, and by its id', () async {
      build(playlists: [playlist()]);
      await controller().playPlaylist('p1', startEntry: 1);
      await _pump();
      expect(current().index, 2);
      expect(current().entryId, 'e2');
      await controller().playPlaylistEntry('p1', 'e3');
      await _pump();
      expect(current().entryId, 'e3');
      await controller().playPlaylistEntry('p1', 'nope');
      await _pump();
      expect(current().entryId, 'e3', reason: 'an unknown entry does nothing');
    });

    test('the repeat is the queue repeat', () async {
      build(playlists: [playlist()]);
      await controller().playPlaylist('p1', repeat: 3);
      await _pump();
      expect(current().repeatQueue, 3);
      await controller().playPlaylist('p1');
      await _pump();
      expect(current().repeatQueue, 1);
    });

    test(
      'shuffle puts all the entries in a seeded order, ayahs in order',
      () async {
        // A seed whose shuffle is not the identity, so this cannot pass by
        // the entries simply staying where they were.
        var seed = 0;
        List<int> shuffled() => [0, 1, 2]..shuffle(Random(seed));
        while (shuffled().join() == '012') {
          seed++;
        }
        final expected = [for (final e in shuffled()) 'e${e + 1}'];
        build(playlists: [playlist()], random: Random(seed));
        await controller().playPlaylist('p1', shuffle: true);
        await _pump();
        final entries = <String>[];
        for (final i in current().queue.items) {
          if (entries.isEmpty || entries.last != i.entryId) {
            entries.add(i.entryId!);
          }
        }
        expect(entries, expected);
        expect(current().index, 0, reason: 'no row was picked');
        for (final e in ['e1', 'e2', 'e3']) {
          final ayahs = [
            for (final i in current().queue.items)
              if (i.entryId == e) i.ayah,
          ];
          expect(ayahs, [...ayahs]..sort());
        }
      },
    );

    test('a picked row leads a shuffled playlist', () async {
      for (final pick in [0, 1, 2]) {
        build(playlists: [playlist()], random: Random(3));
        await controller().playPlaylist('p1', shuffle: true, startEntry: pick);
        await _pump();
        expect(current().entryId, 'e${pick + 1}');
        expect(current().index, 0);
        expect(current().queue.items.first.entryId, 'e${pick + 1}');
      }
    });

    test('shuffle with no picked row does not force the first entry', () async {
      var seed = 0;
      while (([0, 1, 2]..shuffle(Random(seed))).first == 0) {
        seed++;
      }
      build(playlists: [playlist()], random: Random(seed));
      await controller().playPlaylist('p1', shuffle: true);
      await _pump();
      expect(current().entryId, isNot('e1'));
    });

    test('a shuffle never comes out as the list was written', () async {
      var seed = 0;
      while (([0, 1, 2]..shuffle(Random(seed))).join() != '012') {
        seed++;
      }
      build(playlists: [playlist()], random: Random(seed));
      await controller().playPlaylist('p1', shuffle: true);
      await _pump();
      expect(current().queue.items.first.entryId, 'e2');
      expect(current().queue.items.last.entryId, 'e1');
    });

    List<String> order() {
      final entries = <String>[];
      for (final item in current().queue.items) {
        if (entries.isEmpty || entries.last != item.entryId) {
          entries.add(item.entryId!);
        }
      }
      return entries;
    }

    test('shuffle turned on while it plays puts the others after what is '
        'heard, and off puts them back', () async {
      build(playlists: [playlist()], random: Random(1));
      await controller().playPlaylist('p1', startEntry: 1);
      await _pump();
      expect(current().index, 2);
      final loads = engine.setCalls.length;

      await controller().setPlaylistShuffle('p1', shuffle: true);
      await _pump();
      expect(order().first, 'e2');
      expect(order().toSet(), {'e1', 'e2', 'e3'});
      expect(order(), isNot(['e1', 'e2', 'e3']));
      expect(current().index, 0);
      expect(current().item!.ayahRef, const AyahRef(113, 1));
      expect(engine.setCalls, hasLength(loads), reason: 'nothing reloaded');

      // What follows is what the new order says: past the basmala and on.
      engine
        ..stepTo(1)
        ..stepTo(2);
      await _pump();
      expect(current().item!.ayahRef, const AyahRef(113, 2));

      await controller().setPlaylistShuffle('p1', shuffle: false);
      await _pump();
      expect(order(), ['e1', 'e2', 'e3']);
      expect(current().index, 3);
      expect(current().item!.ayahRef, const AyahRef(113, 2));
    });

    // Whether the engine's recording at [place] is that of the item shown,
    // streamed or saved.
    bool heardIsShown(int place) {
      final item = current().item!;
      final padded =
          '${'${item.surah}'.padLeft(3, '0')}'
          '${'${item.ayah}'.padLeft(3, '0')}';
      final heard = switch (engine.playlist[place]) {
        NetworkRecitationSource(:final uri) => uri.path,
        FileRecitationSource(:final path) => path,
      };
      return heard.endsWith('/$padded.mp3') ||
          heard.endsWith('/${item.surah}/${item.ayah}.mp3');
    }

    test('places loaded before a shuffle still name their own ayah', () async {
      build(playlists: [playlist()], random: Random(1));
      await controller().playPlaylist('p1', startEntry: 0);
      await _pump();
      // 112:3, 112:4, the basmala, 113:1, 113:2.
      for (var place = 1; place <= 4; place++) {
        engine.stepTo(place);
        await _pump();
      }
      expect(current().item!.ayahRef, const AyahRef(113, 2));

      await controller().setPlaylistShuffle('p1', shuffle: true);
      await _pump();
      engine.stepTo(3);
      await _pump();
      expect(current().item!.ayahRef, const AyahRef(113, 1));
      expect(heardIsShown(3), isTrue);
    });

    test('the recording that starts while the list is being reordered is the '
        'one shown', () async {
      build(playlists: [playlist()], random: Random(1));
      await controller().playPlaylist('p1', startEntry: 1);
      await _pump();
      // An append that hangs: what is ahead cannot be reloaded until it ends.
      final gate = Completer<void>();
      engine.appendGate = gate;
      engine.stepTo(1);
      await _pump();

      // It ends only once the append does.
      final turned = controller().setPlaylistShuffle('p1', shuffle: true);
      await _pump();
      engine.stepTo(2);
      await _pump();
      expect(current().item!.ayahRef, const AyahRef(113, 2));
      expect(heardIsShown(2), isTrue);
      gate.complete();
      await turned;
      await _pump();
      expect(current().item!.ayahRef, const AyahRef(113, 2));
    });

    test('shuffle is kept for the playlist, resumed too', () async {
      build(playlists: [playlist()], random: Random(1));
      await controller().setPlaylistShuffle('p1', shuffle: true);
      await _pump();
      expect(current().queue.isEmpty, isTrue, reason: 'nothing was playing');

      await controller().playPlaylist('p1', startEntry: 1);
      await _pump();
      expect(order().first, 'e2');
      await controller().next();
      await _pump();
      final left = current().item!;
      await controller().stop();
      await _pump();

      await controller().resumePlaylist('p1');
      await _pump();
      expect(current().item!.ayahRef, left.ayahRef);
      expect(order().first, left.entryId);
      expect(container.read(playlistShuffleProvider('p1')), isTrue);
    });

    test('an empty or missing playlist does nothing', () async {
      build(playlists: [playlist(entries: const <PlaylistEntry>[])]);
      await controller().playPlaylist('p1');
      await controller().playPlaylist('missing');
      await controller().playPlaylistEntry('missing', 'e1');
      await _pump();
      expect(current().status, RecitationStatus.idle);
      expect(engine.setCalls, isEmpty);
    });

    test('editing the playlist while it plays changes nothing', () async {
      build(playlists: [playlist()]);
      await controller().playPlaylist('p1');
      await _pump();
      final notifier = container.read(playlistsProvider.notifier);
      await notifier.removeEntry('p1', 'e2');
      await notifier.delete('p1');
      await _pump();
      expect(current().queue.length, 6);
      expect(current().queue.title, 'ورد');
      engine.stepTo(1);
      await _pump();
      expect(current().index, 1);
      await controller().next();
      await _pump();
      expect(current().index, 2);
    });

    test('the place is kept with the playlist and entry', () async {
      build(playlists: [playlist()]);
      await controller().playPlaylist('p1', startEntry: 2);
      await _pump();
      final saved = lastPlayedRepo.value!;
      expect(saved.playlistId, 'p1');
      expect(saved.entryId, 'e3');
      expect((saved.surah, saved.ayah), (114, 5));
      expect(saved.title, 'ورد');
    });

    LastPlayed record({String? entry = 'e3', int surah = 114, int ayah = 5}) =>
        LastPlayed(
          reciterId: reciter.id,
          kind: LastPlayedKind.ayahRange,
          surah: surah,
          ayah: ayah,
          positionMs: 3000,
          title: 'ورد',
          playlistId: 'p1',
          entryId: entry,
        );

    test('resuming rebuilds the playlist at the saved entry', () async {
      build(playlists: [playlist()], lastPlayed: record());
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().queue.playlistId, 'p1');
      expect(current().queue.title, 'ورد');
      expect(current().entryId, 'e3');
      expect((current().item!.surah, current().item!.ayah), (114, 5));
      expect(current().queue.length, 6);
    });

    test('a deleted playlist falls back to the saved ayah, unnamed', () async {
      build(lastPlayed: record());
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().queue.playlistId, isNull);
      expect(current().queue.title, isNull);
      expect((current().item!.surah, current().item!.ayah), (114, 5));
    });

    test('a reordered playlist still finds the entry by its id', () async {
      final reordered = playlist().entries.reversed.toList();
      build(
        playlists: [playlist(entries: reordered)],
        lastPlayed: record(),
      );
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().queue.playlistId, 'p1');
      expect(current().entryId, 'e3');
      expect((current().item!.surah, current().item!.ayah), (114, 5));
    });

    test('an old record holding an entry index falls back, unnamed', () async {
      build(playlists: [playlist()], lastPlayed: record(entry: null));
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().queue.playlistId, isNull);
      expect(current().queue.title, isNull);
      expect((current().item!.surah, current().item!.ayah), (114, 5));
    });

    test(
      'a playlist resume uses the saved reciter for an unnamed one',
      () async {
        build(
          playlists: [playlist()],
          lastPlayed: const LastPlayed(
            reciterId: 'husary',
            kind: LastPlayedKind.ayahRange,
            surah: 114,
            ayah: 5,
            playlistId: 'p1',
            entryId: 'e3',
          ),
        );
        await controller().resumeLastPlayed();
        await _pump();
        expect(current().item!.reciterId, 'husary');
        // The entry with its own reciter keeps it, whoever was saved.
        expect(
          current().queue.items.firstWhere((i) => i.entryId == 'e2').reciterId,
          'husary',
        );
        expect(
          current().queue.items.firstWhere((i) => i.entryId == 'e1').reciterId,
          'husary',
        );
      },
    );

    test('a playlist that changed shape falls back too', () async {
      build(
        playlists: [playlist()],
        lastPlayed: record(entry: 'gone'),
      );
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().queue.playlistId, isNull);
      expect((current().item!.surah, current().item!.ayah), (114, 5));
      await controller().stop();
      // The saved ayah is no longer inside the entry it was in.
      build(
        playlists: [playlist()],
        lastPlayed: record(entry: 'e1', surah: 114, ayah: 5),
      );
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().queue.playlistId, isNull);
    });
  });

  group('the sleep timer', () {
    /// Lets [by] of the clock pass, a second at a time, ticking the timer.
    Future<void> advance(Duration by) async {
      for (var left = by; left > Duration.zero;) {
        final step = left < const Duration(seconds: 1)
            ? left
            : const Duration(seconds: 1);
        now = now.add(step);
        left -= step;
        for (final timer in sleepTimers.where((t) => t.isActive)) {
          timer.onTick();
        }
        await _pump();
      }
    }

    SleepTimerState? sleep() => current().sleep;
    bool ticking() => sleepTimers.any((t) => t.isActive);

    Future<void> playSurahEnd() async {
      await controller().playSpan(
        from: const AyahRef(112, 3),
        to: const AyahRef(113, 2),
      );
      await _pump();
    }

    test('does nothing when nothing is queued', () async {
      build();
      await controller().startSleepTimer(SleepTimerSpec.minutes(5));
      await _pump();
      expect(sleep(), isNull);
      expect(sleepTimers, isEmpty);
    });

    test(
      'minutes: counts down, fades over the last 30 s, then pauses',
      () async {
        build();
        await controller().playQueue(ayahs(3));
        await _pump();
        await controller().startSleepTimer(SleepTimerSpec.minutes(2));
        await _pump();
        expect(sleep()!.remaining, const Duration(minutes: 2));
        expect(sleep()!.fading, isFalse);
        await advance(const Duration(seconds: 60));
        expect(sleep()!.remaining, const Duration(seconds: 60));
        expect(engine.volume, 1);
        await advance(const Duration(seconds: 45));
        expect(sleep()!.fading, isTrue);
        expect(engine.volume, closeTo(0.5, 0.01));
        await advance(const Duration(seconds: 14));
        expect(engine.volume, closeTo(1 / 30, 0.01));
        expect(engine.isPlaying, isTrue);
        await advance(const Duration(seconds: 1));
        // Paused, not stopped: the notification and the place stay.
        expect(engine.isPlaying, isFalse);
        expect(engine.stopCalls, 0);
        expect(current().status, RecitationStatus.paused);
        expect(current().queue.length, 3);
        expect(handler.mediaItem.value, isNotNull);
        expect(lastPlayedRepo.value, isNotNull);
        expect(engine.volume, 1, reason: 'full again for the next play');
        expect(sleep(), isNull);
        expect(ticking(), isFalse);
      },
    );

    test('minutes: a clock set back does not make it longer', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.minutes(20));
      await _pump();
      await advance(const Duration(minutes: 5));
      now = now.subtract(const Duration(hours: 3));
      await advance(const Duration(seconds: 1));
      expect(
        sleep()!.remaining,
        lessThanOrEqualTo(const Duration(minutes: 15)),
      );
      expect(sleep()!.remaining, greaterThan(const Duration(minutes: 14)));
    });

    test('minutes: the notification says how long is left', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.minutes(20));
      await _pump();
      expect(handler.mediaItem.value!.artist, startsWith('٢٠ دقيقة متبقية'));
      await advance(const Duration(minutes: 5));
      expect(handler.mediaItem.value!.artist, startsWith('١٥ دقيقة متبقية'));
      controller().cancelSleepTimer();
      expect(handler.mediaItem.value!.artist, isNot(contains('متبقية')));
    });

    test('extending adds time and ends a fade', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.minutes(1));
      await _pump();
      await advance(const Duration(seconds: 40));
      expect(sleep()!.fading, isTrue);
      expect(engine.volume, lessThan(1));
      controller().extendSleepTimer(const Duration(minutes: 5));
      expect(sleep()!.remaining, const Duration(minutes: 5, seconds: 20));
      expect(sleep()!.fading, isFalse);
      expect(engine.volume, 1);
      await advance(const Duration(minutes: 6));
      expect(engine.isPlaying, isFalse);
    });

    test(
      'extending does nothing for the end kinds or without a timer',
      () async {
        build();
        await controller().playQueue(ayahs(3));
        await _pump();
        controller().extendSleepTimer(const Duration(minutes: 5));
        expect(sleep(), isNull);
        await controller().startSleepTimer(SleepTimerSpec.endOfSurah);
        await _pump();
        controller().extendSleepTimer(const Duration(minutes: 5));
        expect(sleep()!.remaining, isNull);
      },
    );

    test('cancelling stops it and puts the volume back', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.minutes(1));
      await _pump();
      await advance(const Duration(seconds: 45));
      expect(engine.volume, lessThan(1));
      controller().cancelSleepTimer();
      expect(sleep(), isNull);
      expect(engine.volume, 1);
      expect(ticking(), isFalse);
      await advance(const Duration(minutes: 5));
      expect(engine.isPlaying, isTrue);
    });

    test('a new timer replaces the old one', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.minutes(1));
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.minutes(10));
      await _pump();
      expect(sleep()!.remaining, const Duration(minutes: 10));
      expect(sleepTimers.where((t) => t.isActive), hasLength(1));
      await advance(const Duration(minutes: 2));
      expect(engine.isPlaying, isTrue);
    });

    test('stop and a new queue cancel it', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.minutes(1));
      await _pump();
      await advance(const Duration(seconds: 45));
      await controller().stop();
      expect(sleep(), isNull);
      expect(engine.volume, 1);
      expect(ticking(), isFalse);

      await controller().playQueue(ayahs(3));
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.minutes(1));
      await _pump();
      await advance(const Duration(seconds: 45));
      await controller().playQueue(ayahs(2));
      await _pump();
      expect(sleep(), isNull);
      expect(engine.volume, 1);
      await advance(const Duration(minutes: 5));
      expect(engine.isPlaying, isTrue);
      await controller().playSurah(113);
      await _pump();
      expect(sleep(), isNull);
    });

    test('it keeps counting in real time through pause and resume', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.minutes(1));
      await _pump();
      await controller().pause();
      await advance(const Duration(seconds: 30));
      expect(sleep()!.remaining, const Duration(seconds: 30));
      await controller().resume();
      expect(sleep(), isNotNull);
      await advance(const Duration(seconds: 30));
      expect(sleep(), isNull);
      expect(engine.isPlaying, isFalse);
    });

    test(
      'the end of the surah: fades the last clip, pauses, never goes on',
      () async {
        build();
        await playSurahEnd();
        await controller().startSleepTimer(SleepTimerSpec.endOfSurah);
        await _pump();
        // 112:3 plays, 112:4 is the last of the surah: nothing after it.
        expect(engine.playlist, hasLength(2));
        engine.length(const Duration(seconds: 10));
        engine.stepTo(1);
        await _pump();
        engine.length(const Duration(seconds: 40));
        expect(
          engine.playlist,
          hasLength(2),
          reason: 'nothing is loaded after',
        );
        engine.tick(const Duration(seconds: 5));
        await advance(const Duration(seconds: 1));
        expect(sleep()!.endsAfterItem, isTrue);
        expect(sleep()!.fading, isFalse);
        engine.tick(const Duration(seconds: 25));
        await advance(const Duration(seconds: 1));
        expect(sleep()!.fading, isTrue);
        expect(engine.volume, closeTo(0.5, 0.05));
        engine.finish();
        await _pump();
        expect(engine.isPlaying, isFalse);
        expect(engine.stopCalls, 0);
        expect(current().status, RecitationStatus.paused);
        expect(current().item!.ayah, 4);
        expect(current().item!.surah, 112);
        expect(engine.volume, 1);
        expect(sleep(), isNull);
        expect(engine.setCalls, hasLength(1), reason: 'no other queue started');
      },
    );

    test(
      'says when it stops, and a timer of minutes moves with «more»',
      () async {
        build();
        await controller().playSurah(2);
        await _pump();
        final start = now;
        await controller().startSleepTimer(SleepTimerSpec.minutes(20));
        expect(sleep()!.endsAt, start.add(const Duration(minutes: 20)));
        expect(sleep()!.estimated, isFalse);
        await advance(const Duration(seconds: 90));
        expect(sleep()!.endsAt, start.add(const Duration(minutes: 20)));
        controller().extendSleepTimer(const Duration(minutes: 10));
        expect(sleep()!.endsAt, start.add(const Duration(minutes: 30)));
      },
    );

    test('the end of the surah: worked out from the lengths and the speed, '
        'steady while playing, unknown while paused', () async {
      build();
      await playSurahEnd();
      engine.length(const Duration(seconds: 10));
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.endOfSurah);
      final normal = sleep()!.endsAt!.difference(now);
      final timeline = current().timeline;
      // What is left of 112:3, then 112:4; never the next surah.
      expect(
        normal.inMilliseconds,
        closeTo(
          (timeline.offsetOf(2) - current().queuePosition).inMilliseconds,
          2,
        ),
      );
      expect(sleep()!.estimated, isTrue);
      final shown = sleep()!.endsAt;
      engine.tick(const Duration(seconds: 1));
      await advance(const Duration(seconds: 1));
      expect(sleep()!.endsAt, shown);
      final before = controller().sleepEndFor(SleepTimerSpec.endOfSurah)!;
      await controller().setSpeed(2);
      final after = controller().sleepEndFor(SleepTimerSpec.endOfSurah)!;
      expect(
        after.difference(now).inMilliseconds,
        closeTo(before.difference(now).inMilliseconds / 2, 2),
      );
      await controller().pause();
      await _pump();
      await advance(const Duration(seconds: 1));
      expect(sleep()!.endsAt, isNull);
      controller().cancelSleepTimer();
    });

    test('the end of the surah without a known length just pauses', () async {
      build();
      await playSurahEnd();
      await controller().startSleepTimer(SleepTimerSpec.endOfSurah);
      await _pump();
      engine.stepTo(1);
      await _pump();
      await advance(const Duration(seconds: 5));
      expect(engine.volume, 1);
      engine.finish();
      await _pump();
      expect(engine.isPlaying, isFalse);
      expect(sleep(), isNull);
    });

    test(
      'a timer asked for on the last clip removes what is loaded after',
      () async {
        build();
        await playSurahEnd();
        await controller().jumpTo(1);
        await _pump();
        expect(
          engine.playlist,
          hasLength(4),
          reason: 'the next ones are loaded',
        );
        await controller().startSleepTimer(SleepTimerSpec.endOfSurah);
        await _pump();
        expect(engine.playlist, hasLength(1));
        // Cancelled, the places ahead come back.
        controller().cancelSleepTimer();
        await _pump();
        expect(engine.playlist, hasLength(4));
      },
    );

    test('the end of the surah does not extend a queue that goes on', () async {
      build();
      await controller().playSurah(112);
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.endOfSurah);
      await _pump();
      for (var slot = 1; slot <= 4; slot++) {
        engine.stepTo(slot);
        await _pump();
      }
      expect(current().item!.ayah, 4);
      expect(current().queue.length, 4);
      engine.finish();
      await _pump();
      expect(current().queue.length, 4, reason: 'surah 113 was not added');
      expect(current().status, RecitationStatus.paused);
    });

    test('the end of the surah does not play the queue again', () async {
      for (final repeat in [2, 0]) {
        build();
        await controller().playSpan(
          from: const AyahRef(112, 3),
          to: const AyahRef(112, 4),
          repeat: repeat,
        );
        await _pump();
        await controller().startSleepTimer(SleepTimerSpec.endOfSurah);
        await _pump();
        engine.stepTo(1);
        await _pump();
        engine.finish();
        await _pump();
        expect(current().status, RecitationStatus.paused);
        expect(current().index, 1);
        expect(sleep(), isNull);
      }
    });

    test(
      'each ayah repeated: only the last play of the last ayah ends it',
      () async {
        build(initial: const RecitationPrefs(repeat: 2));
        await controller().playSpan(
          from: const AyahRef(112, 3),
          to: const AyahRef(112, 4),
        );
        await _pump();
        await controller().startSleepTimer(SleepTimerSpec.endOfSurah);
        await _pump();
        engine.stepTo(1);
        await _pump();
        engine.stepTo(2);
        await _pump();
        expect(current().index, 1);
        await advance(const Duration(seconds: 1));
        expect(sleep()!.endsAfterItem, isFalse, reason: 'its first play');
        engine.stepTo(3);
        await _pump();
        await advance(const Duration(seconds: 1));
        expect(sleep()!.endsAfterItem, isTrue);
        engine.finish();
        await _pump();
        expect(current().status, RecitationStatus.paused);
      },
    );

    test('the end of the juz stops at the last ayah of the juz', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(2, 140),
        to: const AyahRef(2, 143),
      );
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.endOfJuz);
      await _pump();
      engine.stepTo(1);
      await _pump();
      expect(current().item!.ayah, 141);
      expect(engine.playlist, hasLength(2), reason: '2:142 is in the next juz');
      engine.finish();
      await _pump();
      expect(current().status, RecitationStatus.paused);
      expect(current().item!.ayah, 141);
      expect(sleep(), isNull);
    });

    test(
      'after the end of the surah, playing again restarts that ayah',
      () async {
        build();
        await playSurahEnd();
        await controller().startSleepTimer(SleepTimerSpec.endOfSurah);
        await _pump();
        engine.stepTo(1);
        await _pump();
        engine.finish();
        await _pump();
        await controller().resume();
        await _pump();
        expect(current().item!.ayah, 4);
        expect(engine.setCalls, hasLength(2));
        expect(current().status, RecitationStatus.playing);
      },
    );

    test('the notification says until the end of the surah', () async {
      build();
      await playSurahEnd();
      await controller().startSleepTimer(SleepTimerSpec.endOfSurah);
      await _pump();
      expect(handler.mediaItem.value!.artist, startsWith('حتى نهاية السورة'));
      await controller().stop();
      expect(sleep(), isNull);
    });

    test('disposing the controller cancels the timer', () async {
      build();
      await controller().playQueue(ayahs(3));
      await _pump();
      await controller().startSleepTimer(SleepTimerSpec.minutes(5));
      await _pump();
      expect(ticking(), isTrue);
      container.dispose();
      expect(ticking(), isFalse);
    });
  });

  group('the basmala that opens a surah', () {
    RecitationQueue pairQueue() => RecitationQueue(<RecitationItem>[
      RecitationItem(reciter: reciter, surah: 2, ayah: 1, hasBasmala: true),
      RecitationItem(reciter: reciter, surah: 2, ayah: 2),
    ]);

    test('is flagged while its clip plays, then the ayah clip', () async {
      build();
      await controller().playQueue(pairQueue());
      await _pump();
      expect(current().basmalaPlaying, isTrue);
      expect(current().basmalaSurah, 2);
      expect(container.read(currentAyahProvider), const AyahRef(2, 1));
      engine.stepTo(1);
      await _pump();
      expect(current().basmalaPlaying, isFalse);
      expect(current().basmalaSurah, isNull);
      expect(container.read(currentAyahProvider), const AyahRef(2, 1));
      engine.stepTo(2);
      await _pump();
      expect(current().basmalaPlaying, isFalse);
      expect(container.read(currentAyahProvider), const AyahRef(2, 2));
    });

    test('is not flagged for an item without one, nor when idle', () async {
      build();
      await controller().playQueue(ayahs(2));
      await _pump();
      expect(current().basmalaPlaying, isFalse);
      expect(current().basmalaSurah, isNull);
      await controller().playQueue(pairQueue());
      await _pump();
      expect(current().basmalaPlaying, isTrue);
      await controller().stop();
      expect(current().basmalaPlaying, isFalse);
      expect(current().basmalaSurah, isNull);
    });

    test('a seek back into the basmala part flags it again', () async {
      build();
      await controller().playQueue(pairQueue());
      await _pump();
      engine.length(const Duration(seconds: 3));
      engine.stepTo(1);
      await _pump();
      engine.length(const Duration(seconds: 5));
      expect(current().basmalaPlaying, isFalse);
      await controller().seekInQueue(const Duration(seconds: 1));
      await _pump();
      expect(engine.lastSeekIndex, 0);
      expect(current().basmalaPlaying, isTrue);
      // And forward again into the ayah.
      await controller().seekInQueue(const Duration(seconds: 6));
      await _pump();
      expect(current().basmalaPlaying, isFalse);
    });

    test('is repeated on its own, not with each play of the ayah', () async {
      build(initial: const RecitationPrefs(repeat: 2));
      await controller().playQueue(pairQueue());
      await _pump();
      final seen = <bool>[current().basmalaPlaying];
      for (final slot in [1, 2, 3, 4]) {
        engine.stepTo(slot);
        await _pump();
        seen.add(current().basmalaPlaying);
      }
      // basmala twice, ayah twice, then the plain next item.
      expect(seen, [true, true, false, false, false]);
    });

    test('a resume after the basmala is not flagged', () async {
      build(
        lastPlayed: LastPlayed(
          reciterId: reciter.id,
          kind: LastPlayedKind.ayahRange,
          surah: 2,
          ayah: 1,
          endAyah: 2,
          positionMs: 5000,
        ),
      );
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().basmalaPlaying, isTrue, reason: 'it starts there');
      engine.length(const Duration(seconds: 3));
      await _pump();
      expect(engine.lastSeekIndex, 1);
      expect(current().basmalaPlaying, isFalse);
    });
  });
}

String path(RecitationSource s) => switch (s) {
  NetworkRecitationSource(:final uri) => uri.path,
  FileRecitationSource(:final path) => path,
};

class _FakeTimer implements Timer {
  _FakeTimer(this.onTick);

  final void Function() onTick;
  bool _active = true;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;

  @override
  void cancel() => _active = false;
}
