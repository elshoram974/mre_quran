import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/settings/data/settings_repository.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Notes each key written.
final class _WritesNoted extends InMemorySharedPreferencesAsync {
  _WritesNoted() : super.empty();

  final written = <String>[];

  @override
  Future<bool> setBool(
    String key,
    bool value,
    SharedPreferencesOptions options,
  ) {
    written.add(key);
    return super.setBool(key, value, options);
  }

  @override
  Future<bool> setDouble(
    String key,
    double value,
    SharedPreferencesOptions options,
  ) {
    written.add(key);
    return super.setDouble(key, value, options);
  }

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) {
    written.add(key);
    return super.setString(key, value, options);
  }
}

void main() {
  late _WritesNoted platform;
  late LocalSettingsRepository repository;

  setUp(() {
    platform = _WritesNoted();
    SharedPreferencesAsyncPlatform.instance = platform;
    repository = LocalSettingsRepository(SharedPreferencesAsync());
  });

  test('without the previous settings, every one is written', () async {
    await repository.save(const AppSettings());
    expect(platform.written, hasLength(greaterThan(15)));
  });

  test('with the previous settings, only what changed is written', () async {
    const before = AppSettings();
    await repository.save(
      before.copyWith(readerFontScale: 1.2),
      previous: before,
    );
    expect(platform.written, ['settings.reader_font_scale']);
  });

  test('nothing changed, nothing written', () async {
    await repository.save(const AppSettings(), previous: const AppSettings());
    expect(platform.written, isEmpty);
  });

  test('what was written loads back', () async {
    const before = AppSettings();
    final after = before.copyWith(
      readerFontScale: 1.4,
      crashReportsEnabled: false,
      announcementsEnabled: false,
      localeCode: 'en',
    );
    await repository.save(after, previous: before);
    final loaded = await repository.load();
    expect(loaded.readerFontScale, 1.4);
    expect(loaded.crashReportsEnabled, isFalse);
    expect(loaded.announcementsEnabled, isFalse);
    expect(loaded.localeCode, 'en');
  });
}
