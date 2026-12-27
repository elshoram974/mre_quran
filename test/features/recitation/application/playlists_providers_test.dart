import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/playlist_memory_provider.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';

import '../../../helpers/memory_playlist_memory_repository.dart';
import '../../../helpers/memory_playlists_repository.dart';

void main() {
  late MemoryPlaylistsRepository repo;
  late DateTime now;
  late ProviderContainer container;

  ProviderContainer make([List<Playlist> initial = const <Playlist>[]]) {
    repo = MemoryPlaylistsRepository(initial);
    var n = 0;
    final c = ProviderContainer(
      overrides: [
        playlistMemoryRepositoryProvider.overrideWithValue(
          MemoryPlaylistMemoryRepository(),
        ),
        recitationPlaylistsRepositoryProvider.overrideWithValue(repo),
        playlistsClockProvider.overrideWithValue(() => now),
        playlistIdsProvider.overrideWithValue(() => 'id${n++}'),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  PlaylistsNotifier notifier() => container.read(playlistsProvider.notifier);
  List<Playlist> current() => container.read(playlistsProvider).requireValue;

  setUp(() {
    now = DateTime.utc(2026, 1, 1);
    container = make();
  });

  void tick() => now = now.add(const Duration(minutes: 1));

  Future<Playlist> withEntries(int count) async {
    await container.read(playlistsProvider.future);
    final p = await notifier().create('L');
    for (var i = 1; i <= count; i++) {
      await notifier().addEntry(p.id, from: AyahRef(1, i), to: AyahRef(1, i));
    }
    return p;
  }

  List<int> order(String id) =>
      notifier().byId(id)!.entries.map((e) => e.from.ayah).toList();

  group('create', () {
    test('trims, stamps, saves', () async {
      await container.read(playlistsProvider.future);
      final p = await notifier().create('  Friday  ');
      expect(p.name, 'Friday');
      expect(p.updatedAt, now);
      expect(current(), <Playlist>[p]);
      expect(repo.value, <Playlist>[p]);
    });

    test('empty name throws', () async {
      await container.read(playlistsProvider.future);
      await expectLater(notifier().create('   '), throwsArgumentError);
      expect(current(), isEmpty);
    });

    test('cut at the name limit', () async {
      final p = await notifier().create('x' * 90);
      expect(p.name, hasLength(playlistNameMaxLength));
    });

    test('limit of playlists', () async {
      container = make(<Playlist>[
        for (var i = 0; i < playlistsMax; i++)
          Playlist(id: 'old$i', name: 'n', updatedAt: now),
      ]);
      await expectLater(
        notifier().create('one more'),
        throwsA(isA<PlaylistLimitException>()),
      );
      expect(current(), hasLength(playlistsMax));
    });

    test('ids never collide with loaded ones', () async {
      container = make(<Playlist>[
        Playlist(id: 'id0', name: 'n', updatedAt: now),
      ]);
      final p = await notifier().create('b');
      expect(p.id, 'id1');
    });

    test('two quick creates keep both', () async {
      await container.read(playlistsProvider.future);
      await Future.wait([notifier().create('a'), notifier().create('b')]);
      expect(current().map((p) => p.name), <String>['a', 'b']);
      expect(repo.value.map((p) => p.name), <String>['a', 'b']);
    });
  });

  group('rename and delete', () {
    test('rename updates name and stamp, saves', () async {
      final p = await withEntries(0);
      tick();
      await notifier().rename(p.id, ' New ');
      expect(notifier().byId(p.id)!.name, 'New');
      expect(notifier().byId(p.id)!.updatedAt, now);
      expect(repo.value.single.name, 'New');
    });

    test('rename to empty throws, unknown id is a no-op', () async {
      final p = await withEntries(0);
      await expectLater(notifier().rename(p.id, ' '), throwsArgumentError);
      final saves = repo.saves.length;
      await notifier().rename('nope', 'x');
      expect(repo.saves, hasLength(saves));
    });

    test('delete removes and saves; unknown is a no-op', () async {
      final p = await withEntries(0);
      await notifier().delete('nope');
      expect(current(), hasLength(1));
      await notifier().delete(p.id);
      expect(current(), isEmpty);
      expect(repo.value, isEmpty);
      expect(notifier().byId(p.id), isNull);
    });
  });

  group('entries', () {
    test('addEntry normalises, stamps, saves', () async {
      final p = await withEntries(0);
      tick();
      final e = await notifier().addEntry(
        p.id,
        from: const AyahRef(3, 2),
        to: const AyahRef(2, 255),
        reciterId: 'r',
      );
      expect(e.from, const AyahRef(2, 255));
      expect(e.to, const AyahRef(3, 2));
      expect(e.reciterId, 'r');
      expect(notifier().byId(p.id)!.updatedAt, now);
      expect(repo.value.single.entries, <PlaylistEntry>[e]);
    });

    test('addEntry to an unknown playlist throws', () async {
      await container.read(playlistsProvider.future);
      await expectLater(
        notifier().addEntry(
          'nope',
          from: const AyahRef(1, 1),
          to: const AyahRef(1, 1),
        ),
        throwsArgumentError,
      );
    });

    test('two quick adds keep both, with different ids', () async {
      final p = await withEntries(0);
      final r = await Future.wait([
        notifier().addEntry(
          p.id,
          from: const AyahRef(1, 1),
          to: const AyahRef(1, 2),
        ),
        notifier().addEntry(
          p.id,
          from: const AyahRef(2, 1),
          to: const AyahRef(2, 2),
        ),
      ]);
      expect(r[0].id, isNot(r[1].id));
      expect(order(p.id), <int>[1, 1]);
      expect(repo.value.single.entries, hasLength(2));
    });

    test('addEntries adds in order, all or none at the limit', () async {
      final p = await withEntries(0);
      final run = (
        from: const AyahRef(1, 1),
        to: const AyahRef(1, 1),
        reciterId: null,
      );
      final added = await notifier().addEntries(p.id, [run, run]);
      expect(added, hasLength(2));
      expect(await notifier().addEntries(p.id, []), isEmpty);
      await expectLater(
        notifier().addEntries(p.id, [
          for (var i = 0; i < playlistEntriesMax; i++) run,
        ]),
        throwsA(isA<PlaylistLimitException>()),
      );
      expect(notifier().byId(p.id)!.entries, hasLength(2));
    });

    test('removeEntry', () async {
      final p = await withEntries(3);
      final id = notifier().byId(p.id)!.entries[1].id;
      await notifier().removeEntry(p.id, id);
      expect(order(p.id), <int>[1, 3]);
      final saves = repo.saves.length;
      await notifier().removeEntry(p.id, 'nope');
      await notifier().removeEntry('nope', id);
      expect(repo.saves, hasLength(saves));
    });

    test('setEntryReciter sets and clears', () async {
      final p = await withEntries(1);
      final id = notifier().byId(p.id)!.entries.single.id;
      await notifier().setEntryReciter(p.id, id, 'abc');
      expect(notifier().byId(p.id)!.entries.single.reciterId, 'abc');
      await notifier().setEntryReciter(p.id, id, null);
      expect(notifier().byId(p.id)!.entries.single.reciterId, isNull);
      final saves = repo.saves.length;
      await notifier().setEntryReciter(p.id, 'nope', 'x');
      expect(repo.saves, hasLength(saves));
    });
  });

  group('moveEntry (ReorderableListView semantics)', () {
    test('down: newIndex is the slot before the move', () async {
      final p = await withEntries(4);
      await notifier().moveEntry(p.id, 0, 3);
      expect(order(p.id), <int>[2, 3, 1, 4]);
    });

    test('to the very end', () async {
      final p = await withEntries(4);
      await notifier().moveEntry(p.id, 0, 4);
      expect(order(p.id), <int>[2, 3, 4, 1]);
    });

    test('up', () async {
      final p = await withEntries(4);
      await notifier().moveEntry(p.id, 3, 1);
      expect(order(p.id), <int>[1, 4, 2, 3]);
    });

    test('same place and next slot are no-ops that do not save', () async {
      final p = await withEntries(3);
      final saves = repo.saves.length;
      await notifier().moveEntry(p.id, 1, 1);
      await notifier().moveEntry(p.id, 1, 2);
      expect(order(p.id), <int>[1, 2, 3]);
      expect(repo.saves, hasLength(saves));
    });

    test('out of range: bad old is ignored, big new is clamped', () async {
      final p = await withEntries(3);
      await notifier().moveEntry(p.id, -1, 0);
      await notifier().moveEntry(p.id, 3, 0);
      expect(order(p.id), <int>[1, 2, 3]);
      await notifier().moveEntry(p.id, 0, 99);
      expect(order(p.id), <int>[2, 3, 1]);
      await notifier().moveEntry(p.id, 2, -5);
      expect(order(p.id), <int>[1, 2, 3]);
    });

    test('unknown playlist and a single entry are no-ops', () async {
      final p = await withEntries(1);
      await notifier().moveEntry(p.id, 0, 1);
      await notifier().moveEntry('nope', 0, 1);
      expect(order(p.id), <int>[1]);
    });
  });

  group('limits of entries', () {
    test('a full playlist refuses one more', () async {
      final p = await withEntries(0);
      final run = (
        from: const AyahRef(1, 1),
        to: const AyahRef(1, 1),
        reciterId: null,
      );
      await notifier().addEntries(p.id, [
        for (var i = 0; i < playlistEntriesMax; i++) run,
      ]);
      await expectLater(
        notifier().addEntry(
          p.id,
          from: const AyahRef(1, 1),
          to: const AyahRef(1, 1),
        ),
        throwsA(isA<PlaylistLimitException>()),
      );
      expect(notifier().byId(p.id)!.entries, hasLength(playlistEntriesMax));
    });
  });

  group('selectors', () {
    test(
      'playlistsByRecent: latest change first, ties by later made',
      () async {
        await container.read(playlistsProvider.future);
        final a = await notifier().create('a');
        final b = await notifier().create('b');
        expect(
          container.read(playlistsByRecentProvider).map((p) => p.id),
          <String>[b.id, a.id],
        );
        tick();
        await notifier().rename(a.id, 'a2');
        expect(
          container.read(playlistsByRecentProvider).map((p) => p.id),
          <String>[a.id, b.id],
        );
        // The saved order is untouched.
        expect(current().map((p) => p.id), <String>[a.id, b.id]);
      },
    );

    test('playlistProvider selects one, null when unknown', () async {
      final p = await withEntries(0);
      expect(container.read(playlistProvider(p.id))!.name, 'L');
      expect(container.read(playlistProvider('nope')), isNull);
      await notifier().delete(p.id);
      expect(container.read(playlistProvider(p.id)), isNull);
    });

    test('loads what the repository holds', () async {
      container = make(<Playlist>[
        Playlist(id: 'x', name: 'n', updatedAt: now),
      ]);
      expect((await container.read(playlistsProvider.future)).single.id, 'x');
      expect(() => current().add(current().first), throwsUnsupportedError);
    });
  });

  group('insertEntry', () {
    test('keeps the id, clamps, one save and one stamp', () async {
      final p = await withEntries(3);
      final removed = notifier().byId(p.id)!.entries[1];
      await notifier().removeEntry(p.id, removed.id);
      tick();
      final saves = repo.saves.length;
      await notifier().insertEntry(p.id, 1, removed);
      expect(order(p.id), <int>[1, 2, 3]);
      expect(notifier().byId(p.id)!.entries[1].id, removed.id);
      expect(repo.saves, hasLength(saves + 1));
      expect(notifier().byId(p.id)!.updatedAt, now);
      final extra = PlaylistEntry(
        id: 'z',
        from: const AyahRef(5, 1),
        to: const AyahRef(5, 1),
      );
      await notifier().insertEntry(p.id, 99, extra);
      await notifier()
          .insertEntry(
            p.id,
            -4,
            extra.copyWith(from: const AyahRef(6, 1), to: const AyahRef(6, 1)),
          )
          .then((_) {}, onError: (_) {});
      expect(notifier().byId(p.id)!.entries.last.id, 'z');
    });

    test('negative index goes first', () async {
      final p = await withEntries(2);
      await notifier().insertEntry(
        p.id,
        -4,
        PlaylistEntry(
          id: 'n',
          from: const AyahRef(9, 1),
          to: const AyahRef(9, 1),
        ),
      );
      expect(notifier().byId(p.id)!.entries.first.id, 'n');
    });

    test('duplicate id, unknown playlist and the limit throw', () async {
      final p = await withEntries(1);
      final e = notifier().byId(p.id)!.entries.single;
      await expectLater(
        notifier().insertEntry(p.id, 0, e),
        throwsArgumentError,
      );
      await expectLater(
        notifier().insertEntry('nope', 0, e),
        throwsArgumentError,
      );
      final run = (
        from: const AyahRef(1, 1),
        to: const AyahRef(1, 1),
        reciterId: null,
      );
      await notifier().addEntries(p.id, [
        for (var i = 1; i < playlistEntriesMax; i++) run,
      ]);
      await expectLater(
        notifier().insertEntry(
          p.id,
          0,
          PlaylistEntry(
            id: 'new',
            from: const AyahRef(1, 1),
            to: const AyahRef(1, 1),
          ),
        ),
        throwsA(isA<PlaylistLimitException>()),
      );
    });
  });

  group('failed save', () {
    test('rolls the state back and rethrows', () async {
      final p = await withEntries(1);
      final before = current();
      repo.failures = 1;
      await expectLater(notifier().rename(p.id, 'X'), throwsStateError);
      expect(current(), before);
      expect(repo.value.single.name, 'L');
      // Works again after.
      await notifier().rename(p.id, 'Y');
      expect(current().single.name, 'Y');
      expect(repo.value.single.name, 'Y');
    });

    test('a failed create is not shown', () async {
      await container.read(playlistsProvider.future);
      repo.failures = 1;
      await expectLater(notifier().create('a'), throwsStateError);
      expect(current(), isEmpty);
    });
  });

  group('nextDefaultName', () {
    test('first free number', () async {
      await container.read(playlistsProvider.future);
      expect(notifier().nextDefaultName('List'), 'List 1');
      await notifier().create('List 1');
      await notifier().create('List 3');
      expect(notifier().nextDefaultName('List'), 'List 2');
      await notifier().create('List 2');
      expect(notifier().nextDefaultName('List'), 'List 4');
      expect(notifier().nextDefaultName('Other'), 'Other 1');
    });
  });

  test('default ids are unique even with a frozen clock', () {
    final c = ProviderContainer(
      overrides: [playlistsClockProvider.overrideWithValue(() => now)],
    );
    addTearDown(c.dispose);
    final next = c.read(playlistIdsProvider);
    expect({for (var i = 0; i < 1000; i++) next()}, hasLength(1000));
  });
}
