import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/application/reminders_provider.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_reminder_plan.dart';
import 'package:mre_quran/features/adhkar/domain/reminder_setting.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_tuning.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';

import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';

final _cairo = PrayerPlace(30.0444, 31.2357);
final _london = PrayerPlace(51.5074, -0.1278);
const _method = PrayerMethod.egyptian;
final _now = DateTime(2026, 10, 8, 9);

PrayerDay _day(PrayerPlace place, DateTime date) =>
    PrayerDay.compute(place, _method, date);

ProviderContainer _container({
  MemoryRemindersRepository? reminders,
  FakeReminderScheduler? scheduler,
  MemoryPrayerRepository? prayer,
  DateTime Function()? clock,
}) {
  final container = ProviderContainer(
    overrides: [
      adhkarSourceProvider.overrideWithValue(
        FakeAdhkarSource(fixtureCatalogWithSleep()),
      ),
      remindersRepositoryProvider.overrideWithValue(
        reminders ?? MemoryRemindersRepository(),
      ),
      reminderSchedulerProvider.overrideWithValue(
        scheduler ?? FakeReminderScheduler(),
      ),
      prayerRepositoryProvider.overrideWithValue(
        prayer ?? (MemoryPrayerRepository()..place = _cairo),
      ),
      locationSourceProvider.overrideWithValue(FakeLocationSource()),
      settingsRepositoryProvider.overrideWithValue(MemorySettingsRepository()),
      clockProvider.overrideWithValue(clock ?? () => _now),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('the defaults', () {
    test('morning follows Fajr, evening Asr, sleep Isha an hour after', () {
      expect(AdhkarReminderDefaults.of('morning'), (
        prayer: DailyPrayer.fajr,
        offset: 30,
      ));
      expect(AdhkarReminderDefaults.of('evening'), (
        prayer: DailyPrayer.asr,
        offset: 30,
      ));
      expect(AdhkarReminderDefaults.of('sleep'), (
        prayer: DailyPrayer.isha,
        offset: 60,
      ));
      expect(AdhkarReminderDefaults.of('wake'), isNull);
    });

    test(
      'a reminder nobody set takes the default, off, keeping a fixed time',
      () {
        final setting = AdhkarReminderDefaults.resolve('evening', 1050, null);
        expect(setting.enabled, isFalse);
        expect(setting.usesDefault, isTrue);
        expect(setting.prayer, DailyPrayer.asr);
        expect(setting.offset, 30);
        expect(setting.minutes, 1050);
      },
    );

    test('one saved while the default was 20 minutes reaches the new 30', () {
      // What the earlier default saved: the default flag, no prayer or offset.
      final saved = ReminderSetting.tryFromJson({
        'on': true,
        'm': 330,
        'd': true,
      })!;
      expect(saved.usesDefault, isTrue);
      final morning = AdhkarReminderDefaults.resolve('morning', 330, saved);
      expect(morning.enabled, isTrue);
      expect(morning.prayer, DailyPrayer.fajr);
      expect(morning.offset, 30);
      // A person who picked 20 minutes by hand keeps it.
      final chosen = const ReminderSetting(
        enabled: true,
        minutes: 330,
      ).afterPrayer(DailyPrayer.fajr, 20);
      final back = ReminderSetting.tryFromJson(chosen.toJson())!;
      expect(AdhkarReminderDefaults.resolve('morning', 330, back).offset, 20);
    });

    test('one saved as default follows a changed default, and stays on', () {
      const saved = ReminderSetting(
        enabled: true,
        minutes: 1050,
        prayer: DailyPrayer.maghrib,
        offset: 5,
        usesDefault: true,
      );
      final setting = AdhkarReminderDefaults.resolve('evening', 1050, saved);
      expect(setting.enabled, isTrue);
      expect(setting.prayer, DailyPrayer.asr);
    });

    test(
      'a setting from before, still at the old time, becomes the default',
      () {
        final saved = ReminderSetting.tryFromJson({'on': true, 'm': 1050})!;
        expect(saved.legacy, isTrue);
        final setting = AdhkarReminderDefaults.resolve('evening', 1050, saved);
        expect(setting.enabled, isTrue);
        expect(setting.usesDefault, isTrue);
        expect(setting.prayer, DailyPrayer.asr);
      },
    );

    test('a setting from before at another time keeps the person\'s time', () {
      final saved = ReminderSetting.tryFromJson({'on': true, 'm': 1080})!;
      final setting = AdhkarReminderDefaults.resolve('evening', 1050, saved);
      expect(setting.usesDefault, isFalse);
      expect(setting.prayer, isNull);
      expect(setting.minutes, 1080);
      expect(setting.enabled, isTrue);
    });

    test('a fixed time chosen now, even the old default one, is kept', () {
      final chosen = const ReminderSetting(
        enabled: true,
        minutes: 1050,
      ).atFixedTime(1050);
      final back = ReminderSetting.tryFromJson(chosen.toJson())!;
      expect(back.legacy, isFalse);
      final setting = AdhkarReminderDefaults.resolve('evening', 1050, back);
      expect(setting.usesDefault, isFalse);
      expect(setting.prayer, isNull);
    });

    test('a prayer chosen is kept, and the default is not saved as chosen', () {
      final chosen = const ReminderSetting(
        enabled: true,
        minutes: 330,
      ).afterPrayer(DailyPrayer.dhuhr, -15);
      final back = ReminderSetting.tryFromJson(chosen.toJson())!;
      expect(back, chosen);
      expect(
        AdhkarReminderDefaults.resolve('morning', 330, back).prayer,
        DailyPrayer.dhuhr,
      );
      final byDefault = AdhkarReminderDefaults.resolve('morning', 330, null);
      expect(byDefault.toJson().containsKey('p'), isFalse);
      expect(byDefault.toJson()['d'], isTrue);
    });

    test('an offset out of range reads as none', () {
      final setting = ReminderSetting.tryFromJson({
        'on': true,
        'm': 330,
        'd': false,
        'p': 'fajr',
        'o': 5000,
      })!;
      expect(setting.offset, 0);
    });
  });

  group('the plan', () {
    ReminderSetting setting(DailyPrayer prayer, int offset) => ReminderSetting(
      enabled: true,
      minutes: 0,
      prayer: prayer,
      offset: offset,
    );

    List<PlannedReminder> plan(
      ReminderSetting setting, {
      PrayerPlace? place,
      DateTime? now,
      int days = 7,
    }) => AdhkarReminderPlan.compute(
      setting: setting,
      place: place ?? _cairo,
      method: _method,
      tuning: PrayerTuning.none,
      now: now ?? _now,
      days: days,
    );

    test('morning comes 20 minutes after each day\'s Fajr, from tomorrow', () {
      final moments = plan(setting(DailyPrayer.fajr, 20));
      expect(moments, hasLength(6));
      // Today's Fajr is past at 09:00.
      expect(moments.first.dayOffset, 1);
      for (final moment in moments) {
        final date = DateTime(2026, 10, 8 + moment.dayOffset);
        expect(
          moment.at,
          _day(_cairo, date).fajr.add(const Duration(minutes: 20)),
        );
      }
    });

    test('evening comes 20 minutes after Asr, and today\'s still ahead', () {
      final moments = plan(setting(DailyPrayer.asr, 20));
      expect(moments.first.dayOffset, 0);
      expect(
        moments.first.at,
        _day(_cairo, _now).asr.add(const Duration(minutes: 20)),
      );
      // After Asr, not after Maghrib.
      expect(moments.first.at.isBefore(_day(_cairo, _now).maghrib), isTrue);
    });

    test('sleep comes an hour after Isha', () {
      final moments = plan(setting(DailyPrayer.isha, 60));
      expect(
        moments.first.at.difference(_day(_cairo, _now).isha),
        const Duration(hours: 1),
      );
    });

    test('a time before the prayer is allowed', () {
      final moments = plan(setting(DailyPrayer.dhuhr, -15));
      expect(
        moments.first.at.difference(_day(_cairo, _now).dhuhr),
        const Duration(minutes: -15),
      );
    });

    test('a moment past midnight belongs to the day before and is kept', () {
      final isha = _day(_cairo, DateTime(2026, 10, 7)).isha;
      // Eight hours after Isha is past midnight, in the next date.
      final moment = isha.add(const Duration(hours: 8));
      final kept = plan(
        setting(DailyPrayer.isha, 480),
        now: isha.add(const Duration(hours: 7)),
      );
      expect(kept.first.dayOffset, -1);
      expect(kept.first.at, moment);
      final past = plan(
        setting(DailyPrayer.isha, 480),
        now: moment.add(const Duration(minutes: 1)),
      );
      expect(past.first.dayOffset, 0);
    });

    test('follows the place: another place, other moments', () {
      final here = plan(setting(DailyPrayer.fajr, 20));
      final there = plan(setting(DailyPrayer.fajr, 20), place: _london);
      expect(there.first.at, isNot(here.first.at));
      expect(
        there.first.at,
        _day(
          _london,
          DateTime(2026, 10, 8 + there.first.dayOffset),
        ).fajr.add(const Duration(minutes: 20)),
      );
    });
  });

  group('RemindersNotifier with prayer times', () {
    test(
      'a reminder nobody set shows the default: off, tied to a prayer',
      () async {
        final container = _container();
        final settings = await container.read(remindersProvider.future);
        expect(settings['morning']!.prayer, DailyPrayer.fajr);
        expect(settings['morning']!.offset, 30);
        expect(settings['evening']!.prayer, DailyPrayer.asr);
        expect(settings['sleep']!.prayer, DailyPrayer.isha);
        expect(settings['sleep']!.offset, 60);
        expect(settings.values.every((setting) => !setting.enabled), isTrue);
      },
    );

    test('turning the default on plans it on the real prayer times', () async {
      final scheduler = FakeReminderScheduler();
      final container = _container(scheduler: scheduler);
      final catalog = await container.read(adhkarCatalogProvider.future);
      await container.read(remindersProvider.future);

      await container
          .read(remindersProvider.notifier)
          .setEnabled(catalog.byId('evening')!, true);

      final base = ReminderPayload.notificationId('evening');
      expect(scheduler.scheduled, isEmpty, reason: 'not a repeating time');
      final first = scheduler.once[base + 1]!;
      expect(first.at, _day(_cairo, _now).asr.add(const Duration(minutes: 30)));
      expect(first.payload, 'adhkar:evening');
      expect(scheduler.once, hasLength(RemindersNotifier.androidDays));
    });

    test('a fixed time repeats daily and plans no single days', () async {
      final scheduler = FakeReminderScheduler();
      final container = _container(scheduler: scheduler);
      final catalog = await container.read(adhkarCatalogProvider.future);
      await container.read(remindersProvider.future);
      final notifier = container.read(remindersProvider.notifier);
      final morning = catalog.byId('morning')!;
      await notifier.setEnabled(morning, true);
      expect(scheduler.once, isNotEmpty);

      await notifier.setTime(morning, 7 * 60);

      expect(scheduler.once, isEmpty);
      final id = ReminderPayload.notificationId('morning');
      expect(scheduler.scheduled[id]!.minutes, 7 * 60);
      final setting = container.read(remindersProvider).value!['morning']!;
      expect(setting.usesDefault, isFalse);
      expect(setting.prayer, isNull);
    });

    test('a prayer and an offset chosen replace the plan', () async {
      final scheduler = FakeReminderScheduler();
      final repo = MemoryRemindersRepository();
      final container = _container(scheduler: scheduler, reminders: repo);
      final catalog = await container.read(adhkarCatalogProvider.future);
      await container.read(remindersProvider.future);
      final notifier = container.read(remindersProvider.notifier);
      final sleep = catalog.byId('sleep')!;
      await notifier.setEnabled(sleep, true);

      await notifier.setAfterPrayer(sleep, DailyPrayer.maghrib, 45);

      final base = ReminderPayload.notificationId('sleep');
      expect(
        scheduler.once[base + 1]!.at,
        _day(_cairo, _now).maghrib.add(const Duration(minutes: 45)),
      );
      expect(repo.saved['sleep']!.usesDefault, isFalse);
      expect(repo.saved['sleep']!.prayer, DailyPrayer.maghrib);
    });

    test('turning off cancels the single days', () async {
      final scheduler = FakeReminderScheduler();
      final container = _container(scheduler: scheduler);
      final catalog = await container.read(adhkarCatalogProvider.future);
      await container.read(remindersProvider.future);
      final notifier = container.read(remindersProvider.notifier);
      final morning = catalog.byId('morning')!;
      await notifier.setEnabled(morning, true);
      expect(scheduler.once, isNotEmpty);

      await notifier.setEnabled(morning, false);

      expect(scheduler.once, isEmpty);
    });

    test(
      'without a place a prayer-tied reminder comes at its fixed time',
      () async {
        final scheduler = FakeReminderScheduler();
        final container = _container(
          scheduler: scheduler,
          prayer: MemoryPrayerRepository(),
        );
        final catalog = await container.read(adhkarCatalogProvider.future);
        await container.read(remindersProvider.future);

        await container
            .read(remindersProvider.notifier)
            .setEnabled(catalog.byId('morning')!, true);

        expect(scheduler.once, isEmpty);
        expect(
          scheduler
              .scheduled[ReminderPayload.notificationId('morning')]!
              .minutes,
          330,
        );
      },
    );

    test(
      'a reminder left on is planned again when the place changes',
      () async {
        final scheduler = FakeReminderScheduler();
        final prayer = MemoryPrayerRepository()..place = _cairo;
        final container = _container(scheduler: scheduler, prayer: prayer);
        final catalog = await container.read(adhkarCatalogProvider.future);
        await container.read(remindersProvider.future);
        await container
            .read(remindersProvider.notifier)
            .setEnabled(catalog.byId('morning')!, true);
        final base = ReminderPayload.notificationId('morning');
        final before = scheduler.once[base + 2]!.at;

        await container
            .read(prayerProvider.notifier)
            .setPlace(_london, automaticLocation: false);
        await container.read(remindersProvider.future);
        await Future<void>.delayed(Duration.zero);

        expect(scheduler.once[base + 2]!.at, isNot(before));
        expect(
          scheduler.once[base + 2]!.at,
          // The method of the new place, where the person chose none.
          PrayerDay.compute(
            _london,
            PrayerMethod.forPlace(_london),
            DateTime(2026, 10, 9),
          ).fajr.add(const Duration(minutes: 30)),
        );
      },
    );

    test('a setting saved before stays at the person\'s time', () async {
      final scheduler = FakeReminderScheduler();
      final repo = MemoryRemindersRepository()
        ..saved = {
          'evening': ReminderSetting.tryFromJson({'on': true, 'm': 1080})!,
          'morning': ReminderSetting.tryFromJson({'on': true, 'm': 330})!,
        };
      final container = _container(scheduler: scheduler, reminders: repo);

      final settings = await container.read(remindersProvider.future);
      await Future<void>.delayed(Duration.zero);

      expect(settings['evening']!.prayer, isNull);
      expect(settings['evening']!.minutes, 1080);
      expect(settings['morning']!.prayer, DailyPrayer.fajr);
      expect(
        scheduler.scheduled[ReminderPayload.notificationId('evening')]!.minutes,
        1080,
      );
      expect(
        scheduler.once.containsKey(
          ReminderPayload.notificationId('morning') + 2,
        ),
        isTrue,
      );
    });
  });
}
