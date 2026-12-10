import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/background_replan.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/prayer/application/place_search_provider.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/data/location_source.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alarm.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';

import 'helpers/adhan_fixtures.dart';
import 'helpers/adhkar_fixtures.dart';
import 'helpers/memory_settings_repository.dart';
import 'helpers/prayer_soon_fixtures.dart';

import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';

import 'helpers/prayer_alarm_fixtures.dart';

import 'package:mre_quran/features/fasting/application/fasting_reminders_provider.dart';
import 'package:mre_quran/features/fasting/domain/sunnah_fasts.dart';
import 'package:mre_quran/features/prayer/data/prayer_alarms_repository.dart';

import 'helpers/memory_fasting_repository.dart';

final _cairo = PrayerPlace(30.0444, 31.2357);
final _now = DateTime(2026, 10, 8, 3);

void main() {
  late FakeAdhanPlatform adhan;
  late FakePrayerSoonPlatform soon;
  late MemoryPrayerRepository repository;
  late MemorySettingsRepository settings;
  late MemoryPrayerAlarmsRepository alarms;
  late FakePrayerAlarmPlatform alarmClock;
  late FakeReminderScheduler scheduler;

  setUp(() {
    scheduler = FakeReminderScheduler();
    alarms = MemoryPrayerAlarmsRepository();
    alarmClock = FakePrayerAlarmPlatform();
    settings = MemorySettingsRepository();
    adhan = FakeAdhanPlatform();
    soon = FakePrayerSoonPlatform();
    repository = MemoryPrayerRepository();
  });

  // What the app sets up in `main` and the background entry point does
  // natively; the location is what replanWithSavedPlace brings itself.
  List<Override> overrides({PrayerAlarmsRepository? alarmsStore}) => [
    prayerAlarmsRepositoryProvider.overrideWithValue(alarmsStore ?? alarms),
    prayerAlarmPlatformProvider.overrideWithValue(alarmClock),
    reminderSchedulerProvider.overrideWithValue(scheduler),
    fastingRepositoryProvider.overrideWithValue(MemoryFastingRepository()),
    prayerSoonPlatformProvider.overrideWithValue(soon),
    prayerRepositoryProvider.overrideWithValue(repository),
    settingsRepositoryProvider.overrideWithValue(settings),
    placeNameSourceProvider.overrideWithValue(FakePlaceNameSource()),
    clockProvider.overrideWithValue(() => _now),
    adhanPlatformProvider.overrideWithValue(adhan),
    adhanRepositoryProvider.overrideWithValue(MemoryAdhanRepository()),
    adhanCatalogSourceProvider.overrideWithValue(FakeAdhanCatalog()),
    voiceStoreProvider.overrideWithValue(FakeVoiceStore()),
  ];

  group('the background re-plan', () {
    test('plans the month again from the saved place', () async {
      repository
        ..place = _cairo
        // The app would read the location at its start with this on.
        ..settings = repository.settings.copyWith(
          alerts: DailyPrayer.values.toSet(),
          automaticLocation: true,
        );

      await replanWithSavedPlace(overrides());

      // The adhan takes the prayer times, and the plan reaches a month on.
      expect(adhan.alarms, isNotEmpty);
      final last = adhan.alarms
          .map((alarm) => alarm.at)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      expect(
        last.isAfter(_now.add(const Duration(days: 25))),
        isTrue,
        reason: 'the plan covers the month ahead',
      );
      // The place is the one saved: the background never reads another.
      expect(repository.place, _cairo);
    });

    test('speaks the saved language, though the settings load late', () async {
      repository
        ..place = _cairo
        ..settings = repository.settings.copyWith(
          alerts: DailyPrayer.values.toSet(),
        );
      settings.settings = const AppSettings(localeCode: 'en');

      await replanWithSavedPlace(overrides());

      expect(adhan.alarms.first.title, startsWith('Time for the'));
    });

    test('sets the prayer alarms again too, by the saved place', () async {
      repository.place = _cairo;
      alarms.alarms = [const PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)];

      await replanWithSavedPlace(overrides());

      expect(alarmClock.rings, isNotEmpty);
      expect(
        alarmClock.rings.last.at.isAfter(_now.add(const Duration(days: 25))),
        isTrue,
      );
    });

    test('plans the fasting reminders again too, and one step failing '
        'stops none of the others', () async {
      repository.place = _cairo;
      alarms.alarms = [const PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)];

      // The prayer alarms' store cannot be read.
      await replanWithSavedPlace(overrides(alarmsStore: _BrokenAlarms()));

      expect(scheduler.once.keys.any(FastingPlan.owns), isTrue);
    });

    test('with no saved place, takes the alarms away', () async {
      repository.settings = repository.settings.copyWith(
        alerts: DailyPrayer.values.toSet(),
      );

      await replanWithSavedPlace(overrides());

      expect(adhan.alarms, isEmpty);
      expect(soon.alarms, isEmpty);
      expect(adhan.cancels, greaterThan(0));
      expect(soon.cancels, greaterThan(0));
    });

    test('its location source never reads the location', () async {
      const source = SavedPlaceOnly();
      expect(await source.quiet(), isNull);
      expect(await source.request(), isNull);
      expect(await source.problem(), LocationProblem.none);
    });
  });
}

/// A store of the prayer alarms that cannot be read.
class _BrokenAlarms implements PrayerAlarmsRepository {
  @override
  Future<List<PrayerAlarm>> load() => Future.error(StateError('unreadable'));

  @override
  Future<void> save(List<PrayerAlarm> alarms) async {}

  @override
  Future<PrayerAlarmOptions> loadOptions() =>
      Future.error(StateError('unreadable'));

  @override
  Future<void> saveOptions(PrayerAlarmOptions options) async {}

  @override
  Future<Map<String, DateTime>> loadSkipped() async => const {};

  @override
  Future<void> saveSkipped(Map<String, DateTime> skipped) async {}

  @override
  Future<Map<String, UpcomingNotice>> loadNotices() async => const {};

  @override
  Future<void> saveNotices(Map<String, UpcomingNotice> notices) async {}
}
