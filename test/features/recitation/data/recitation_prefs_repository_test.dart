import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/recitation_prefs_repository.dart';
import 'package:mre_quran/features/recitation/domain/recitation_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesAsync preferences;
  late LocalRecitationPrefsRepository repository;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferences = SharedPreferencesAsync();
    repository = LocalRecitationPrefsRepository(preferences);
  });

  test('a fresh install gets the defaults', () async {
    final RecitationPrefs prefs = await repository.load();
    expect(prefs, const RecitationPrefs());
    expect(prefs.qiraaOverride, isNull);
    expect(prefs.storageCapBytes, 1024 * 1024 * 1024);
    expect(prefs.allowCellular, isFalse);
    expect(prefs.cellularAsked, isFalse);
    expect(prefs.autoNextSurah, isTrue);
    expect(prefs.speed, 1.0);
    expect(prefs.repeat, 1);
    expect(prefs.continueToEnd, isTrue);
    expect(prefs.favouriteSheikhs, isEmpty);
    expect(prefs.skipSeconds, 10);
    expect(prefs.stepBySurah, isFalse);
  });

  test('every choice survives a round trip', () async {
    const RecitationPrefs saved = RecitationPrefs(
      qiraaOverride: 'warsh',
      lastReciterByQiraa: <String, String>{'hafs': 'a', 'warsh': 'b'},
      storageCapBytes: 0,
      allowCellular: true,
      cellularAsked: true,
      autoNextSurah: false,
      speed: 1.5,
      repeat: 3,
      continueToEnd: false,
      favouriteSheikhs: <String>['sudais', 'muaiqly'],
      skipSeconds: 30,
      stepBySurah: true,
    );
    await repository.save(saved);
    expect(await repository.load(), saved);
  });

  test('the favourite sheikhs keep their order, which is part of the '
      'choice', () async {
    const RecitationPrefs saved = RecitationPrefs(
      favouriteSheikhs: <String>['b', 'a'],
    );
    await repository.save(saved);
    expect((await repository.load()).favouriteSheikhs, ['b', 'a']);
    expect(
      saved,
      isNot(equals(saved.copyWith(favouriteSheikhs: const ['a', 'b']))),
    );
  });

  test('clearing the override removes it', () async {
    final RecitationPrefs set = const RecitationPrefs().copyWith(
      qiraaOverride: 'warsh',
    );
    await repository.save(set);
    expect((await repository.load()).qiraaOverride, 'warsh');
    await repository.save(set.copyWith(clearQiraaOverride: true));
    expect((await repository.load()).qiraaOverride, isNull);
  });

  test('corrupt reciter JSON falls back to empty', () async {
    await preferences.setString('recitation.lastReciterByQiraa', '{oops');
    expect((await repository.load()).lastReciterByQiraa, isEmpty);
    await preferences.setString('recitation.lastReciterByQiraa', '[1,2]');
    expect((await repository.load()).lastReciterByQiraa, isEmpty);
    await preferences.setString(
      'recitation.lastReciterByQiraa',
      '{"hafs":"a","bad":3}',
    );
    expect((await repository.load()).lastReciterByQiraa, {'hafs': 'a'});
  });

  test('out-of-range stored numbers fall back to defaults', () async {
    await preferences.setInt('recitation.storageCapBytes', -5);
    await preferences.setDouble('recitation.speed', 9.0);
    await preferences.setInt('recitation.repeat', 100);
    final RecitationPrefs prefs = await repository.load();
    expect(prefs.storageCapBytes, RecitationPrefs.defaultStorageCapBytes);
    expect(prefs.speed, 1.0);
    expect(prefs.repeat, 1);
  });

  test('copyWith clamps speed and repeat', () {
    const RecitationPrefs base = RecitationPrefs();
    expect(base.copyWith(speed: 0.1).speed, 0.5);
    expect(base.copyWith(speed: 5).speed, 2.0);
    expect(base.copyWith(repeat: 0).repeat, 1);
    expect(base.copyWith(repeat: 500).repeat, 99);
  });

  test('a key holding the wrong type falls back to the defaults', () async {
    await preferences.setString('recitation.repeat', 'three');
    await preferences.setString('recitation.allowCellular', 'yes');
    expect(await repository.load(), const RecitationPrefs());
  });
}
