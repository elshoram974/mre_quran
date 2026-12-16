import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/application/reminders_provider.dart';
import 'package:mre_quran/features/adhkar/application/weekly_reminders_provider.dart';
import 'package:mre_quran/features/adhkar/domain/weekly_reminder.dart';
import 'package:mre_quran/features/fasting/application/fasting_reminders_provider.dart';
import 'package:mre_quran/features/fasting/domain/sunnah_fasts.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/reminders/application/custom_reminders_provider.dart';
import 'package:mre_quran/features/reminders/application/reminder_clock_watcher.dart';
import 'package:mre_quran/features/reminders/domain/custom_reminder.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';

import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_custom_reminders_repository.dart';
import '../../helpers/memory_fasting_repository.dart';
import '../../helpers/memory_settings_repository.dart';

import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';

import '../../helpers/prayer_alarm_fixtures.dart';

/// Counts the prayer plans asked for, and plans nothing.
class _CountingPrayerNotifier extends PrayerNotifier {
  int plans = 0;

  @override
  Future<PrayerState> build() async =>
      const PrayerState(settings: PrayerSettings());

  @override
  Future<void> reschedule({bool ifChanged = false}) async => plans++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeReminderScheduler scheduler;
  late ProviderContainer container;
  late DateTime clock;
  String? zone;

  setUp(() {
    scheduler = FakeReminderScheduler();
    clock = DateTime(2026, 11, 30, 10);
    zone = 'Africa/Cairo';
    container = ProviderContainer(
      overrides: [
        prayerAlarmsRepositoryProvider.overrideWithValue(
          MemoryPrayerAlarmsRepository(),
        ),
        prayerAlarmPlatformProvider.overrideWithValue(
          FakePrayerAlarmPlatform(),
        ),
        reminderSchedulerProvider.overrideWithValue(scheduler),
        clockProvider.overrideWithValue(() => clock),
        deviceTimeZoneProvider.overrideWithValue(() async {
          final name = zone;
          if (name == null) throw StateError('No zone');
          return name;
        }),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
        adhkarSourceProvider.overrideWithValue(FakeAdhkarSource()),
        remindersRepositoryProvider.overrideWithValue(
          MemoryRemindersRepository(),
        ),
        weeklyRemindersRepositoryProvider.overrideWithValue(
          MemoryRemindersRepository(),
        ),
        weeklyReminderCatalogProvider.overrideWith(
          (ref) async => const <WeeklyReminder>[],
        ),
        fastingRepositoryProvider.overrideWithValue(MemoryFastingRepository()),
        customRemindersRepositoryProvider.overrideWithValue(
          MemoryCustomRemindersRepository()
            ..reminders = [
              const CustomReminder(id: 'a', title: 'الدواء', times: [480]),
            ],
        ),
        prayerProvider.overrideWith(_CountingPrayerNotifier.new),
      ],
    );
    // As the app does from its start.
    container
      ..listen(remindersProvider, (_, _) {})
      ..listen(weeklyRemindersProvider, (_, _) {})
      ..listen(fastingRemindersProvider, (_, _) {})
      ..listen(customRemindersProvider, (_, _) {})
      ..listen(reminderClockWatcherProvider, (_, _) {});
  });
  tearDown(() => container.dispose());

  Future<void> settled() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  ReminderClockWatcher watcher() =>
      container.read(reminderClockWatcherProvider.notifier);
  int prayerPlans() => (container.read(
    prayerProvider.notifier,
  ) as _CountingPrayerNotifier).plans;
  final custom = CustomRemindersNotifier.notificationId('a', 0);
  Iterable<int> fasts() => scheduler.once.keys.where(FastingPlan.owns);

  /// Forgets what was planned, to see what is planned again.
  void forget() {
    scheduler.scheduled.clear();
    scheduler.once.clear();
  }

  test(
    'the first reading is taken at the start, and plans nothing more',
    () async {
      await settled();
      expect(
        container.read(reminderClockWatcherProvider),
        ClockReading.at(clock, 'Africa/Cairo'),
      );
      expect(scheduler.scheduled.keys, contains(custom));
      expect(prayerPlans(), 0);
    },
  );

  test('coming back with nothing changed plans nothing', () async {
    await settled();
    forget();
    clock = clock.add(const Duration(hours: 3));
    expect(await watcher().check(), isFalse);
    await settled();
    expect(scheduler.scheduled, isEmpty);
    expect(fasts(), isEmpty);
    expect(prayerPlans(), 0);
  });

  test('a new time zone plans every reminder again, the prayers too', () async {
    await settled();
    forget();
    zone = 'Europe/Berlin';
    expect(await watcher().check(), isTrue);
    await settled();
    expect(scheduler.scheduled.keys, contains(custom));
    expect(fasts(), isNotEmpty);
    expect(prayerPlans(), 1);
    expect(container.read(reminderClockWatcherProvider)?.zone, zone);
  });

  test('a new date plans every reminder again', () async {
    await settled();
    forget();
    clock = DateTime(2026, 12, 1, 8);
    expect(await watcher().check(), isTrue);
    await settled();
    expect(scheduler.scheduled.keys, contains(custom));
    expect(fasts(), isNotEmpty);
    expect(prayerPlans(), 1);
  });

  test('a zone the device cannot say is not taken for a change, and the '
      'last one is kept', () async {
    await settled();
    zone = null;
    expect(await watcher().check(), isFalse);
    expect(container.read(reminderClockWatcherProvider)?.zone, 'Africa/Cairo');
    expect(prayerPlans(), 0);
  });

  test('it looks when the app comes back to the front', () async {
    await settled();
    forget();
    zone = 'Asia/Riyadh';
    final binding = TestWidgetsFlutterBinding.instance;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    await settled();
    expect(container.read(reminderClockWatcherProvider)?.zone, 'Asia/Riyadh');
    expect(scheduler.scheduled.keys, contains(custom));
    expect(prayerPlans(), 1);
  });

  group('a reading', () {
    final day = DateTime(2026, 11, 30);
    const hour = Duration(hours: 1);
    ClockReading reading({String? zone = 'Africa/Cairo', Duration? offset}) =>
        ClockReading(zone: zone, offset: offset ?? hour * 2, day: day);

    test('moved when the offset from UTC changed, in the same zone', () {
      expect(reading(offset: hour * 3).movedFrom(reading()), isTrue);
    });

    test('moved when the clock was set back, not when it went on', () {
      ClockReading at(int hour, [int minute = 0]) =>
          ClockReading.at(DateTime(2026, 11, 30, hour, minute), 'Africa/Cairo');
      expect(at(9).movedFrom(at(12)), isTrue);
      expect(at(15).movedFrom(at(12)), isFalse);
      // The network's own small correction.
      expect(at(12).movedFrom(at(12, 1)), isFalse);
    });

    test('did not move when only the zone is unknown', () {
      expect(reading(zone: null).movedFrom(reading()), isFalse);
      expect(reading().movedFrom(reading(zone: null)), isFalse);
      expect(reading().movedFrom(reading()), isFalse);
    });
  });
}
