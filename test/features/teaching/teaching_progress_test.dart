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

  // The page of the Madinah Mushaf each of the last surahs starts on.
  int pageOf(int surah) => switch (surah) {
    >= 112 => 604,
    >= 109 => 603,
    >= 106 => 602,
    >= 103 => 601,
    >= 101 => 600,
    _ => surah * 5,
  };

  test('the plain order goes back from An-Nas, then from Al-Mursalat', () {
    final path = TeachingPath.of(TeachingOrder.backwards, pageOf);
    expect(path.first, teachingFirstSurahs);
    expect(path.rest, teachingRestSurahs);
    expect(path.all, teachingSurahs);
    expect(path.after(1), 114);
    expect(path.after(78), 77);
    expect(path.after(2), isNull);
  });

  test('by page it begins with the page of Al-Ikhlas, then Al-Kafirun', () {
    final path = TeachingPath.of(TeachingOrder.byPage, pageOf);
    expect(path.first.take(10), [
      1,
      112,
      113,
      114,
      109,
      110,
      111,
      106,
      107,
      108,
    ]);
    expect(path.first.take(13).last, 105);
    expect(path.first, hasLength(38));
    expect(path.first.toSet(), teachingFirstSurahs.toSet());
    // The rest goes back a page at a time as well.
    expect(path.rest.first, 77);
    expect(path.rest.last, 2);
    expect(path.rest.toSet(), teachingRestSurahs.toSet());
    // Each surah once, and the next of the last is none.
    expect(path.all.toSet(), hasLength(114));
    expect(path.after(1), 112);
    expect(path.after(114), 109);
    expect(path.after(2), isNull);
  });

  test('on one page the surahs keep the Mushaf order', () {
    final path = TeachingPath.of(TeachingOrder.byPage, (_) => 10);
    // Every surah on one page: the first group is simply in number order.
    expect(path.first, [
      1,
      ...[for (var s = 78; s <= 114; s++) s],
    ]);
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

  test(
    'the order chosen is kept, and an unknown one is the plain order',
    () async {
      await repository.save(
        const TeachingProgress(order: TeachingOrder.byPage),
      );
      expect((await repository.load()).order, TeachingOrder.byPage);
      await SharedPreferencesAsync().setString('teaching.order', 'gone');
      expect((await repository.load()).order, TeachingOrder.backwards);
      expect(
        const TeachingProgress(),
        isNot(const TeachingProgress(order: TeachingOrder.byPage)),
      );
    },
  );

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
