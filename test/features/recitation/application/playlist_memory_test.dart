import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/last_played_provider.dart';
import 'package:mre_quran/features/recitation/application/playlist_memory_provider.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/playlist_memory_repository.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:mre_quran/features/recitation/domain/playlist_memory.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';

import '../../../helpers/fake_ayah_audio_store.dart';
import '../../../helpers/fake_quran_metadata_source.dart';
import '../../../helpers/fake_recitation_engine.dart';
import '../../../helpers/memory_last_played_repository.dart';
import '../../../helpers/memory_playlist_memory_repository.dart';
import '../../../helpers/memory_playlists_repository.dart';
import '../../../helpers/memory_recitation_prefs_repository.dart';
import '../../../helpers/fake_istiadha_store.dart';

Future<void> _pump() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Playlist _list(String id, List<(AyahRef, AyahRef)> spans) => Playlist(
  id: id,
  name: 'قائمة $id',
  entries: [
    for (final (i, span) in spans.indexed)
      PlaylistEntry(id: '$id-e$i', from: span.$1, to: span.$2),
  ],
  updatedAt: DateTime(2026),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeRecitationEngine engine;
  late ProviderContainer container;
  late MemoryPlaylistMemoryRepository memories;

  /// Where the fake player is in its own list.
  var at = 0;

  setUp(() {
    engine = FakeRecitationEngine();
    memories = MemoryPlaylistMemoryRepository();
    at = 0;
    container = ProviderContainer(
      overrides: [
        recitationEngineProvider.overrideWithValue(engine),
        istiadhaStoreProvider.overrideWithValue(FakeIstiadhaStore()),
        durationTableProvider.overrideWith((ref, _) => null),
        ayahAudioStoreProvider.overrideWithValue(FakeAyahAudioStore()),
        recitationHandlerProvider.overrideWith(
          (ref) async => RecitationHandler(),
        ),
        recitationLabelsProvider.overrideWith(
          (ref) => RecitationLabels(
            languageCode: 'ar',
            surahName: (s) => 'س$s',
            formatNumber: (n) => formatDigits(n, arabic: true),
          ),
        ),
        recitationPrefsRepositoryProvider.overrideWithValue(
          MemoryRecitationPrefsRepository(),
        ),
        lastPlayedRepositoryProvider.overrideWithValue(
          MemoryLastPlayedRepository(null),
        ),
        playlistMemoryRepositoryProvider.overrideWithValue(memories),
        recitationPlaylistsRepositoryProvider.overrideWithValue(
          MemoryPlaylistsRepository([
            _list('a', const [
              (AyahRef(2, 255), AyahRef(2, 256)),
              (AyahRef(3, 5), AyahRef(3, 6)),
            ]),
            _list('b', const [(AyahRef(18, 5), AyahRef(18, 7))]),
          ]),
        ),
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        printedEditionProvider.overrideWithValue(MushafEditions.hafs),
        clipMapProvider.overrideWith((ref) => ClipMap.identity),
      ],
    );
    addTearDown(container.dispose);
    container.listen(recitationControllerProvider, (_, _) {});
  });

  RecitationController controller() =>
      container.read(recitationControllerProvider.notifier);
  RecitationState current() => container.read(recitationControllerProvider);

  /// Plays every recording to its end until [count] ayahs were heard, the
  /// isti'adha between passages apart.
  Future<List<(int, int)>> hear(int count) async {
    final heard = <(int, int)>[];
    while (heard.length < count) {
      final item = current().item;
      if (item == null) break;
      if (!current().istiadhaPlaying) heard.add((item.surah, item.ayah));
      if (at + 1 < engine.playlist.length) {
        engine.stepTo(++at);
      } else {
        engine.finish();
        at = 0;
      }
      await _pump();
    }
    return heard;
  }

  const lap = [(2, 255), (2, 256), (3, 5), (3, 6)];

  group('a playlist without end', () {
    test('goes round again and again', () async {
      await controller().playPlaylist('a', repeat: 0);
      await _pump();
      expect(await hear(14), [...lap, ...lap, ...lap, (2, 255), (2, 256)]);
    });

    test(
      'chosen while the last recording plays, it still goes round',
      () async {
        await controller().playPlaylist('a');
        await _pump();
        await hear(3);
        expect(current().item!.ayah, 6);
        await controller().setQueueRepeat(0);
        await _pump();
        expect((await hear(6)).skip(1), [...lap, (2, 255)]);
      },
    );

    test('is remembered: played again, from an entry, or resumed', () async {
      await controller().playPlaylist('a');
      await _pump();
      await controller().setQueueRepeat(0);
      await controller().stop();
      await _pump();

      await controller().playPlaylist('a');
      await _pump();
      expect(current().repeatQueue, 0);

      await controller().playPlaylistEntry('a', 'a-e1');
      await _pump();
      expect(current().repeatQueue, 0);
      expect(current().item!.surah, 3);

      await controller().stop();
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().repeatQueue, 0);

      // It is that playlist's own.
      await controller().playPlaylist('b');
      await _pump();
      expect(current().repeatQueue, 1);
    });

    test('stays after the reciter is changed', () async {
      await controller().playPlaylist('a', repeat: 0);
      await _pump();
      await controller().changeReciter(RecitersCatalogue.byId('husary')!);
      await _pump();
      expect(current().repeatQueue, 0);
      expect((await hear(6)).length, 6);
      expect(current().isActive, isTrue);
    });
  });

  group('the place in a playlist', () {
    LastPlayed? place(String id) => container.read(playlistPlaceProvider(id));

    test('each playlist keeps its own, and goes on from it', () async {
      await controller().playPlaylist('a', startEntry: 1);
      await _pump();
      engine.length(const Duration(seconds: 30));
      engine.tick(const Duration(seconds: 12));
      // Another one takes over without a pause.
      await controller().playPlaylist('b');
      await _pump();
      await controller().next();
      await _pump();
      expect(place('a')!.ayahRef, const AyahRef(3, 5));
      expect(place('a')!.positionMs, 12000);
      expect(place('b')!.ayahRef, const AyahRef(18, 6));

      await controller().togglePlaylist('a');
      await _pump();
      expect(current().queue.playlistId, 'a');
      expect(current().item!.ayahRef, const AyahRef(3, 5));
      engine.length(const Duration(seconds: 30));
      await _pump();
      expect(engine.lastSeek, const Duration(seconds: 12));
      expect(memories.value.keys, unorderedEquals(['a', 'b']));
    });

    test('the button plays, pauses and goes on', () async {
      await controller().togglePlaylist('a');
      await _pump();
      expect(current().status, RecitationStatus.playing);
      await controller().togglePlaylist('a');
      await _pump();
      expect(current().status, RecitationStatus.paused);
      final loads = engine.setCalls.length;
      await controller().togglePlaylist('a');
      await _pump();
      expect(current().status, RecitationStatus.playing);
      expect(engine.setCalls.length, loads);
    });

    test('heard to its end, it starts over', () async {
      await controller().playPlaylist('a');
      await _pump();
      await hear(4);
      expect(current().isActive, isFalse);
      expect(place('a'), isNull);
      await controller().resumePlaylist('a');
      await _pump();
      expect(current().item!.ayahRef, const AyahRef(2, 255));
    });

    test('a passage taken away starts the playlist over', () async {
      await controller().playPlaylist('a', startEntry: 1);
      await _pump();
      await controller().stop();
      expect(place('a'), isNotNull);
      await container.read(playlistsProvider.notifier).removeEntry('a', 'a-e1');
      expect(place('a'), isNull);
      await controller().resumePlaylist('a');
      await _pump();
      expect(current().item!.ayahRef, const AyahRef(2, 255));
    });

    test('a deleted playlist is forgotten', () async {
      await controller().playPlaylist('b');
      await _pump();
      await controller().next();
      await _pump();
      expect(memories.value, contains('b'));
      await controller().stop();
      await container.read(playlistsProvider.notifier).delete('b');
      expect(memories.value, isNot(contains('b')));
    });

    test('deleted while it plays, it is not remembered again', () async {
      await controller().playPlaylist('b');
      await _pump();
      await controller().next();
      await _pump();
      await container.read(playlistsProvider.notifier).delete('b');
      await controller().setQueueRepeat(RecitationState.repeatForever);
      await controller().next();
      await controller().stop();
      await _pump();
      expect(memories.value, isNot(contains('b')));
    });

    test('another voice goes on from the ayah, not the time', () async {
      await controller().playPlaylist('a', startEntry: 1);
      await _pump();
      engine.length(const Duration(seconds: 30));
      engine.tick(const Duration(seconds: 12));
      await controller().stop();
      await container
          .read(recitationPrefsProvider.notifier)
          .setReciter(RecitersCatalogue.byId('husary')!);
      engine.lastSeek = null;
      await controller().resumePlaylist('a');
      await _pump();
      engine.length(const Duration(seconds: 30));
      await _pump();
      expect(current().item!.reciter.id, 'husary');
      expect(current().item!.ayahRef, const AyahRef(3, 5));
      expect(engine.lastSeek, isNull);
    });
  });

  test('a memory is read back, and what is damaged is dropped', () {
    const memory = PlaylistMemory(
      repeat: 0,
      shuffle: true,
      place: LastPlayed(
        reciterId: 'alafasy',
        kind: LastPlayedKind.ayahRange,
        surah: 2,
        ayah: 5,
        playlistId: 'a',
        entryId: 'e',
        positionMs: 9,
      ),
    );
    final raw = LocalPlaylistMemoryRepository.encode({'a': memory});
    expect(LocalPlaylistMemoryRepository.decode(raw), {'a': memory});
    expect(LocalPlaylistMemoryRepository.decode('nonsense'), isEmpty);
    expect(LocalPlaylistMemoryRepository.decode('[1]'), isEmpty);
    expect(
      LocalPlaylistMemoryRepository.decode(
        '{"a":{"repeat":-4,"place":7},"b":3}',
      ),
      {'a': const PlaylistMemory()},
    );
  });
}
