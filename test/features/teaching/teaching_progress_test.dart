import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/teaching/application/teaching_providers.dart';
import 'package:mre_quran/features/teaching/data/teaching_repository.dart';
import 'package:mre_quran/features/teaching/domain/teaching.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late LocalTeachingRepository repository;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    repository = LocalTeachingRepository(SharedPreferencesAsync());
  });

  test('the lessons go from Al-Fatiha to An-Nas back to An-Naba', () {
    expect(teachingFirstSurahs, hasLength(38));
    expect(teachingFirstSurahs.take(3), [1, 114, 113]);
    expect(teachingFirstSurahs.last, 78);
  });

  test('then the rest of the Quran, back from Al-Mursalat to Al-Baqara', () {
    expect(teachingRestSurahs, hasLength(76));
    expect(teachingRestSurahs.first, 77);
    expect(teachingRestSurahs.last, 2);
  });

  test('every surah can be learnt, once, the first ones first', () {
    expect(teachingSurahs, hasLength(114));
    expect(teachingSurahs.toSet(), {for (var n = 1; n <= 114; n++) n});
    expect(teachingSurahs.take(38), teachingFirstSurahs);
    expect(teachingSurahs.skip(38), teachingRestSurahs);
  });

  test('every teacher has a recitation in the catalogue', () {
    for (final teacher in Teacher.values) {
      final reciter = RecitersCatalogue.byId(teacher.reciterId);
      expect(reciter?.qiraaId, 'hafs', reason: teacher.name);
    }
  });

  test('nothing saved gives the defaults', () async {
    expect(await repository.load(), const TeachingProgress());
  });

  test('what is saved comes back', () async {
    const progress = TeachingProgress(
      memorised: {1, 112},
      teacher: Teacher.withPause,
      repeat: 10,
    );
    await repository.save(progress);
    expect(await repository.load(), progress);
  });

  test('values the lessons do not offer are dropped', () async {
    final preferences = SharedPreferencesAsync();
    await preferences.setStringList('teaching.memorised', [
      '0',
      'x',
      '114',
      '115',
    ]);
    await preferences.setString('teaching.teacher', 'gone');
    await preferences.setInt('teaching.repeat', 7);
    expect(await repository.load(), const TeachingProgress(memorised: {114}));
  });

  test(
    'a surah of the whole Quran is kept, one that is not is dropped',
    () async {
      final preferences = SharedPreferencesAsync();
      await preferences.setStringList('teaching.memorised', ['2', '67', '114']);
      await preferences.setString('teaching.place', '2:255');
      final progress = await repository.load();
      expect(progress.memorised, {2, 67, 114});
      expect(progress.place, (surah: 2, ayah: 255));
      await preferences.setString('teaching.place', '115:1');
      expect((await repository.load()).place, isNull);
    },
  );

  test('a surah is marked memorised and unmarked', () async {
    final container = ProviderContainer(
      overrides: [teachingRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(teachingProvider.notifier);
    await controller.setMemorised(112, memorised: true);
    await controller.setMemorised(113, memorised: true);
    expect((await repository.load()).memorised, {112, 113});
    await controller.setMemorised(112, memorised: false);
    expect((await repository.load()).memorised, {113});
    expect(container.read(teachingProvider).value?.memorised, {113});
  });
}
