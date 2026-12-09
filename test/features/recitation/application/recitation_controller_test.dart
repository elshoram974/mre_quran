import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/last_played_provider.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_engine.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/domain/recitation_prefs.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';

import '../../../helpers/fake_ayah_audio_store.dart';
import '../../../helpers/fake_quran_metadata_source.dart';
import '../../../helpers/fake_recitation_engine.dart';
import '../../../helpers/memory_last_played_repository.dart';
import '../../../helpers/memory_recitation_prefs_repository.dart';

Future<void> _pump() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final reciter = RecitersCatalogue.byId('alafasy')!;
  late FakeRecitationEngine engine;
  late FakeAyahAudioStore store;
  late RecitationHandler handler;
  late MemoryRecitationPrefsRepository prefs;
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
  }) {
    handlerBuilds = 0;
    labels = RecitationLabels(
      languageCode: 'ar',
      surahName: (s) => 'س$s',
      formatNumber: (n) => formatDigits(n, arabic: true),
    );
    engine = FakeRecitationEngine();
    store = FakeAyahAudioStore();
    handler = RecitationHandler();
    prefs = MemoryRecitationPrefsRepository(initial);
    container = ProviderContainer(
      overrides: [
        recitationEngineProvider.overrideWithValue(engine),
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
        lastPlayedRepositoryProvider.overrideWithValue(
          MemoryLastPlayedRepository(),
        ),
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        printedEditionProvider.overrideWithValue(MushafEditions.hafs),
        clipMapProvider.overrideWith((ref) => map ?? ClipMap.identity),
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
    expect(engine.playlist, hasLength(2));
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

    await controller().seekTo(const Duration(seconds: 2));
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

  test('seekTo shows the target at once and never passes the ends', () async {
    build();
    await controller().playQueue(ayahs(2));
    await _pump();
    engine.length(const Duration(seconds: 10));
    await controller().seekTo(const Duration(seconds: 99));
    expect(current().position, const Duration(seconds: 10));
    expect(engine.lastSeek, const Duration(seconds: 10));
    await controller().seekTo(const Duration(seconds: -4));
    expect(current().position, Duration.zero);

    engine.seekGate = Completer<void>();
    final pending = controller().seekTo(const Duration(seconds: 6));
    // The engine has not moved yet, the bar already shows the target.
    expect(current().position, const Duration(seconds: 6));
    engine.seekGate!.complete();
    await pending;
    expect(engine.lastSeek, const Duration(seconds: 6));
    expect(current().position, const Duration(seconds: 6));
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

  test('repeat plays each ayah N times', () async {
    build(initial: const RecitationPrefs(repeat: 2));
    await controller().playQueue(ayahs(2));
    await _pump();
    expect(engine.playlist, hasLength(2));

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
    expect(media.title, 'سورة س2 · آية ٢٥٥');
    expect(media.artist, reciter.name('ar'));
    expect(media.album, 'قائمتي');
    expect(media.extras, containsPair('surah', 2));
    expect(media.extras, containsPair('ayah', 255));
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
    expect(handler.playbackState.value.controls[1], MediaControl.pause);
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
    expect(handler.playbackState.value.controls[1], MediaControl.play);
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
    expect(handler.mediaItem.value!.title, 'سورة س3 · آية ١');

    labels = RecitationLabels(
      languageCode: 'en',
      surahName: (s) => 'S$s',
      formatNumber: (n) => formatDigits(n, arabic: false),
    );
    container.invalidate(recitationLabelsProvider);
    await controller().playQueue(ayahs(1));
    await _pump();
    expect(handler.mediaItem.value!.title, 'Surah S3 · Ayah 1');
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
    final other = RecitersCatalogue.of('hafs').last;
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
        expect(engine.playlist, hasLength(2));
        expect(url(engine.playlist.last), endsWith('/113001.mp3'));
        expect(handler.mediaItem.value!.title, 'سورة س113 · آية ١');

        engine.stepTo(1);
        await _pump();
        expect(current().index, 0, reason: 'still the same item');
        expect(handler.mediaItem.value!.title, 'سورة س113 · آية ١');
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

    test('next and previous take the pair as one step', () async {
      build();
      await controller().playSurah(113);
      await _pump();
      engine.stepTo(1);
      await _pump();
      await controller().next();
      await _pump();
      expect(current().index, 1);
      expect(
        url(engine.setCalls.last),
        matches(RegExp(r'(113002|113/2)\.mp3$')),
      );

      await controller().previous();
      await _pump();
      expect(current().index, 0);
      expect(
        url(engine.setCalls.last),
        matches(RegExp(r'(bismillah|0/0)\.mp3$')),
      );
    });

    test('repeat plays the pair each time', () async {
      build(initial: const RecitationPrefs(repeat: 2));
      await controller().playSurah(113);
      await _pump();
      for (final slot in [1, 2, 3]) {
        engine.stepTo(slot);
        await _pump();
        expect(current().index, 0, reason: 'slot $slot');
      }
      engine.stepTo(4);
      await _pump();
      expect(current().index, 1);
    });

    test('seeking crosses from one recording to the other', () async {
      build();
      await controller().playSurah(113);
      await _pump();
      engine.length(const Duration(seconds: 3));
      engine.stepTo(1);
      await _pump();
      engine.length(const Duration(seconds: 5));

      await controller().seekTo(const Duration(seconds: 1));
      expect(
        (engine.lastSeek, engine.lastSeekIndex),
        (const Duration(seconds: 1), 0),
      );
      await _pump();
      await controller().seekTo(const Duration(seconds: 5));
      expect(
        (engine.lastSeek, engine.lastSeekIndex),
        (const Duration(seconds: 2), 1),
      );
    });

    test('surah 9 and a reciter with no basmala have no pair', () async {
      build();
      await controller().playSurah(9);
      await _pump();
      expect(engine.playlist, hasLength(2), reason: 'ayah 1 and ayah 2');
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
}
