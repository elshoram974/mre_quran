import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/adhan/data/adhan_platform.dart';
import 'package:mre_quran/features/adhan/data/ios_adhan_sounds.dart';
import 'package:mre_quran/features/adhan/domain/adhan_settings.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer_hadith/application/prayer_hadith_providers.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';

import '../../helpers/adhan_fixtures.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/prayer_hadith_fixtures.dart';
import '../../helpers/prayer_soon_fixtures.dart';

final _cairo = PrayerPlace(30.0444, 31.2357);
final _now = DateTime(2026, 10, 8, 3);

class _Harness {
  _Harness({
    required this.container,
    required this.scheduler,
    required this.platform,
    required this.soon,
    required this.adhan,
    required this.store,
  });

  final ProviderContainer container;
  final FakeReminderScheduler scheduler;
  final FakeAdhanPlatform platform;
  final FakePrayerSoonPlatform soon;
  final MemoryAdhanRepository adhan;
  final FakeVoiceStore store;

  Future<void> turnAllOn() async {
    await container.read(prayerProvider.future);
    await container.read(prayerProvider.notifier).setAllAlerts(true);
  }
}

_Harness _harness({
  bool supported = true,
  bool exact = true,
  AdhanSettings settings = const AdhanSettings(),
  Set<String> saved = const {},
  bool iosSounds = true,
  String locale = 'ar',
  FakeReminderScheduler? schedulerOverride,
}) {
  final scheduler =
      schedulerOverride ?? (FakeReminderScheduler()..exactAllowed = exact);
  final platform = FakeAdhanPlatform(supported: supported);
  final soon = FakePrayerSoonPlatform();
  final adhan = MemoryAdhanRepository()..settings = settings;
  final store = FakeVoiceStore(saved: saved);
  final container = ProviderContainer(
    overrides: [
      reminderSchedulerProvider.overrideWithValue(scheduler),
      locationSourceProvider.overrideWithValue(
        FakeLocationSource(requestResult: _cairo),
      ),
      prayerRepositoryProvider.overrideWithValue(MemoryPrayerRepository()),
      clockProvider.overrideWithValue(() => _now),
      settingsRepositoryProvider.overrideWithValue(
        MemorySettingsRepository()
          ..settings = const AppSettings().copyWith(localeCode: locale),
      ),
      adhanPlatformProvider.overrideWithValue(platform),
      prayerSoonPlatformProvider.overrideWithValue(soon),
      adhanRepositoryProvider.overrideWithValue(adhan),
      adhanCatalogSourceProvider.overrideWithValue(FakeAdhanCatalog()),
      prayerHadithSourceProvider.overrideWithValue(DiskPrayerHadithSource()),
      fakeFridayAyah,
      voiceStoreProvider.overrideWithValue(store),
      iosAdhanSoundsProvider.overrideWithValue(_Sounds(iosSounds)),
    ],
  );
  addTearDown(container.dispose);
  return _Harness(
    container: container,
    scheduler: scheduler,
    platform: platform,
    soon: soon,
    adhan: adhan,
    store: store,
  );
}

class _BlockingScheduler extends FakeReminderScheduler {
  final entered = Completer<void>();
  final release = Completer<void>();

  @override
  Future<Set<int>> pendingIds() async {
    if (!entered.isCompleted) {
      entered.complete();
      await release.future;
    }
    return super.pendingIds();
  }
}

/// Says whether the iOS sounds could be put in place.
class _Sounds implements IosAdhanSounds {
  _Sounds(this.ok);

  final bool ok;

  @override
  Future<bool> install() async => ok;
}

Iterable<int> _atTimeNotifications(_Harness h) => [
  for (final MapEntry(:key, :value) in handedOver(h.scheduler, h.soon).entries)
    if (value.channel == ReminderChannel.prayer &&
        key != PrayerAlertPlan.renewId)
      key,
];

Iterable<int> _beforeNotifications(_Harness h) => [
  for (final MapEntry(:key, :value) in handedOver(h.scheduler, h.soon).entries)
    if (value.channel.isPrayerSoon) key,
];

/// Every prayer of every planned day.
int get _allAlarms => PrayerNotifier.planDays * DailyPrayer.values.length;

/// With the reminder before each prayer, notifications come in pairs, and
/// only the earliest the system is given are kept.
int get _atTimeWithin => PrayerNotifier.notificationLimit ~/ 2;

void main() {
  test(
    'the at-time alerts go to the adhan player, not to notifications',
    () async {
      final h = _harness();
      await h.turnAllOn();

      expect(h.platform.alarms, hasLength(_allAlarms));
      expect(h.platform.alarms.first.title, 'حان وقت صلاة الفجر');
      expect(h.platform.config!.stopLabel, 'إيقاف الأذان');
      expect(h.platform.config!.stopWhenFlipped, isTrue);
      expect(h.platform.config!.voicePath, isNull, reason: 'bundled voice');
      expect(h.platform.config!.payload, 'prayer:times');
      expect(_atTimeNotifications(h), isEmpty);
    },
  );

  test('the chosen downloaded voice is the one handed over', () async {
    final h = _harness(
      settings: const AdhanSettings(voiceId: 'madinah'),
      saved: {'madinah'},
    );
    await h.turnAllOn();
    expect(h.platform.config!.voicePath, endsWith('madinah.audio'));
  });

  test('a voice that has gone falls back to the bundled one', () async {
    final h = _harness(settings: const AdhanSettings(voiceId: 'madinah'));
    await h.turnAllOn();
    expect(h.platform.config!.voicePath, isNull);
    expect(h.platform.alarms, hasLength(_allAlarms));
  });

  test('when the platform does not take the adhan, the at-time alerts stay '
      'notices, and nothing older is left armed', () async {
    final h = _harness();
    h.platform
      ..takes = false
      ..alarms = [AdhanAlarm(id: 1, at: _now, title: 'old', body: 'old')];
    await h.turnAllOn();
    expect(h.platform.alarms, isEmpty);
    expect(h.platform.cancels, greaterThan(0));
    expect(_atTimeNotifications(h), hasLength(_atTimeWithin));
  });

  test('without exact alarms the alerts stay normal notifications', () async {
    final h = _harness(exact: false);
    await h.turnAllOn();
    expect(h.platform.alarms, isEmpty);
    expect(_atTimeNotifications(h), hasLength(_atTimeWithin));
    // Every notification has a button to its settings.
    expect(
      handedOver(
        h.scheduler,
        h.soon,
      ).values.every((n) => n.settingsLabel == 'الإعدادات'),
      isTrue,
    );
  });

  test(
    'granting exact alarms replaces approximate notices with adhan alarms',
    () async {
      final h = _harness(exact: false);
      await h.turnAllOn();
      expect(_atTimeNotifications(h), isNotEmpty);
      expect(h.platform.alarms, isEmpty);

      h.scheduler.exactAllowed = true;
      expect(
        await h.container.read(prayerProvider.notifier).allowExactAlarms(),
        isTrue,
      );

      expect(h.platform.alarms, hasLength(_allAlarms));
      expect(_atTimeNotifications(h), isEmpty);
      final expected = PrayerDay.compute(_cairo, PrayerMethod.egyptian, _now);
      expect(h.platform.alarms.first.at, expected.fajr);
    },
  );

  test(
    'overlapping schedule changes leave the latest prayer selection',
    () async {
      final scheduler = _BlockingScheduler();
      final h = _harness(schedulerOverride: scheduler);
      await h.container.read(prayerProvider.future);
      final notifier = h.container.read(prayerProvider.notifier);
      final first = notifier.setAlert(DailyPrayer.fajr, true);
      await scheduler.entered.future;
      final second = notifier.setAlert(DailyPrayer.isha, true);
      scheduler.release.complete();
      await Future.wait([first, second]);
      expect(h.container.read(prayerProvider).value!.settings.alerts, {
        DailyPrayer.fajr,
        DailyPrayer.isha,
      });
      expect(h.platform.alarms.map((alarm) => alarm.announce).toSet(), {
        'fajr',
        'isha',
      });
    },
  );

  test(
    'a phone that cannot play by itself keeps normal notifications',
    () async {
      final h = _harness(supported: false);
      await h.turnAllOn();
      expect(h.platform.alarms, isEmpty);
      expect(_atTimeNotifications(h), hasLength(_atTimeWithin));
    },
  );

  test(
    'with the style off the alerts are notifications and the player is cleared',
    () async {
      final h = _harness(settings: const AdhanSettings(playAdhan: false));
      await h.turnAllOn();
      expect(h.platform.alarms, isEmpty);
      expect(h.platform.cancels, greaterThan(0));
      expect(_atTimeNotifications(h), hasLength(_atTimeWithin));
    },
  );

  test('turning all alerts off clears the adhan alarms', () async {
    final h = _harness();
    await h.turnAllOn();
    await h.container.read(prayerProvider.notifier).setAllAlerts(false);
    expect(h.platform.alarms, isEmpty);
    expect(handedOver(h.scheduler, h.soon), isEmpty);
  });

  test('changing the voice or the style schedules again', () async {
    final h = _harness(saved: {'madinah'});
    await h.turnAllOn();
    expect(h.platform.config!.voicePath, isNull);

    await h.container
        .read(adhanSettingsProvider.notifier)
        .change((value) => value.copyWith(voiceId: 'madinah'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(h.platform.config!.voicePath, endsWith('madinah.audio'));

    await h.container
        .read(adhanSettingsProvider.notifier)
        .change((value) => value.copyWith(playAdhan: false));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(h.platform.alarms, isEmpty);
    expect(_atTimeNotifications(h), hasLength(_atTimeWithin));
  });

  test('the after-prayer adhkar reminders stay notifications', () async {
    final h = _harness();
    await h.turnAllOn();
    await h.container.read(prayerProvider.notifier).setAdhkarReminder(true);
    final after = handedOver(
      h.scheduler,
      h.soon,
    ).entries.where((entry) => entry.value.channel == ReminderChannel.adhkar);
    expect(after, isNotEmpty);
    expect(
      after.length + h.soon.countdowns.length,
      PrayerNotifier.notificationLimit,
    );
  });

  test('a reminder comes before each prayer, and can move or stop', () async {
    final h = _harness();
    await h.turnAllOn();
    // On Android it counts down to the adhan in a notice of the platform's
    // own, which says when the adhan is, and has a button to take it away.
    // None of it is a plugin notification.
    expect(_beforeNotifications(h), isEmpty);
    final first = h.soon.countdowns.first;
    final fajr = h.platform.alarms.first;
    expect(first.id, PrayerAlertPlan.firstBeforeId);
    expect(first.title, 'اقتربت صلاة الفجر');
    expect(first.body, startsWith('باقي على الأذان · الساعة '));
    expect(fajr.at.difference(first.at), const Duration(minutes: 15));
    expect(first.adhan, fajr.at);
    // Its channel is Fajr's, with Fajr's name and voice.
    expect(first.channel, ReminderChannel.prayerSoonFajr.id);
    expect(first.sound, 'prayer_near_fajr');
    expect(first.channelName, 'تذكير قبل الصلاة · الفجر');
    // And the Friday prayer has a channel and a voice of its own.
    final friday = h.soon.countdowns.firstWhere(
      (alarm) => alarm.title == 'اقتربت صلاة الجمعة',
    );
    expect(friday.channel, ReminderChannel.prayerSoonJumuah.id);
    expect(friday.sound, 'prayer_near_jumuah');
    final config = h.soon.config!;
    expect(config.dismissLabel, 'إزالة');
    // And a button to the alerts' settings.
    expect(config.settingsLabel, 'الإعدادات');
    expect(config.settingsPayload, ReminderPayload.prayerSettings);
    expect(config.payload, ReminderPayload.prayerTimes);
    expect(config.rtl, isTrue);

    final notifier = h.container.read(prayerProvider.notifier);
    await notifier.setBeforeMinutes(5);
    final moved = h.soon.countdowns.first;
    expect(fajr.at.difference(moved.at), const Duration(minutes: 5));
    expect(moved.adhan, fajr.at);

    // Without the countdown, it is a notification whose words say how long
    // is left, and the platform keeps none.
    await notifier.setBeforeCountdown(false);
    expect(h.soon.countdowns, isEmpty);
    final plain = handedOver(
      h.scheduler,
      h.soon,
    )[PrayerAlertPlan.firstBeforeId]!;
    // Then the hadith of what is done before the prayer (D-213).
    expect(plain.body, startsWith('باقي ٥ دقائق على الأذان\n'));
    expect(ReminderPayload.hadithId(plain.payload), isNotNull);
    expect(
      h.container.read(prayerProvider).value!.settings.beforeCountdown,
      isFalse,
    );

    await notifier.setBeforeReminder(false);
    expect(_beforeNotifications(h), isEmpty);
    expect(h.soon.countdowns, isEmpty);
    // The adhan itself is untouched.
    expect(h.platform.alarms, hasLength(_allAlarms));
  });

  test('turning the alerts off removes the countdown reminders too', () async {
    final h = _harness();
    await h.turnAllOn();
    expect(h.soon.countdowns, isNotEmpty);
    await h.container.read(prayerProvider.notifier).setAllAlerts(false);
    expect(h.soon.countdowns, isEmpty);
  });

  test('the countdown reminders speak the app\'s language', () async {
    final h = _harness(locale: 'en');
    await h.container.read(settingsProvider.future);
    await h.turnAllOn();
    expect(h.soon.config!.rtl, isFalse);
    expect(h.soon.countdowns.first.title, 'Fajr is near');
    expect(h.soon.countdowns.first.body, startsWith('Left until the adhan · '));
  });

  test('Fajr plays the Fajr adhan; every adhan is announced, Friday\'s '
      'Dhuhr as the Friday prayer', () async {
    final h = _harness();
    await h.turnAllOn();
    final alarms = h.platform.alarms;
    expect(
      alarms.where((alarm) => alarm.fajr),
      hasLength(PrayerNotifier.planDays),
    );
    expect(alarms.first.fajr, isTrue);
    expect(alarms.first.announce, 'fajr');
    final friday = alarms.firstWhere(
      (alarm) =>
          alarm.at.weekday == DateTime.friday && alarm.announce == 'jumuah',
    );
    expect(friday.title, 'حان وقت صلاة الجمعة');
    expect(
      alarms.where(
        (alarm) =>
            alarm.at.weekday != DateTime.friday && alarm.announce == 'jumuah',
      ),
      isEmpty,
    );
  });

  test(
    'the announcement, the dua and the Fajr voice reach the player',
    () async {
      final h = _harness(
        settings: const AdhanSettings(
          fajrVoiceId: 'fajr_voice',
          announce: false,
        ),
        saved: {'fajr_voice'},
      );
      await h.turnAllOn();
      final config = h.platform.config!;
      expect(config.announce, isFalse);
      expect(config.duaAfter, isTrue);
      // The adhan's notice has a button to its settings.
      expect(config.settingsLabel, 'الإعدادات');
      expect(config.fajrVoicePath, endsWith('fajr_voice.audio'));
      expect(config.voicePath, isNull, reason: 'bundled voice');
    },
  );

  test('scheduling again leaves other reminders alone', () async {
    final h = _harness();
    await h.scheduler.scheduleOnce(
      id: 42,
      at: _now.add(const Duration(days: 1)),
      title: 'other',
      body: '',
      channel: ReminderChannel.adhkar,
      channelName: '',
      payload: '',
    );
    await h.turnAllOn();
    await h.container.read(prayerProvider.notifier).setAllAlerts(false);
    expect(handedOver(h.scheduler, h.soon).keys, [42]);
  });

  group('on iOS', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('the reminder before a prayer says how long is left: iOS has no '
        'countdown in a notification', () async {
      final h = _harness(supported: false);
      await h.turnAllOn();
      final first = handedOver(
        h.scheduler,
        h.soon,
      )[PrayerAlertPlan.firstBeforeId]!;
      expect(h.soon.countdowns, isEmpty);
      expect(first.body, startsWith('باقي ١٥ دقيقة على الأذان\n'));
    });

    test('the alert rings with the adhan\'s opening, the Fajr one at Fajr, '
        'and stays within iOS\'s pending notifications', () async {
      final h = _harness(supported: false, iosSounds: true);
      await h.turnAllOn();
      expect(h.platform.alarms, isEmpty);
      final atTime = _atTimeNotifications(h).toList()..sort();
      expect(atTime, isNotEmpty);
      for (final id in atTime) {
        final fajr = (id - PrayerAlertPlan.firstAtTimeId) % 5 == 0;
        expect(
          h.scheduler.sounds[id],
          fajr ? 'adhan_fajr.caf' : 'adhan_regular.caf',
          reason: '$id',
        );
      }
      expect(
        handedOver(h.scheduler, h.soon).length,
        lessThanOrEqualTo(PrayerNotifier.notificationLimit),
      );
      expect(PrayerNotifier.notificationLimit, lessThan(64));
    });

    test('the alert at prayer time carries the notice that starts the whole '
        'adhan in the app; the one before it opens its hadith', () async {
      final h = _harness(supported: false, iosSounds: true);
      await h.turnAllOn();
      final atTime = _atTimeNotifications(h).toList();
      expect(atTime, isNotEmpty);
      for (final id in atTime) {
        final notice = h.scheduler.once[id]!;
        final named = ReminderPayload.adhanNoticeOf(notice.payload);
        expect(named, isNotNull, reason: '$id');
        expect(named!.at, notice.at, reason: '$id');
        expect(
          named.fajr,
          (id - PrayerAlertPlan.firstAtTimeId) % 5 == 0,
          reason: '$id',
        );
        // The notice names the day's hadith too: a tap opens it.
        expect(named.hadith, isNotNull, reason: '$id');
      }
      expect(
        ReminderPayload.hadithId(
          h.scheduler.once[PrayerAlertPlan.firstBeforeId]!.payload,
        ),
        isNotNull,
      );
    });

    test('with the adhan off, the alert at prayer time starts no adhan: a tap '
        'opens its hadith', () async {
      final h = _harness(
        supported: false,
        iosSounds: true,
        settings: const AdhanSettings(playAdhan: false),
      );
      await h.turnAllOn();
      for (final id in _atTimeNotifications(h)) {
        final payload = h.scheduler.once[id]!.payload;
        expect(ReminderPayload.adhanNoticeOf(payload), isNull, reason: '$id');
        expect(ReminderPayload.hadithId(payload), isNotNull, reason: '$id');
      }
    });

    test('with the adhan off, or its sounds not in place, the alert keeps '
        'the usual sound', () async {
      final off = _harness(
        supported: false,
        iosSounds: true,
        settings: const AdhanSettings(playAdhan: false),
      );
      await off.turnAllOn();
      for (final id in _atTimeNotifications(off)) {
        expect(off.scheduler.sounds[id], isNull, reason: '$id');
      }
      final missing = _harness(supported: false, iosSounds: false);
      await missing.turnAllOn();
      expect(missing.scheduler.sounds.values.whereType<String>(), isEmpty);
    });

    test('the reminder before each prayer rings with its own voice, the '
        'Friday prayer\'s too, and the iqama with its phrase', () async {
      final h = _harness(supported: false, iosSounds: true);
      await h.turnAllOn();
      await h.container.read(prayerProvider.notifier).setIqamaReminder(true);
      expect(
        h.scheduler.sounds[PrayerAlertPlan.firstBeforeId],
        'prayer_near_fajr.caf',
      );
      // Each is in its prayer's channel, and rings with that channel's voice.
      final before = [
        for (final entry in handedOver(h.scheduler, h.soon).entries)
          if (entry.value.channel.isPrayerSoon) entry,
      ];
      for (final entry in before) {
        expect(
          h.scheduler.sounds[entry.key],
          '${entry.value.channel.sound}.caf',
        );
      }
      // The nearest day has every prayer: the week's prayer times take the
      // rest of iOS's notifications.
      expect(before.map((entry) => entry.value.channel).toSet(), {
        ReminderChannel.prayerSoonFajr,
        ReminderChannel.prayerSoonDhuhr,
        ReminderChannel.prayerSoonAsr,
        ReminderChannel.prayerSoonMaghrib,
        ReminderChannel.prayerSoonIsha,
      });
      // With Dhuhr alone the week fits, and the Friday prayer has its voice.
      await h.container.read(prayerProvider.notifier).setAlerts({
        DailyPrayer.dhuhr,
      });
      final jumuah = handedOver(h.scheduler, h.soon).entries.where(
        (entry) => entry.value.channel == ReminderChannel.prayerSoonJumuah,
      );
      expect(jumuah, hasLength(1));
      expect(h.scheduler.sounds[jumuah.single.key], 'prayer_near_jumuah.caf');
      final iqamas = handedOver(
        h.scheduler,
        h.soon,
      ).entries.where((entry) => entry.value.channel == ReminderChannel.iqama);
      expect(iqamas, isNotEmpty);
      for (final entry in iqamas) {
        expect(h.scheduler.sounds[entry.key], 'iqama_phrase.caf');
      }
      // Without the sounds in place they keep the phone's own sound.
      final missing = _harness(supported: false, iosSounds: false);
      await missing.turnAllOn();
      await missing.container
          .read(prayerProvider.notifier)
          .setIqamaReminder(true);
      expect(missing.scheduler.sounds.values.whereType<String>(), isEmpty);
    });
  });

  test('the iqama ends an adhan still playing; the notices follow the '
      'adhan\'s ways of silencing', () async {
    final h = _harness();
    await h.container.read(prayerProvider.future);
    await h.container.read(adhanSettingsProvider.future);
    await h.container
        .read(adhanSettingsProvider.notifier)
        .change((value) => value.copyWith(stopWithVolumeKeys: false));
    await h.container.read(prayerProvider.notifier).setIqamaReminder(true);
    final iqamas = [
      for (final alarm in h.soon.plain)
        if (alarm.channel == ReminderChannel.iqama.id) alarm,
    ];
    expect(iqamas, isNotEmpty);
    expect(iqamas.every((alarm) => alarm.endsAdhan), isTrue);
    expect(iqamas.first.toMap()['endsAdhan'], isTrue);
    expect(
      h.soon.plain.where(
        (alarm) => alarm.channel != ReminderChannel.iqama.id && alarm.endsAdhan,
      ),
      isEmpty,
    );
    expect(h.soon.config!.stopWhenFlipped, isTrue);
    expect(h.soon.config!.stopWithVolumeKeys, isFalse);
    expect(h.soon.config!.toMap()['stopWithVolumeKeys'], isFalse);
  });
}
