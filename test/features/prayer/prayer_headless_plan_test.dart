import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/plan_gate.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer_hadith/application/prayer_hadith_providers.dart';
import 'package:mre_quran/features/prayer_hadith/domain/prayer_hadith.dart';
import 'package:mre_quran/features/prayer/data/prayer_soon_platform.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../helpers/adhan_fixtures.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/prayer_hadith_fixtures.dart';
import '../../helpers/prayer_soon_fixtures.dart';

import 'package:mre_quran/core/maps/place_name_provider.dart';

/// The engine the audio service starts without a screen (when the system
/// resumes the media session after a restart or an update) runs the app's
/// `main`, and so plans the prayers, but has no channel to Android's own
/// scheduler. What it handed the notifications plugin stood beside what
/// Android already held, under the same ids: the iqama sounded twice, and the
/// plain reminder replaced the countdown.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeReminderScheduler plugin;
  late FakePrayerSoonPlatform soon;
  late MemoryPrayerRepository prayers;
  late DateTime clock;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    clock = DateTime(2026, 12, 16, 10);
    prayers = MemoryPrayerRepository()..place = PrayerPlace(30.0444, 31.2357);
    prayers.settings = prayers.settings.copyWith(
      alerts: DailyPrayer.values.toSet(),
      iqamaReminder: true,
      automaticLocation: false,
    );
  });

  /// One start of the app, in an engine where the prayer notices of Android
  /// answer [result]; the phone's saved plans last from one start to the next.
  Future<void> start(
    PrayerSoonResult result, {
    bool Function()? until,
    Override? ayah,
    FakeReminderScheduler? keeping,
  }) async {
    plugin = keeping ?? FakeReminderScheduler();
    soon = FakePrayerSoonPlatform()..result = result;
    final container = ProviderContainer(
      overrides: [
        planGateProvider.overrideWithValue(
          SavedPlanGate(surroundings: () async => 'phone', now: () => clock),
        ),
        reminderSchedulerProvider.overrideWithValue(plugin),
        // As in an engine without channels: it cannot play by itself.
        adhanPlatformProvider.overrideWithValue(
          FakeAdhanPlatform(supported: false),
        ),
        prayerSoonPlatformProvider.overrideWithValue(soon),
        prayerRepositoryProvider.overrideWithValue(prayers),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
        adhanRepositoryProvider.overrideWithValue(MemoryAdhanRepository()),
        adhanCatalogSourceProvider.overrideWithValue(FakeAdhanCatalog()),
        voiceStoreProvider.overrideWithValue(FakeVoiceStore()),
        placeNameSourceProvider.overrideWithValue(FakePlaceNameSource()),
        locationSourceProvider.overrideWithValue(FakeLocationSource()),
        clockProvider.overrideWithValue(() => clock),
        ayah ?? fakeFridayAyah,
      ],
    );
    container.listen(prayerProvider, (_, _) {});
    await pumpEventQueue(times: 200);
    // On a busy machine what is read takes longer than any count of turns.
    for (var i = 0; i < 250 && !(until?.call() ?? true); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    container.dispose();
  }

  Set<int> prayerIdsInPlugin() => {
    for (final id in plugin.once.keys)
      if (PrayerAlertPlan.owns(id)) id,
  };

  test('an engine that cannot reach Android\'s scheduler gives the plugin '
      'no copy of the prayer notices', () async {
    await start(PrayerSoonResult.absent);

    expect(prayerIdsInPlugin(), isEmpty);
    expect(soon.alarms, isEmpty);
  });

  test(
    'and does not note the plan as made, so the next start makes it',
    () async {
      await start(PrayerSoonResult.absent);
      await start(PrayerSoonResult.taken);

      expect(soon.plain, isNotEmpty);
      expect(prayerIdsInPlugin(), isEmpty);
    },
  );

  test('a plan Android took is not planned again at the next start', () async {
    await start(PrayerSoonResult.taken);
    expect(soon.plain, isNotEmpty);

    await start(PrayerSoonResult.taken);
    expect(soon.alarms, isEmpty);
    expect(prayerIdsInPlugin(), isEmpty);
  });

  test('a run ended while the Friday ayah is still being read leaves the phone '
      'the alerts it had', () async {
    await start(
      PrayerSoonResult.failed,
      until: () => prayerIdsInPlugin().isNotEmpty,
    );
    final held = prayerIdsInPlugin();
    expect(held, isNotEmpty);

    // The next day's plan, over the same phone, never gets its ayah.
    clock = clock.add(const Duration(days: 1));
    await start(
      PrayerSoonResult.failed,
      keeping: plugin,
      ayah: fridayAyahProvider.overrideWith(
        (ref) => Completer<PrayerHadith>().future,
      ),
    );

    expect(prayerIdsInPlugin(), held);
  });

  test('a call that failed still leaves the notices to the plugin', () async {
    await start(PrayerSoonResult.failed);

    expect(prayerIdsInPlugin(), isNotEmpty);
    expect(soon.alarms, isEmpty);
  });
}
