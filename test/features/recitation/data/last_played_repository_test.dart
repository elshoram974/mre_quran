import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/last_played_repository.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesAsync preferences;
  late LocalLastPlayedRepository repository;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferences = SharedPreferencesAsync();
    repository = LocalLastPlayedRepository(preferences);
  });

  const record = LastPlayed(
    reciterId: 'alafasy',
    kind: LastPlayedKind.ayahRange,
    surah: 18,
    ayah: 10,
    endAyah: 20,
    positionMs: 4200,
    title: 'List',
  );

  test('a run across surahs keeps its last surah', () async {
    const span = LastPlayed(
      reciterId: 'alafasy',
      kind: LastPlayedKind.ayahRange,
      surah: 18,
      ayah: 10,
      endAyah: 3,
      endSurah: 19,
    );
    await repository.save(span);
    expect(await repository.load(), span);
  });

  test('nothing saved gives null', () async {
    expect(await repository.load(), isNull);
  });

  test('a saved record comes back whole', () async {
    await repository.save(record);
    expect(await repository.load(), record);
  });

  test('a record without the optional parts comes back', () async {
    const plain = LastPlayed(
      reciterId: 'x',
      kind: LastPlayedKind.surah,
      surah: 1,
      ayah: 0,
    );
    await repository.save(plain);
    final loaded = await repository.load();
    expect(loaded, plain);
    expect(loaded!.endAyah, isNull);
    expect(loaded.title, isNull);
  });

  test('the second part of an ayah is kept', () async {
    const half = LastPlayed(
      reciterId: 'qalon-husary',
      kind: LastPlayedKind.surah,
      surah: 2,
      ayah: 255,
      secondHalf: true,
    );
    await repository.save(half);
    expect(await repository.load(), half);
    expect((await repository.load())!.secondHalf, isTrue);
  });

  test('a playlist record comes back whole', () async {
    const playlist = LastPlayed(
      reciterId: 'alafasy',
      kind: LastPlayedKind.ayahRange,
      surah: 2,
      ayah: 3,
      title: 'Wird',
      playlistId: 'p1',
      entryId: 'e4',
    );
    await repository.save(playlist);
    expect(await repository.load(), playlist);
  });

  test('an old record without the playlist fields still loads', () async {
    await preferences.setString(
      'recitation.lastPlayed',
      '{"reciter":"a","kind":"surah","surah":2,"ayah":3,"end":null,'
          '"ms":10,"title":"T"}',
    );
    final loaded = (await repository.load())!;
    expect(loaded.playlistId, isNull);
    expect(loaded.entryId, isNull);
    expect(loaded.title, 'T');
  });

  test('an old record with an entry index loads without an entry id', () async {
    await preferences.setString(
      'recitation.lastPlayed',
      '{"reciter":"a","kind":"ayahRange","surah":2,"ayah":3,'
          '"playlist":"p1","entry":4,"title":"T"}',
    );
    final loaded = (await repository.load())!;
    expect(loaded.playlistId, 'p1');
    expect(loaded.entryId, isNull);
  });

  test('corrupt data is no record', () async {
    for (final bad in [
      'not json',
      '[1,2]',
      '{}',
      '{"reciter":"a","kind":"nope","surah":1,"ayah":1}',
      '{"reciter":"a","kind":"surah","surah":0,"ayah":1}',
      '{"reciter":"a","kind":"surah","surah":115,"ayah":1}',
      '{"reciter":"a","kind":"surah","surah":1,"ayah":-1}',
      '{"reciter":"a","kind":"surah","surah":1,"ayah":1,"ms":"x"}',
      '{"reciter":"a","kind":"surah","surah":1,"ayah":1,"ms":-3}',
      '{"reciter":"","kind":"surah","surah":1,"ayah":1}',
      '{"reciter":"a","kind":"surah","surah":1,"ayah":1,"playlist":3}',
      '{"reciter":"a","kind":"surah","surah":1,"ayah":1,"entry":-1}',
      '{"reciter":"a","kind":"surah","surah":1,"ayah":1,"entry":""}',
      '{"reciter":"a","kind":"surah","surah":1,"ayah":1,"entry":true}',
    ]) {
      await preferences.setString('recitation.lastPlayed', bad);
      expect(await repository.load(), isNull, reason: bad);
    }
  });

  test('a key holding another type is no record', () async {
    await preferences.setInt('recitation.lastPlayed', 7);
    expect(await repository.load(), isNull);
  });
}
