import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/adhan/data/adhan_repository.dart';
import 'package:mre_quran/features/adhan/data/adhan_platform.dart';
import 'package:mre_quran/features/adhan/domain/adhan_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../helpers/adhan_fixtures.dart';

void main() {
  // The tap listener hears the app's return, which needs the binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalAdhanRepository', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('starts with the bundled voice, the adhan on, and flip on', () async {
      final settings = await LocalAdhanRepository(SharedPreferencesAsync())
          .load();
      expect(settings, const AdhanSettings());
      expect(settings.voiceId, 'default');
      expect(settings.playAdhan, isTrue);
      expect(settings.stopWhenFlipped, isTrue);
    });

    test('keeps what was saved', () async {
      final repository = LocalAdhanRepository(SharedPreferencesAsync());
      await repository.save(
        const AdhanSettings(
          voiceId: 'madinah',
          playAdhan: false,
          stopWhenFlipped: false,
        ),
      );
      final back = await LocalAdhanRepository(SharedPreferencesAsync()).load();
      expect(back.voiceId, 'madinah');
      expect(back.playAdhan, isFalse);
      expect(back.stopWhenFlipped, isFalse);
    });
  });

  group('the dua after the adhan', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    Future<AdhanSettings> load() =>
        LocalAdhanRepository(SharedPreferencesAsync()).load();

    test(
      'Sheikh Al-Shaarawy\'s is the default, and ships with the app',
      () async {
        expect((await load()).dua, AdhanDua.shaarawy);
        expect(AdhanDua.bundled, AdhanDua.shaarawy);
        expect(AdhanDua.bundledRecording, 'dua_after_adhan_shaarawy');
        expect(AdhanDua.mishary.recording, isNull);
        expect(AdhanDua.mishary.voiceId, 'dua_after_adhan_mishary');
      },
    );

    test('a saved choice of Sheikh Mishary stays his', () async {
      await LocalAdhanRepository(SharedPreferencesAsync())
          .save(const AdhanSettings(dua: AdhanDua.mishary));
      expect((await load()).dua, AdhanDua.mishary);
    });

    test('a saved choice of Sheikh Al-Shaarawy stays his', () async {
      await SharedPreferencesAsync().setString('adhan.duaVoice', 'shaarawy');
      expect((await load()).dua, AdhanDua.shaarawy);
    });

    test('a name no longer known is the bundled one', () {
      expect(AdhanDua.parse('someone_else'), AdhanDua.bundled);
    });

    Future<AdhanAlertConfig> configFor(Set<String> saved) => buildAdhanConfig(
      settings: const AdhanSettings(dua: AdhanDua.mishary),
      voices: [kDefaultVoice, kMisharyDuaVoice],
      store: FakeVoiceStore(saved: saved),
      l10n: lookupAppLocalizations(const Locale('ar')),
    );

    test('Sheikh Mishary\'s, not downloaded: the bundled dua plays, never '
        'silence', () async {
      final config = await configFor({});
      expect(config.duaPath, isNull);
      expect(config.duaRecording, 'dua_after_adhan_shaarawy');
      expect(config.toMap()['duaRecording'], 'dua_after_adhan_shaarawy');
    });

    test('Sheikh Mishary\'s, downloaded: his file plays, the bundled one '
        'behind it', () async {
      final config = await configFor({kMisharyDuaVoice.id});
      expect(config.duaPath, endsWith('dua_after_adhan_mishary.audio'));
      expect(config.duaRecording, 'dua_after_adhan_shaarawy');
    });
  });

  test('copyWith changes only what it is given', () {
    const settings = AdhanSettings(voiceId: 'x');
    expect(settings.copyWith(playAdhan: false).voiceId, 'x');
    expect(settings.copyWith(voiceId: 'y').playAdhan, isTrue);
  });

  group('taps on the adhan notice', () {
    test('the one that opened the app comes first, then later taps', () async {
      final platform = FakeAdhanPlatform(launch: 'prayer:times');
      final container = ProviderContainer(
        overrides: [adhanPlatformProvider.overrideWithValue(platform)],
      );
      addTearDown(container.dispose);
      final seen = <String>[];
      container.listen(
        adhanTapsProvider,
        (_, next) => next.whenData((tap) => seen.add(tap.payload)),
        fireImmediately: true,
      );
      await pumpEventQueue();
      platform.tapController.add('prayer:times');
      await pumpEventQueue();
      expect(seen, ['prayer:times', 'prayer:times']);
    });

    test('nothing opens when the app was not started by it', () async {
      final container = ProviderContainer(
        overrides: [
          adhanPlatformProvider.overrideWithValue(FakeAdhanPlatform()),
        ],
      );
      addTearDown(container.dispose);
      final seen = <String>[];
      container.listen(
        adhanTapsProvider,
        (_, next) => next.whenData((tap) => seen.add(tap.payload)),
        fireImmediately: true,
      );
      await pumpEventQueue();
      expect(seen, isEmpty);
    });
  });
}
