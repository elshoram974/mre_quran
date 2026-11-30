import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/prayer/application/place_search_provider.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';

import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/prayer_soon_fixtures.dart';

/// Counts the plans made (each starts by reading what is pending), and holds
/// the first one until [release] completes.
class _CountingScheduler extends FakeReminderScheduler {
  final Completer<void> release = Completer<void>();
  int plans = 0;

  @override
  Future<Set<int>> pendingIds() async {
    plans++;
    if (plans == 1) await release.future;
    return super.pendingIds();
  }
}

void main() {
  test('thirty taps on a stepper plan the alerts twice, the last one '
      'for the last value', () async {
    final scheduler = _CountingScheduler();
    final soon = FakePrayerSoonPlatform();
    final repository = MemoryPrayerRepository()
      ..place = PrayerPlace(30.0444, 31.2357)
      ..settings = const PrayerSettings(
        alerts: {DailyPrayer.dhuhr},
        automaticLocation: false,
        iqamaReminder: true,
      );
    final c = ProviderContainer(
      overrides: [
        placeNameSourceProvider.overrideWithValue(FakePlaceNameSource()),
        reminderSchedulerProvider.overrideWithValue(scheduler),
        prayerSoonPlatformProvider.overrideWithValue(soon),
        locationSourceProvider.overrideWithValue(FakeLocationSource()),
        prayerRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => DateTime(2026, 10, 8, 3)),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
      ],
    );
    addTearDown(c.dispose);
    await c.read(prayerProvider.future);
    // The start-up plan is under way, held.
    await pumpEventQueue();
    expect(scheduler.plans, 1);

    final notifier = c.read(prayerProvider.notifier);
    final taps = [
      for (var minutes = 21; minutes <= 50; minutes++)
        notifier.setIqamaMinutes(DailyPrayer.dhuhr, minutes),
    ];
    // Each tap is on screen and saved at once.
    expect(
      c.read(prayerProvider).value!.settings.iqamaAfter(DailyPrayer.dhuhr),
      50,
    );
    scheduler.release.complete();
    await Future.wait(taps);
    expect(scheduler.plans, 2);
    expect(repository.settings.iqamaAfter(DailyPrayer.dhuhr), 50);
    final day = PrayerDay.compute(
      repository.place!,
      PrayerMethod.forPlace(repository.place!),
      DateTime(2026, 10, 8),
    );
    final iqamas = {
      for (final alarm in soon.plain)
        if (alarm.id >= PrayerAlertPlan.firstIqamaId) alarm.at,
    };
    expect(iqamas, contains(day.dhuhr.add(const Duration(minutes: 50))));
    expect(iqamas, isNot(contains(day.dhuhr.add(const Duration(minutes: 49)))));
  });
}
