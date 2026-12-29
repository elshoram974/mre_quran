import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/assets/app_assets.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/tafsir_provider.dart';
import 'package:mre_quran/features/recitation/application/playlist_memory_provider.dart';
import 'package:mre_quran/features/recitation/application/last_played_provider.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_engine.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/duration_table.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/domain/recitation_prefs.dart';
import 'package:mre_quran/features/recitation/domain/sleep_timer.dart';
import 'package:mre_quran/features/recitation/domain/surah_timings.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';

import '../../../helpers/memory_playlist_memory_repository.dart';
import '../../../helpers/fake_audio_player.dart';
import '../../../helpers/fake_ayah_audio_store.dart';
import '../../../helpers/fake_quran_metadata_source.dart';
import '../../../helpers/fake_recitation_engine.dart';
import '../../../helpers/memory_last_played_repository.dart';
import '../../../helpers/memory_playlists_repository.dart';
import '../../../helpers/memory_recitation_prefs_repository.dart';
import '../../../helpers/fake_istiadha_store.dart';

Future<void> _pump() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// The map of a reading that is not Hafs, complete as the app makes it.
ClipMap _map(String reading, SurahTimings timings) => ClipMap(
  parseHafsMap(
    File('assets/quran/riwayat/${reading}_hafs.txt').readAsStringSync(),
  ),
  ayahCount: timings.ayahCount,
);

SurahTimings _timings(String reciterId) => SurahTimings.parse(
  File(AppAssets.surahTimings(reciterId)).readAsStringSync(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final qalon = RecitersCatalogue.byId('qalon-hudhaify')!;
  final husary = RecitersCatalogue.byId('qalon-husary')!;
  final hafs = RecitersCatalogue.byId('alafasy')!;
  final timings = _timings('qalon-hudhaify');
  final qalonMap = _map('qalon', timings);

  late FakeRecitationEngine engine;
  late FakeAyahAudioStore store;
  late MemoryLastPlayedRepository lastPlayedRepo;
  late ProviderContainer container;

  RecitationController controller() =>
      container.read(recitationControllerProvider.notifier);
  RecitationState current() => container.read(recitationControllerProvider);

  void build({
    String? reciterId,
    String? qiraa,
    MushafEdition edition = MushafEditions.qalon,
    ClipMap? map,
    RecitationEngine? realEngine,
    DurationTable? table,
  }) {
    lastPlayedRepo = MemoryLastPlayedRepository(null);
    engine = FakeRecitationEngine();
    store = FakeAyahAudioStore();
    final handler = RecitationHandler();
    container = ProviderContainer(
      overrides: [
        istiadhaStoreProvider.overrideWithValue(FakeIstiadhaStore()),
        recitationEngineProvider.overrideWithValue(realEngine ?? engine),
        durationTableProvider.overrideWith((ref, _) => table),
        ayahAudioStoreProvider.overrideWithValue(store),
        recitationHandlerProvider.overrideWith((ref) async => handler),
        recitationLabelsProvider.overrideWith(
          (ref) => RecitationLabels(
            languageCode: 'ar',
            surahName: (s) => 'س$s',
            formatNumber: (n) => formatDigits(n, arabic: true),
          ),
        ),
        recitationPrefsRepositoryProvider.overrideWithValue(
          MemoryRecitationPrefsRepository(
            RecitationPrefs(
              qiraaOverride: qiraa,
              lastReciterByQiraa: reciterId == null
                  ? const <String, String>{}
                  : <String, String>{
                      RecitersCatalogue.byId(reciterId)!.qiraaId: reciterId,
                    },
            ),
          ),
        ),
        playlistMemoryRepositoryProvider.overrideWithValue(
          MemoryPlaylistMemoryRepository(),
        ),
        lastPlayedRepositoryProvider.overrideWithValue(lastPlayedRepo),
        recitationPlaylistsRepositoryProvider.overrideWithValue(
          MemoryPlaylistsRepository(const []),
        ),
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        printedEditionProvider.overrideWithValue(edition),
        clipMapProvider.overrideWith((ref) => map ?? qalonMap),
        recitationLettersProvider.overrideWith(
          (ref) => Future<int? Function(AyahRef)>.value((AyahRef a) => 100),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(recitationControllerProvider, (_, _) {});
  }

  String address(RecitationSource s) => switch (s) {
    NetworkRecitationSource(:final uri) => uri.toString(),
    FileRecitationSource(:final path) => path,
  };

  /// Where [ayah] of the reading begins and ends in the recording.
  ({Duration start, Duration? end}) clip(AyahRef ayah, [SurahTimings? from]) {
    final t = from ?? timings;
    return (
      start: t.start(ayah.surah, ayah.ayah),
      end: t.end(ayah.surah, ayah.ayah),
    );
  }

  void expectClip(RecitationSource source, AyahRef ayah) {
    final want = clip(ayah);
    expect(source.start, want.start, reason: '$ayah starts');
    expect(source.end, want.end, reason: '$ayah ends');
  }

  group('with the voice of Qalun on its own Mushaf', () {
    test(
      'an ayah is the stretch of the surah recording that says it',
      () async {
        build();
        await controller().playAyah(const AyahRef(2, 5));
        await _pump();
        final source = engine.setCalls.single;
        expect(
          address(source),
          'https://cdn.mp3quran.net/audio/ali-hudhaifi/r2/002.mp3',
        );
        expectClip(source, const AyahRef(2, 5));
        expect(container.read(currentAyahProvider), const AyahRef(2, 5));
      },
    );

    test(
      'two Hafs ayahs that are one of the reading play as one clip',
      () async {
        build();
        await controller().playAyah(const AyahRef(2, 1));
        await _pump();
        expect(current().queue.items, hasLength(1));
        expect(current().item!.ayahRef, const AyahRef(2, 1));
        expectClip(engine.setCalls.single, const AyahRef(2, 1));
        expect(container.read(currentAyahProvider), const AyahRef(2, 1));
      },
    );

    test(
      'each half of a Hafs ayah the reading counts as two is its own',
      () async {
        build();
        // Hafs 2:255 is 2:253 and 2:254 of Qalun.
        await controller().playAyah(const AyahRef(2, 254));
        await _pump();
        expectClip(engine.setCalls.single, const AyahRef(2, 254));
        expect(container.read(currentAyahProvider), const AyahRef(2, 254));
        await controller().playAyah(const AyahRef(2, 253));
        await _pump();
        expectClip(engine.setCalls.last, const AyahRef(2, 253));
        expect(container.read(currentAyahProvider), const AyahRef(2, 253));
      },
    );

    test(
      'so is the second half the map does not list (3:4, and 1:7)',
      () async {
        build();
        for (final ayah in [const AyahRef(3, 4), const AyahRef(1, 7)]) {
          await controller().playAyah(ayah);
          await _pump();
          expectClip(engine.setCalls.last, ayah);
          expect(container.read(currentAyahProvider), ayah, reason: '$ayah');
        }
      },
    );

    test(
      'the last ayah ends where the shipped recording length says',
      () async {
        // Every recording is one hour long.
        final ms = Uint32List(114)..fillRange(0, 114, 3600000);
        build(table: DurationTable(ms.buffer.asUint8List(), surahs: true));
        await controller().playSurah(113);
        await _pump();
        expect(
          current().queueDuration,
          const Duration(hours: 1) - timings.start(113, 1),
        );
        expect(current().queueEstimated, isFalse);
      },
    );

    test('the ayah shown is the one being said, all through a surah '
        'played as one recording', () async {
      final player = FakeAudioPlayer(
        byHand: true,
        recordingLength: const Duration(hours: 1),
      );
      build(realEngine: JustAudioRecitationEngine(player: player));
      // Nothing is asked of the network: the times are the app's own.
      store.saved.add('qalon-hudhaify/36/0');
      await controller().playSurah(36);
      await _pump();
      expect(player.playing, isTrue);

      const step = Duration(milliseconds: 200);
      final last = timings.ayahCount(36);
      final seen = <int>{};
      var at = timings.start(36, 1);
      final end = timings.start(36, last) + step;
      while (at < end) {
        player.advance(step);
        at += step;
        await _pump();
        final shown = container.read(currentAyahProvider)!;
        expect(shown.surah, 36);
        seen.add(shown.ayah);
        // Never early, and late by no more than one report of the position.
        const slack = Duration(milliseconds: 45);
        expect(at + slack, greaterThanOrEqualTo(timings.start(36, shown.ayah)));
        final over = timings.end(36, shown.ayah);
        if (over != null) expect(at, lessThan(over + step));
      }
      expect(seen, {for (var a = 1; a <= last; a++) a});
      expect(player.seeks, isEmpty);
      expect(player.heard, hasLength(1));
    });

    test('a surah goes ayah by ayah, each from its own start', () async {
      build();
      await controller().playSurah(2);
      await _pump();
      // The reading counts 285 ayahs where Hafs counts 286: no Basmala item,
      // and 2:1 is one clip.
      expect(current().queue.items.first.ayahRef, const AyahRef(2, 1));
      expect(current().queue.items.first.hasBasmala, isFalse);
      final ayahs = <AyahRef>[];
      for (var i = 0; i < 6; i++) {
        if (i > 0) {
          engine.stepTo(i);
          await _pump();
        }
        final shown = container.read(currentAyahProvider)!;
        ayahs.add(shown);
        expectClip(engine.playlist[i], shown);
        expect(
          address(engine.playlist[i]),
          'https://cdn.mp3quran.net/audio/ali-hudhaifi/r2/002.mp3',
        );
      }
      expect(ayahs, [for (var a = 1; a <= 6; a++) AyahRef(2, a)]);
      expect(store.saves, isEmpty, reason: 'nothing is kept in the background');
    });

    test('Al-Fatiha has its seven ayahs and no Basmala before them', () async {
      build();
      await controller().playSurah(1);
      await _pump();
      expect(current().queue.items.first.hasBasmala, isFalse);
      final shown = <AyahRef>[];
      for (var i = 0; i < 7; i++) {
        if (i > 0) {
          engine.stepTo(i);
          await _pump();
        }
        shown.add(container.read(currentAyahProvider)!);
      }
      expect(shown, [for (var a = 1; a <= 7; a++) AyahRef(1, a)]);
      expectClip(engine.playlist.first, const AyahRef(1, 1));
    });

    test('playing on from an ayah leaves out what is before it', () async {
      build();
      await controller().playFromAyah(const AyahRef(3, 4));
      await _pump();
      expectClip(engine.setCalls.single, const AyahRef(3, 4));
      expect(container.read(currentAyahProvider), const AyahRef(3, 4));
      engine.stepTo(1);
      await _pump();
      expect(container.read(currentAyahProvider), const AyahRef(3, 5));
    });

    test('a span plays only the ayahs it names', () async {
      build();
      await controller().playSpan(
        from: const AyahRef(2, 2),
        to: const AyahRef(2, 3),
      );
      await _pump();
      // Hafs 2:2 is part of Qalun 2:1; 2:3 is Qalun 2:2.
      expect(current().queue.items.map((i) => i.ayahRef), [
        const AyahRef(2, 1),
        const AyahRef(2, 3),
      ]);
    });

    test(
      'the place kept is the place in the clip, and plays on from it',
      () async {
        build();
        await controller().playAyah(const AyahRef(2, 5));
        await _pump();
        engine
          ..length(const Duration(seconds: 20))
          ..tick(const Duration(seconds: 3));
        await _pump();
        await controller().pause();
        await _pump();
        final saved = (await lastPlayedRepo.load())!;
        expect(saved.surah, 2);
        expect(saved.reciterId, 'qalon-hudhaify');
        expect(saved.position, const Duration(seconds: 3));
      },
    );

    test('next and previous go from ayah to ayah of the reading', () async {
      build();
      await controller().playFromAyah(const AyahRef(2, 2));
      await _pump();
      await controller().next();
      await _pump();
      expect(container.read(currentAyahProvider), const AyahRef(2, 3));
      await controller().previous();
      await _pump();
      expect(container.read(currentAyahProvider), const AyahRef(2, 2));
    });
  });

  test(
    'going on from the saved place seeks in the clip, not the file',
    () async {
      build();
      await lastPlayedRepo.save(
        const LastPlayed(
          reciterId: 'qalon-hudhaify',
          kind: LastPlayedKind.surah,
          // Hafs 2:6 is Qalun's 2:5.
          surah: 2,
          ayah: 6,
          positionMs: 8000,
        ),
      );
      container.invalidate(lastPlayedProvider);
      await controller().resumeLastPlayed();
      await _pump();
      expect(container.read(currentAyahProvider), const AyahRef(2, 5));
      expectClip(engine.setCalls.single, const AyahRef(2, 5));
      // The player knows the clip's length: the place is inside it.
      engine.length(const Duration(seconds: 20));
      await _pump();
      expect(engine.lastSeek, const Duration(seconds: 8));
    },
  );

  test('a timer for the end of the surah stops after its last unit', () async {
    build();
    final count = timings.ayahCount(112);
    await controller().playSurah(112);
    await _pump();
    await controller().startSleepTimer(SleepTimerSpec.endOfSurah);
    await _pump();
    for (var i = 1; i < count; i++) {
      engine.stepTo(i);
      await _pump();
    }
    expect(container.read(currentAyahProvider), AyahRef(112, count));
    // The next surah is not loaded behind it, as it is without the timer.
    expect(engine.playlist, hasLength(count));
  });

  test('a resume in the second half of a split ayah stays in it', () async {
    build(map: _map('qalon', timings));
    // Hafs 2:255 is two ayahs of Qalun's.
    await controller().playHafsAyah(2, 255);
    await _pump();
    engine.stepTo(1);
    await _pump();
    expect(current().item!.half, AyahHalf.second);
    await controller().pause();
    await _pump();
    final saved = lastPlayedRepo.value!;
    expect(saved.secondHalf, isTrue);
    await controller().stop();
    await controller().resumeLastPlayed();
    await _pump();
    expect(current().item!.ayahRef, const AyahRef(2, 255));
    expect(current().item!.half, AyahHalf.second);
  });

  group('changing the voice on the same Mushaf', () {
    test('from a Hafs voice to Qalun, in the same place', () async {
      build(reciterId: 'alafasy', qiraa: 'hafs');
      await container.read(recitationPrefsProvider.future);
      await controller().playSurah(3);
      await _pump();
      for (var i = 1; i <= 6; i++) {
        engine.stepTo(i);
        await _pump();
      }
      final before = current().item!;
      expect(before.reciter, hafs);
      final at = container.read(currentAyahProvider)!;
      await controller().changeReciter(qalon);
      await _pump();
      final after = current();
      expect(after.item!.reciter, qalon);
      // The same words are being said: the same ayah of the reading.
      expect(container.read(currentAyahProvider), at);
      expect(after.queue.items.every((i) => i.reciter == qalon), isTrue);
      // Hafs 3:1 and 3:2 are one ayah of Qalun's, and Hafs 3:4 is two.
      final items = after.queue.items;
      expect(items.any((i) => i.ayahRef == const AyahRef(3, 2)), isFalse);
      expect(
        items.where((i) => i.ayahRef == const AyahRef(3, 4)).map((i) => i.half),
        [AyahHalf.first, AyahHalf.second],
      );
      // It starts again, a place in one recording is no place in the other.
      expect(
        address(engine.setCalls.last),
        'https://cdn.mp3quran.net/audio/ali-hudhaifi/r2/003.mp3',
      );
    });

    test('from Qalun back to a Hafs voice, nothing said twice', () async {
      build(map: _map('qalon', timings));
      await controller().playFromAyah(const AyahRef(2, 252));
      await _pump();
      final before = current().queue.items;
      await controller().changeReciter(hafs);
      await _pump();
      final after = current().queue.items;
      expect(after.every((i) => i.reciter == hafs), isTrue);
      // Hafs 2:255 is two units of Qalun's, and this voice has one file of it
      // with nowhere to cut: the file is played once.
      final hafsAyahs = after.map((i) => i.ayahRef).toList();
      expect(hafsAyahs.toSet(), hasLength(hafsAyahs.length));
      expect(
        after.singleWhere((i) => i.ayahRef == const AyahRef(2, 255)).half,
        isNull,
      );
      expect(before.map((i) => i.reciter).toSet(), {qalon});
    });

    test('a voice whose file can be cut says the two halves', () async {
      build(map: _map('qalon', timings));
      await controller().playFromAyah(const AyahRef(2, 252));
      await _pump();
      final cut = RecitersCatalogue.byId('warsh-dosary')!;
      await controller().changeReciter(cut);
      await _pump();
      expect(
        current().queue.items
            .where((i) => i.ayahRef == const AyahRef(2, 255))
            .map((i) => i.half),
        [AyahHalf.first, AyahHalf.second],
      );
    });

    test('to the other voice of Qalun keeps the ayah', () async {
      build(map: _map('qalon', timings));
      await controller().playAyah(const AyahRef(2, 255));
      await _pump();
      final at = container.read(currentAyahProvider);
      await controller().changeReciter(husary);
      await _pump();
      expect(current().item!.reciter, husary);
      expect(container.read(currentAyahProvider), at);
      expect(
        address(engine.setCalls.last),
        'https://cdn.mp3quran.net/audio/mahmoud-husary/r5/002.mp3',
      );
    });
  });
}
