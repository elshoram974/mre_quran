import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/sounds/count_sounds.dart';
import 'package:mre_quran/core/sounds/platform_count_sounds.dart';
import 'package:mre_quran/features/settings/data/settings_repository.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../helpers/recording_count_sounds.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CountSounds', () {
    final original = CountSounds.backend;
    late RecordingCountSounds recorder;

    setUp(() {
      recorder = RecordingCountSounds();
      CountSounds.backend = recorder;
      CountSounds.enabled = false;
    });

    tearDown(() {
      CountSounds.backend = original;
      CountSounds.enabled = false;
    });

    test('are silent until the person turns them on', () async {
      await CountSounds.tick();
      await CountSounds.step();
      await CountSounds.done();
      expect(recorder.calls, isEmpty);
    });

    test('each reaches its own sound once they are on', () async {
      CountSounds.enabled = true;
      await CountSounds.tick();
      await CountSounds.step();
      await CountSounds.done();
      expect(recorder.calls, [
        CountSound.tick,
        CountSound.step,
        CountSound.done,
      ]);
    });

    test('an option of its own turns them on there, and one count makes one '
        'sound with both on', () async {
      await CountSounds.tick(here: true);
      expect(recorder.calls, [CountSound.tick]);
      CountSounds.enabled = true;
      await CountSounds.tick(here: true);
      expect(recorder.calls, [CountSound.tick, CountSound.tick]);
    });
  });

  group('PlatformCountSounds', () {
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    setUp(() {
      calls.clear();
      messenger.setMockMethodCallHandler(PlatformCountSounds.channel, (
        call,
      ) async {
        calls.add(call);
        return null;
      });
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(PlatformCountSounds.channel, null);
    });

    test('asks the phone for the sound by its name', () async {
      for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
        debugDefaultTargetPlatformOverride = platform;
        calls.clear();
        await const PlatformCountSounds().play(CountSound.done);
        expect(calls.single.method, 'play');
        expect(calls.single.arguments, 'done');
      }
    });

    test(
      'does nothing on another platform, or with nothing to answer',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        await const PlatformCountSounds().play(CountSound.tick);
        expect(calls, isEmpty);
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        messenger.setMockMethodCallHandler(PlatformCountSounds.channel, null);
        await const PlatformCountSounds().play(CountSound.tick);
      },
    );
  });

  test('the setting is off by default and kept once turned on', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final repository = LocalSettingsRepository(SharedPreferencesAsync());
    expect((await repository.load()).countingSounds, isFalse);
    await repository.save(const AppSettings(countingSounds: true));
    expect((await repository.load()).countingSounds, isTrue);
  });
}
