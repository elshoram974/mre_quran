import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/playlist_index_provider.dart';
import 'package:mre_quran/features/recitation/application/playlist_length_provider.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/duration_table.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';

import '../../../helpers/fake_quran_metadata_source.dart';
import '../../../helpers/memory_playlists_repository.dart';

PlaylistEntry _entry(String id, AyahRef from, AyahRef to, [String? reciter]) =>
    PlaylistEntry(id: id, from: from, to: to, reciterId: reciter);

Playlist _list(String id, List<PlaylistEntry> entries) =>
    Playlist(id: id, name: id, entries: entries, updatedAt: DateTime(2026));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('finds the playlists that hold a passage in a voice', () {
    final a = _list('a', [
      _entry('1', const AyahRef(2, 255), const AyahRef(3, 3), 'husary'),
      _entry('2', const AyahRef(2, 1), const AyahRef(2, 5), 'husary'),
    ]);
    final b = _list('b', [
      _entry('3', const AyahRef(2, 1), const AyahRef(2, 286)),
    ]);
    final index = PlaylistIndex([a, b], currentReciterId: 'alafasy');
    List<Playlist> held(String reciter, AyahRef from, AyahRef to) =>
        index.holding(reciter, from, to);
    expect(held('husary', const AyahRef(2, 1), const AyahRef(2, 286)), [a]);
    expect(held('husary', const AyahRef(3, 1), const AyahRef(3, 200)), [a]);
    expect(held('husary', const AyahRef(3, 4), const AyahRef(3, 200)), isEmpty);
    expect(held('husary', const AyahRef(4, 1), const AyahRef(4, 176)), isEmpty);
    // An entry with no voice of its own is heard in the current one.
    expect(held('alafasy', const AyahRef(2, 7), const AyahRef(2, 7)), [b]);

    // Over many surahs, only a playlist with some of each.
    expect(held('husary', const AyahRef(2, 200), const AyahRef(3, 9)), [a]);
    expect(held('husary', const AyahRef(1, 1), const AyahRef(114, 6)), isEmpty);

    bool all(Playlist p, String reciter, AyahRef from, AyahRef to) =>
        index.holdsAll(p, reciter, from, to);
    expect(
      all(b, 'alafasy', const AyahRef(2, 1), const AyahRef(2, 286)),
      isTrue,
    );
    expect(
      all(a, 'husary', const AyahRef(2, 1), const AyahRef(2, 286)),
      isFalse,
    );
    expect(
      all(a, 'husary', const AyahRef(2, 280), const AyahRef(3, 2)),
      isTrue,
    );
  });

  test('a playlist is as long as its recordings, from what ships', () async {
    final tables = {
      for (final id in ['husary', 'warsh-dosary-surah'])
        id: (await readDurationTable(RecitersCatalogue.byId(id)!))!,
    };
    final container = ProviderContainer(
      overrides: [
        recitationPlaylistsRepositoryProvider.overrideWithValue(
          MemoryPlaylistsRepository([
            _list('a', [
              _entry('1', const AyahRef(20, 5), const AyahRef(20, 8), 'husary'),
              _entry(
                '2',
                const AyahRef(112, 1),
                const AyahRef(112, 4),
                'warsh-dosary-surah',
              ),
            ]),
            _list('empty', []),
          ]),
        ),
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        currentReciterProvider.overrideWithValue(
          RecitersCatalogue.byId('husary')!,
        ),
        recitationLettersProvider.overrideWith((ref) => throw StateError('')),
        durationTableProvider.overrideWith((ref, r) => tables[r.id]),
      ],
    );
    addTearDown(container.dispose);
    await container.read(playlistsProvider.future);
    Future<PlaylistLength?> of(String id) {
      container.listen(playlistLengthProvider(id), (_, _) {});
      return container.read(playlistLengthProvider(id).future);
    }

    final length = (await of('a'))!;
    // His recording is one for the surah: from where one ayah starts to where
    // another ends in it.
    final timings = await container.read(
      surahTimingsProvider(RecitersCatalogue.byId('husary')!).future,
    );
    expect(length.estimated, isFalse);
    expect(length.entries['1'], timings.end(20, 8)! - timings.start(20, 5));
    expect(length.entries['2'], tables['warsh-dosary-surah']!.surah(112));
    expect(length.total, length.entries['1']! + length.entries['2']!);
    expect(await of('empty'), isNull);
  });
}
