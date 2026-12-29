import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/plan_gate.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/application/reminders_provider.dart';
import 'package:mre_quran/features/fasting/application/fasting_reminders_provider.dart';
import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alarm.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/reminders/application/custom_reminders_provider.dart';
import 'package:mre_quran/features/reminders/domain/custom_reminder.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../helpers/adhan_fixtures.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_custom_reminders_repository.dart';
import '../../helpers/memory_fasting_repository.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/prayer_alarm_fixtures.dart';
import '../../helpers/prayer_soon_fixtures.dart';

import 'package:mre_quran/core/maps/place_name_provider.dart';

/// Counts what is handed to the notifications plugin or taken back from it.
class _Phone extends FakeReminderScheduler {
  int calls = 0;

  @override
  Future<void> schedule({
    required int id,
    required int minutes,
    required String title,
    required String body,
    required String channelName,
    required String payload,
    int? weekday,
    int? dayOfMonth,
    ReminderChannel channel = ReminderChannel.adhkar,
    String? settingsLabel,
    String? voice,
  }) async => calls++;

  @override
  Future<void> scheduleOnce({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    required ReminderChannel channel,
    required String channelName,
    required String payload,
    bool exact = false,
    String? iosSound,
    bool silent = false,
    String? settingsLabel,
    String? voice,
  }) async => calls++;

  @override
  Future<void> cancel(int id) async => calls++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Phone phone;
  late FakeAdhanPlatform adhan;
  late FakePrayerSoonPlatform soon;
  late FakePrayerAlarmPlatform alarmClock;
  late MemoryPrayerRepository prayers;
  late MemoryPrayerAlarmsRepository alarms;
  late MemoryFastingRepository fasting;
  late MemoryRemindersRepository adhkar;
  late MemoryCustomRemindersRepository custom;
  late DateTime clock;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    clock = DateTime(2026, 12, 16, 10);
    prayers = MemoryPrayerRepository()..place = PrayerPlace(30.0444, 31.2357);
    prayers.settings = prayers.settings.copyWith(
      alerts: DailyPrayer.values.toSet(),
      automaticLocation: false,
    );
    alarms = MemoryPrayerAlarmsRepository()
      ..alarms = [const PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)];
    fasting = MemoryFastingRepository();
    adhkar = MemoryRemindersRepository();
    custom = MemoryCustomRemindersRepository()
      ..reminders = [
        const CustomReminder(id: 'a', title: 'الدواء', times: [480]),
      ];
  });

  /// Everything handed to the phone at one opening of the app.
  Future<int> open() async {
    phone = _Phone();
    adhan = FakeAdhanPlatform();
    soon = FakePrayerSoonPlatform();
    alarmClock = FakePrayerAlarmPlatform();
    final container = ProviderContainer(
      overrides: [
        planGateProvider.overrideWithValue(
          SavedPlanGate(surroundings: () async => 'phone', now: () => clock),
        ),
        reminderSchedulerProvider.overrideWithValue(phone),
        adhanPlatformProvider.overrideWithValue(adhan),
        prayerSoonPlatformProvider.overrideWithValue(soon),
        prayerAlarmPlatformProvider.overrideWithValue(alarmClock),
        prayerRepositoryProvider.overrideWithValue(prayers),
        prayerAlarmsRepositoryProvider.overrideWithValue(alarms),
        fastingRepositoryProvider.overrideWithValue(fasting),
        remindersRepositoryProvider.overrideWithValue(adhkar),
        customRemindersRepositoryProvider.overrideWithValue(custom),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
        adhanRepositoryProvider.overrideWithValue(MemoryAdhanRepository()),
        adhanCatalogSourceProvider.overrideWithValue(FakeAdhanCatalog()),
        voiceStoreProvider.overrideWithValue(FakeVoiceStore()),
        adhkarSourceProvider.overrideWithValue(FakeAdhkarSource()),
        placeNameSourceProvider.overrideWithValue(FakePlaceNameSource()),
        locationSourceProvider.overrideWithValue(FakeLocationSource()),
        clockProvider.overrideWithValue(() => clock),
      ],
    );
    container
      ..listen(prayerProvider, (_, _) {})
      ..listen(remindersProvider, (_, _) {})
      ..listen(fastingRemindersProvider, (_, _) {})
      ..listen(customRemindersProvider, (_, _) {})
      ..listen(prayerAlarmsProvider, (_, _) {});
    await pumpEventQueue(times: 200);
    container.dispose();
    return phone.calls +
        adhan.alarms.length +
        soon.alarms.length +
        alarmClock.rings.length;
  }

  test('an opening with nothing changed hands the phone nothing', () async {
    expect(await open(), greaterThan(0));
    clock = clock.add(const Duration(hours: 6));
    expect(await open(), 0);
  });

  test('a new day plans once', () async {
    await open();
    clock = DateTime(2026, 12, 17, 8);
    expect(await open(), greaterThan(0));
    expect(await open(), 0);
  });

  test('a choice changed plans what hangs on it, and no more', () async {
    await open();
    fasting.settings = fasting.settings.copyWith(minutes: 1200);
    final fasts = await open();
    expect(fasts, greaterThan(0));
    expect(adhan.alarms, isEmpty);
    expect(soon.alarms, isEmpty);
    expect(alarmClock.rings, isEmpty);
    expect(await open(), 0);
  });
}
