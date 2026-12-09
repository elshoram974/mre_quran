import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/data/playlists_repository.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesAsync preferences;
  late LocalPlaylistsRepository repository;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferences = SharedPreferencesAsync();
    repository = LocalPlaylistsRepository(preferences);
  });

  final sample = Playlist(
    id: 'p1',
    name: 'Friday',
    updatedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
    entries: <PlaylistEntry>[
      PlaylistEntry(
        id: 'e1',
        from: const AyahRef(18, 1),
        to: const AyahRef(18, 10),
        reciterId: 'alafasy',
      ),
      PlaylistEntry(
        id: 'e2',
        from: const AyahRef(2, 285),
        to: const AyahRef(3, 2),
      ),
    ],
  );

  Future<List<Playlist>> loadRaw(Object? raw) async {
    await preferences.setString('recitation.playlists', jsonEncode(raw));
    return repository.load();
  }

  test('nothing saved gives an empty list', () async {
    expect(await repository.load(), isEmpty);
  });

  test('round trip keeps everything and the order', () async {
    final second = Playlist(
      id: 'p2',
      name: 'Two',
      updatedAt: DateTime.fromMillisecondsSinceEpoch(5),
    );
    await repository.save(<Playlist>[sample, second]);
    expect(await repository.load(), <Playlist>[sample, second]);
  });

  test('stored under one string key with a version', () async {
    await repository.save(<Playlist>[sample]);
    final raw = await preferences.getString('recitation.playlists');
    expect((jsonDecode(raw!) as Map)['v'], LocalPlaylistsRepository.version);
  });

  test('garbage text gives an empty list', () async {
    await preferences.setString('recitation.playlists', '{not json');
    expect(await repository.load(), isEmpty);
    expect(LocalPlaylistsRepository.decode('[]'), isEmpty);
    expect(LocalPlaylistsRepository.decode('{"playlists": 3}'), isEmpty);
  });

  test('a key of another type gives an empty list', () async {
    await preferences.setInt('recitation.playlists', 4);
    expect(await repository.load(), isEmpty);
  });

  test('drops unreadable playlists and entries, keeps the rest', () async {
    final loaded = await loadRaw(<String, Object?>{
      'v': 1,
      'playlists': <Object?>[
        'junk',
        <String, Object?>{'name': 'no id'},
        <String, Object?>{'id': 'x', 'name': '   '},
        <String, Object?>{'id': 'dup', 'name': 'first', 'ms': 'bad'},
        <String, Object?>{'id': 'dup', 'name': 'second'},
        <String, Object?>{
          'id': 'ok',
          'name': ' Good ',
          'ms': 10,
          'entries': <Object?>[
            7,
            <String, Object?>{'id': 'a', 'fs': 0, 'fa': 1, 'ts': 1, 'ta': 1},
            <String, Object?>{'id': 'b', 'fs': 1, 'fa': 0, 'ts': 1, 'ta': 1},
            <String, Object?>{'id': 'c', 'fs': 115, 'fa': 1, 'ts': 1, 'ta': 1},
            <String, Object?>{'fs': 1, 'fa': 1, 'ts': 1, 'ta': 1},
            <String, Object?>{'id': 'd', 'fs': '1', 'fa': 1, 'ts': 1, 'ta': 1},
            <String, Object?>{
              'id': 'big',
              'fs': 1,
              'fa': 287,
              'ts': 1,
              'ta': 1,
            },
            <String, Object?>{
              'id': 'good',
              'fs': 3,
              'fa': 5,
              'ts': 2,
              'ta': 1,
              'reciter': 'unknown-reciter',
            },
            <String, Object?>{'id': 'good', 'fs': 1, 'fa': 1, 'ts': 1, 'ta': 1},
            <String, Object?>{
              'id': 'blank',
              'fs': 1,
              'fa': 1,
              'ts': 1,
              'ta': 2,
              'reciter': '',
            },
          ],
        },
      ],
    });
    expect(loaded.map((p) => p.id), <String>['dup', 'ok']);
    expect(loaded.first.name, 'first');
    expect(loaded.first.updatedAt.millisecondsSinceEpoch, 0);
    final ok = loaded.last;
    expect(ok.name, 'Good');
    expect(ok.entries.map((e) => e.id), <String>['good', 'blank']);
    // Reversed range is put in order; unknown reciter id is kept.
    expect(ok.entries.first.from, const AyahRef(2, 1));
    expect(ok.entries.first.to, const AyahRef(3, 5));
    expect(ok.entries.first.reciterId, 'unknown-reciter');
    expect(ok.entries.last.reciterId, isNull);
  });

  test('a playlist without entries still loads', () async {
    final loaded = await loadRaw(<String, Object?>{
      'playlists': <Object?>[
        <String, Object?>{'id': 'p', 'name': 'n', 'entries': 'bad'},
      ],
    });
    expect(loaded.single.entries, isEmpty);
  });

  test('past the limits is cut, a long name is cut', () async {
    final loaded = await loadRaw(<String, Object?>{
      'playlists': <Object?>[
        for (var i = 0; i < playlistsMax + 5; i++)
          <String, Object?>{
            'id': 'p$i',
            'name': 'n' * 100,
            'entries': <Object?>[
              if (i == 0)
                for (var j = 0; j < playlistEntriesMax + 5; j++)
                  <String, Object?>{
                    'id': 'e$j',
                    'fs': 1,
                    'fa': 1,
                    'ts': 1,
                    'ta': 1,
                  },
            ],
          },
      ],
    });
    expect(loaded, hasLength(playlistsMax));
    expect(loaded.first.entries, hasLength(playlistEntriesMax));
    expect(loaded.first.name, hasLength(playlistNameMaxLength));
  });

  test('ids stay the same across save and load', () async {
    await repository.save(<Playlist>[sample]);
    final loaded = await repository.load();
    await repository.save(loaded);
    final again = await repository.load();
    expect(again.single.id, 'p1');
    expect(again.single.entries.map((e) => e.id), <String>['e1', 'e2']);
  });
}
