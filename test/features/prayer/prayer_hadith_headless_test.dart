import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/features/features_provider.dart';
import 'package:mre_quran/core/notifications/plan_gate.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/prayer/application/place_search_provider.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/data/prayer_soon_platform.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer_hadith/application/prayer_hadith_providers.dart';
import 'package:mre_quran/features/prayer_hadith/data/prayer_hadith_source.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../helpers/adhan_fixtures.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/prayer_hadith_fixtures.dart';
import '../../helpers/prayer_soon_fixtures.dart';

/// The hadith notices are planned with the prayers, so they follow D-177: the
/// engine the audio service starts without a screen, which cannot reach
/// Android's scheduler, plans none of them in the plugin, and what a start
/// that can reach it plans is held once, under ids no other notice has.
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
      adhkarReminder: true,
      automaticLocation: false,
    );
  });

  ProviderContainer container({
    required PrayerSoonResult result,
    PrayerHadithSource? list,
    Features features = Features.all,
  }) {
    plugin = FakeReminderScheduler();
    soon = FakePrayerSoonPlatform()..result = result;
    return ProviderContainer(
      overrides: [
        planGateProvider.overrideWithValue(
          SavedPlanGate(surroundings: () async => 'phone', now: () => clock),
        ),
        reminderSchedulerProvider.overrideWithValue(plugin),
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
        prayerHadithSourceProvider.overrideWithValue(
          list ?? DiskPrayerHadithSource(),
        ),
        initialFeaturesProvider.overrideWithValue(features),
      ],
    );
  }

  /// One start of the app; the phone's saved plans last from one to the next.
  Future<void> start(
    PrayerSoonResult result, {
    PrayerHadithSource? list,
    Features features = Features.all,
  }) async {
    final started = container(result: result, list: list, features: features);
    started.listen(prayerProvider, (_, _) {});
    await pumpEventQueue(times: 200);
    started.dispose();
  }

  bool isHadithId(int id) =>
      id >= PrayerAlertPlan.firstHadithId &&
      id < PrayerAlertPlan.firstHadithId + 160;

  List<PrayerSoonAlarm> hadithOnAndroid() => [
    for (final alarm in soon.plain)
      if (isHadithId(alarm.id)) alarm,
  ];

  Set<int> hadithInPlugin() => {
    for (final id in plugin.once.keys)
      if (isHadithId(id)) id,
  };

  test('an engine that cannot reach Android\'s scheduler gives the plugin no '
      'hadith notice, and Android none', () async {
    await start(PrayerSoonResult.absent);

    expect(hadithInPlugin(), isEmpty);
    expect(hadithOnAndroid(), isEmpty);
  });

  test('and the start that can reach it plans them, once, under ids of their '
      'own, and the plugin holds none of them', () async {
    await start(PrayerSoonResult.absent);
    await start(PrayerSoonResult.taken);

    final hadith = hadithOnAndroid();
    expect(hadith.length, greaterThan(100));
    expect(hadith.map((a) => a.id).toSet(), hasLength(hadith.length));
    expect(hadith.map((a) => a.key).toSet(), hasLength(hadith.length));
    // No hadith shares an id or a key with another notice.
    expect(soon.alarms.map((a) => a.id).toSet(), hasLength(soon.alarms.length));
    expect(
      soon.alarms.map((a) => a.key).toSet(),
      hasLength(soon.alarms.length),
    );
    for (final alarm in hadith) {
      expect(alarm.channel, ReminderChannel.prayerHadith.id);
      // Its own soft tone, with no banner.
      expect(alarm.sound, ReminderChannel.prayerHadith.sound);
      expect(alarm.toMap()['calm'], isTrue);
      expect(alarm.countdown, isFalse);
      expect(alarm.silent, isFalse);
      expect(ReminderPayload.hadithId(alarm.payload!), isNotNull);
      expect(alarm.title, isNotEmpty);
      expect(alarm.body, isNotEmpty);
    }
    expect(hadithInPlugin(), isEmpty);
    expect(
      plugin.once.keys.where(PrayerAlertPlan.owns),
      isEmpty,
      reason: 'the plugin holds a second copy of a prayer notice',
    );
  });

  test('a plan Android took is not planned again at the next start', () async {
    await start(PrayerSoonResult.taken);
    expect(hadithOnAndroid(), isNotEmpty);

    await start(PrayerSoonResult.taken);
    expect(soon.alarms, isEmpty);
    expect(hadithInPlugin(), isEmpty);
  });

  test('a call that failed leaves the hadith to the plugin, once each, and '
      'not also to Android', () async {
    await start(PrayerSoonResult.failed);

    expect(hadithInPlugin(), isNotEmpty);
    expect(hadithOnAndroid(), isEmpty);
    for (final MapEntry(:key, :value) in plugin.once.entries) {
      if (!isHadithId(key)) continue;
      expect(value.channel, ReminderChannel.prayerHadith);
      expect(ReminderPayload.hadithId(value.payload), isNotNull);
    }
  });

  test(
    'making the plan again, by a change of choice, keeps each notice '
    'once, and the switch takes them all away and brings them back',
    () async {
      final started = container(result: PrayerSoonResult.taken);
      addTearDown(started.dispose);
      started.listen(prayerProvider, (_, _) {});
      await pumpEventQueue(times: 200);
      final first = {for (final a in hadithOnAndroid()) a.id: a.key};
      expect(first, isNotEmpty);

      final notifier = started.read(prayerProvider.notifier);
      await notifier.setHadithReminder(false);
      await pumpEventQueue(times: 200);
      expect(hadithOnAndroid(), isEmpty);
      expect(hadithInPlugin(), isEmpty);
      // The other notices are still planned.
      expect(soon.plain, isNotEmpty);

      await notifier.setHadithReminder(true);
      await pumpEventQueue(times: 200);
      final again = hadithOnAndroid();
      expect(again.map((a) => a.id).toSet(), hasLength(again.length));
      expect({for (final a in again) a.id: a.key}, first);
    },
  );

  test('the notices of one prayer\'s hadith are as many as the days, and '
      'no hadith is planned for a prayer that does not alert', () async {
    prayers.settings = prayers.settings.copyWith(alerts: {DailyPrayer.isha});
    await start(PrayerSoonResult.taken);

    final hadith = hadithOnAndroid();
    expect(hadith, isNotEmpty);
    expect(hadith.every((a) => a.key.contains(':isha:')), isTrue);
  });

  test(
    'without the feature none is planned, and the plan is still made',
    () async {
      await start(
        PrayerSoonResult.taken,
        features: Features({
          for (final feature in AppFeature.values)
            if (feature != AppFeature.prayerHadith) feature,
        }),
      );

      expect(hadithOnAndroid(), isEmpty);
      expect(soon.plain, isNotEmpty);
    },
  );

  test('a list that cannot be read leaves the plan without hadith, and the '
      'next start, with the list, makes it whole', () async {
    await start(PrayerSoonResult.taken, list: BrokenPrayerHadithSource());
    expect(hadithOnAndroid(), isEmpty);
    expect(soon.plain, isNotEmpty);

    await start(PrayerSoonResult.taken);
    expect(hadithOnAndroid(), isNotEmpty);
  });
}
