import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:mre_quran/background_replan.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/features/features_provider.dart';
import 'package:mre_quran/core/notifications/notice_plan.dart';
import 'package:mre_quran/core/notifications/plan_gate.dart';
import 'package:mre_quran/core/notifications/planned_reminder_scheduler.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/adhan/data/adhan_platform.dart';
import 'package:mre_quran/features/adhan/data/ios_adhan_sounds.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/application/reminders_provider.dart';
import 'package:mre_quran/features/fasting/application/fasting_reminders_provider.dart';
import 'package:mre_quran/features/occasions/application/occasions_provider.dart';
import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/data/prayer_alarm_platform.dart';
import 'package:mre_quran/features/prayer/data/prayer_soon_platform.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer_hadith/application/prayer_hadith_providers.dart';
import 'package:mre_quran/features/prayer_hadith/data/prayer_hadith_source.dart';
import 'package:mre_quran/features/reminders/application/custom_reminders_provider.dart';
import 'package:mre_quran/features/reminders/application/reminder_clock_watcher.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'adhan_fixtures.dart';
import 'adhkar_fixtures.dart';
import 'memory_custom_reminders_repository.dart';
import 'memory_fasting_repository.dart';
import 'memory_settings_repository.dart';
import 'prayer_alarm_fixtures.dart';
import 'prayer_hadith_fixtures.dart';
import 'prayer_soon_fixtures.dart';

import 'package:mre_quran/core/maps/place_name_provider.dart';

/// The kinds of notice the prayer plan makes, read back from an id.
enum Kind { after, atTime, before, iqama, sunrise, renew }

/// A notice the phone holds, wherever it holds it.
class Held {
  /// Describes a notice held by [holder] (`plugin`, `native` or `adhan`).
  Held({
    required this.holder,
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.channel,
    this.countdown = false,
    this.silent,
    this.payload,
    this.detail,
  });

  /// `plugin`: the notifications plugin; `native`: Android's own scheduler;
  /// `adhan`: the adhan's own chain.
  final String holder;

  /// The notification id.
  final int id;

  /// When it comes.
  final DateTime at;

  /// Its title.
  final String title;

  /// Its body.
  final String body;

  /// Its channel's id.
  final String channel;

  /// Whether it counts down.
  final bool countdown;

  /// Whether it is silent, when the notice says so.
  final bool? silent;

  /// What a tap on it opens, when the notice says.
  final String? payload;

  /// What it opens out to, when it says more than its body.
  final String? detail;

  /// What the id says it is: the prayer plan's ids are `first + day * 5 +
  /// prayer`.
  Kind get kind {
    bool within(int first) => id >= first && id < first + 160;
    if (within(PrayerAlertPlan.firstAfterId)) return Kind.after;
    if (within(PrayerAlertPlan.firstAtTimeId)) return Kind.atTime;
    if (within(PrayerAlertPlan.firstBeforeId)) return Kind.before;
    if (within(PrayerAlertPlan.firstIqamaId)) return Kind.iqama;
    if (id == PrayerAlertPlan.renewId) return Kind.renew;
    return Kind.sunrise;
  }

  /// The slot of the day and prayer: the same for every kind of one prayer's
  /// notices on one day.
  int get slot => switch (kind) {
    Kind.after => id - PrayerAlertPlan.firstAfterId,
    Kind.atTime => id - PrayerAlertPlan.firstAtTimeId,
    Kind.before => id - PrayerAlertPlan.firstBeforeId,
    Kind.iqama => id - PrayerAlertPlan.firstIqamaId,
    Kind.sunrise => id - PrayerAlertPlan.firstSunriseId,
    Kind.renew => 0,
  };

  /// The prayer it belongs to (Fajr for sunrise).
  DailyPrayer get prayer => kind == Kind.sunrise
      ? DailyPrayer.fajr
      : DailyPrayer.values[slot % DailyPrayer.values.length];

  /// Everything about it but where it is held, as a line.
  String get look =>
      '${at.toIso8601String()}|$channel|$title|$body|$countdown|$silent|'
      '$payload|$detail';
}

/// What `PrayerSoonPlatform.schedule` was asked, counted.
class CountingSoon extends FakePrayerSoonPlatform {
  /// How many times it was handed notices.
  int handed = 0;

  @override
  Future<PrayerSoonResult> schedule(
    List<PrayerSoonAlarm> alarms,
    PrayerSoonConfig config,
  ) {
    handed++;
    return super.schedule(alarms, config);
  }
}

/// What the notifications plugin was asked, counted.
class CountingPlugin extends FakeReminderScheduler {
  /// How many notices it was handed or asked to drop.
  int calls = 0;

  /// Whether it refuses every notice, as iOS does until the person allows
  /// notifications.
  bool refusing = false;

  /// The phone's clock: a notice that has come is no longer pending.
  DateTime Function()? now;

  @override
  Future<Set<int>> pendingIds() {
    final at = now?.call();
    if (at != null) once.removeWhere((_, notice) => !notice.at.isAfter(at));
    return super.pendingIds();
  }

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
  }) {
    if (refusing) throw StateError('Notifications are not allowed');
    calls++;
    return super.schedule(
      id: id,
      minutes: minutes,
      title: title,
      body: body,
      channelName: channelName,
      payload: payload,
      weekday: weekday,
      dayOfMonth: dayOfMonth,
      channel: channel,
      settingsLabel: settingsLabel,
      voice: voice,
    );
  }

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
  }) {
    if (refusing) throw StateError('Notifications are not allowed');
    calls++;
    return super.scheduleOnce(
      id: id,
      at: at,
      title: title,
      body: body,
      channel: channel,
      channelName: channelName,
      payload: payload,
      exact: exact,
      iosSound: iosSound,
      silent: silent,
      settingsLabel: settingsLabel,
      voice: voice,
    );
  }

  @override
  Future<void> cancel(int id) {
    calls++;
    return super.cancel(id);
  }
}

class _MemoryNoticeStore implements NoticeStore {
  String? text;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String value) async => text = value;
}

/// The adhan's channel, which an engine without a screen does not have: it
/// answers nothing and changes nothing.
class ChannelAdhan extends FakeAdhanPlatform {
  /// Whether the channel is missing, as in the headless engine.
  bool absent = false;

  @override
  Future<bool> isSupported() async => !absent && await super.isSupported();

  @override
  Future<bool> schedule(
    List<AdhanAlarm> alarms,
    AdhanAlertConfig config,
  ) async => absent ? false : super.schedule(alarms, config);

  @override
  Future<void> cancelAll() async {
    if (!absent) await super.cancelAll();
  }
}

/// The alarm clock's channel, which an engine without a screen does not have.
class ChannelAlarmClock extends FakePrayerAlarmPlatform {
  /// Whether the channel is missing, as in the headless engine.
  bool absent = false;

  /// Whether the platform throws when asked to cancel what it holds.
  bool cancelThrows = false;

  @override
  Future<bool> isSupported() async => !absent && await super.isSupported();

  @override
  Future<AlarmHandover> schedule(
    List<PrayerAlarmRing> rings,
    PrayerAlarmConfig config,
  ) async => absent ? AlarmHandover.refused : super.schedule(rings, config);

  @override
  Future<void> cancelAll({List<String> alarmIds = const []}) async {
    if (cancelThrows) throw StateError('the alarm clock cannot cancel');
    if (!absent) await super.cancelAll(alarmIds: alarmIds);
  }
}

class _NoSounds implements IosAdhanSounds {
  @override
  Future<bool> install() async => false;
}

/// A fake phone: what the app hands it is kept from one start of the app to
/// the next, as a real one keeps its alarms, and each start is a new app over
/// the same phone, with the saved plans of [SavedPlanGate] as it left them.
class NoticePhone {
  /// A phone of [platform] whose clock reads [now].
  NoticePhone({this.platform = TargetPlatform.android, DateTime? now}) {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    debugDefaultTargetPlatformOverride = platform;
    clock = now ?? DateTime(2026, 12, 16, 10);
    plugin.now = () => clock;
    prayers.place = PrayerPlace(30.0444, 31.2357);
    prayers.settings = prayers.settings.copyWith(automaticLocation: false);
    // Only Android has the adhan's own chain.
    adhan.supported = platform == TargetPlatform.android;
  }

  /// The phone's kind.
  final TargetPlatform platform;

  /// The notifications plugin.
  final CountingPlugin plugin = CountingPlugin();

  /// Android's own scheduler of the prayer notices.
  final CountingSoon soon = CountingSoon();

  /// An iPhone's count downs.
  final FakePrayerActivityPlatform activities = FakePrayerActivityPlatform();

  /// The adhan's own chain.
  final ChannelAdhan adhan = ChannelAdhan();

  /// The alarm clock of the prayer alarms.
  final ChannelAlarmClock alarmClock = ChannelAlarmClock();

  /// The saved prayer choices and place.
  final MemoryPrayerRepository prayers = MemoryPrayerRepository();

  /// The saved adhan choices.
  final MemoryAdhanRepository adhanChoices = MemoryAdhanRepository();

  /// The saved app choices (language).
  final MemorySettingsRepository appChoices = MemorySettingsRepository();

  /// The saved prayer alarms.
  final MemoryPrayerAlarmsRepository alarms = MemoryPrayerAlarmsRepository();

  /// The saved fasting reminders.
  final MemoryFastingRepository fasting = MemoryFastingRepository();

  /// The saved adhkar reminders.
  final MemoryRemindersRepository adhkar = MemoryRemindersRepository();

  /// The saved custom reminders.
  final MemoryCustomRemindersRepository custom =
      MemoryCustomRemindersRepository();

  /// The phone's clock.
  late DateTime clock;

  /// What the app's one planner of notices keeps between starts.
  final NoticeStore _store = _MemoryNoticeStore();

  /// The planner every notice goes through, as in the app: it keeps the
  /// iPhone within its 64 and hands the plugin what fits.
  late PlannedReminderScheduler planned;

  /// The time zone the phone says it is in (null: it cannot say).
  String? zone = 'Africa/Cairo';

  /// What the phone says of its surroundings; change it, and the plans made
  /// before are made again.
  String surroundings = 'phone';

  /// The app that is open, if one is.
  ProviderContainer? app;

  /// Closes the app and puts the platform back.
  void close() {
    app?.dispose();
    app = null;
    debugDefaultTargetPlatformOverride = null;
  }

  /// What a start of the app, or of the background re-plan, is given.
  List<Override> _overrides({
    required PrayerSoonResult soonResult,
    required Features features,
    PrayerHadithSource? hadith,
    required bool headless,
    bool location = true,
  }) {
    soon.result = soonResult;
    adhan.absent = headless;
    alarmClock.absent = headless;
    planned = PlannedReminderScheduler(
      inner: plugin,
      store: _store,
      budget: NoticeBudget.forPlatform(platform),
      renewalIds: {PrayerAlertPlan.renewId},
      now: () => clock,
    );
    return [
      planGateProvider.overrideWithValue(
        SavedPlanGate(surroundings: () async => surroundings, now: () => clock),
      ),
      reminderSchedulerProvider.overrideWithValue(planned),
      adhanPlatformProvider.overrideWithValue(adhan),
      prayerSoonPlatformProvider.overrideWithValue(soon),
      prayerActivityPlatformProvider.overrideWithValue(activities),
      prayerAlarmPlatformProvider.overrideWithValue(alarmClock),
      prayerRepositoryProvider.overrideWithValue(prayers),
      prayerAlarmsRepositoryProvider.overrideWithValue(alarms),
      fastingRepositoryProvider.overrideWithValue(fasting),
      remindersRepositoryProvider.overrideWithValue(adhkar),
      customRemindersRepositoryProvider.overrideWithValue(custom),
      settingsRepositoryProvider.overrideWithValue(appChoices),
      adhanRepositoryProvider.overrideWithValue(adhanChoices),
      adhanCatalogSourceProvider.overrideWithValue(FakeAdhanCatalog()),
      voiceStoreProvider.overrideWithValue(FakeVoiceStore()),
      adhkarSourceProvider.overrideWithValue(FakeAdhkarSource()),
      iosAdhanSoundsProvider.overrideWithValue(_NoSounds()),
      placeNameSourceProvider.overrideWithValue(FakePlaceNameSource()),
      if (location)
        locationSourceProvider.overrideWithValue(FakeLocationSource()),
      clockProvider.overrideWithValue(() => clock),
      deviceTimeZoneProvider.overrideWithValue(() async {
        final name = zone;
        if (name == null) throw StateError('No zone');
        return name;
      }),
      prayerHadithSourceProvider.overrideWithValue(
        hadith ?? DiskPrayerHadithSource(),
      ),
      fakeFridayAyah,
      initialFeaturesProvider.overrideWithValue(features),
    ];
  }

  /// Opens the app: a new start over what the phone holds. [soonResult] is
  /// what Android's scheduler answers (`absent` for the engine the audio
  /// service starts without a screen). [every] also opens the other plans.
  Future<ProviderContainer> start({
    PrayerSoonResult soonResult = PrayerSoonResult.taken,
    Features features = Features.all,
    PrayerHadithSource? hadith,
    bool every = false,
    bool headless = false,
  }) async {
    app?.dispose();
    final started = ProviderContainer(
      overrides: _overrides(
        soonResult: soonResult,
        features: features,
        hadith: hadith,
        headless: headless,
      ),
    );
    app = started;
    started.listen(prayerProvider, (_, _) {});
    if (every) {
      started
        ..listen(remindersProvider, (_, _) {})
        ..listen(fastingRemindersProvider, (_, _) {})
        ..listen(occasionRemindersProvider, (_, _) {})
        ..listen(customRemindersProvider, (_, _) {})
        ..listen(prayerAlarmsProvider, (_, _) {})
        ..listen(reminderClockWatcherProvider, (_, _) {});
    }
    await settle();
    return started;
  }

  /// The background re-plan, as Android's job and iOS's refresh run it: no
  /// screen, the saved place, every plan one after the other, over what the
  /// phone holds. The app is closed meanwhile.
  Future<void> background({
    PrayerSoonResult soonResult = PrayerSoonResult.taken,
    Features features = Features.all,
  }) async {
    app?.dispose();
    app = null;
    await replanWithSavedPlace(
      _overrides(
        soonResult: soonResult,
        features: features,
        headless: false,
        location: false,
      ),
    );
    await settle();
    await planned.replan();
  }

  /// Lets every plan the app started finish.
  Future<void> settle() => pumpEventQueue(times: 400);

  /// The prayer notifier of the open app.
  PrayerNotifier get notifier => app!.read(prayerProvider.notifier);

  /// Changes the app's language the way the settings page does.
  Future<void> setLanguage(String code) async {
    final notifier = app!.read(settingsProvider.notifier);
    final current = await app!.read(settingsProvider.future);
    await notifier.save(current.copyWith(localeCode: code));
    await settle();
  }

  /// Every prayer notice the phone holds.
  List<Held> held() => [
    for (final MapEntry(:key, :value) in plugin.once.entries)
      if (PrayerAlertPlan.owns(key))
        Held(
          holder: 'plugin',
          id: key,
          at: value.at,
          title: value.title,
          body: value.body,
          channel: value.channel.id,
          silent: value.silent,
          payload: value.payload,
        ),
    for (final alarm in soon.alarms)
      Held(
        holder: 'native',
        id: alarm.id,
        at: alarm.at,
        title: alarm.title,
        body: alarm.body,
        channel: alarm.channel,
        countdown: alarm.countdown,
        silent: alarm.silent,
        payload: alarm.payload,
        detail: alarm.detail,
      ),
    for (final alarm in adhan.alarms)
      Held(
        holder: 'adhan',
        id: alarm.id,
        at: alarm.at,
        title: alarm.title,
        body: alarm.body,
        channel: 'adhan',
        payload: alarm.payload,
      ),
  ];

  /// The ids held twice (in two places, or twice in one).
  List<int> duplicates() {
    final seen = <int>{};
    return [
      for (final notice in held())
        if (!seen.add(notice.id)) notice.id,
    ];
  }

  /// What the phone holds, as one line for each id: where and how.
  Map<int, String> snapshot() => {
    for (final notice in held()) notice.id: '${notice.holder}|${notice.look}',
  };

  /// Every notice of every chain, by where it is held and its id: the
  /// plugin's one-time and repeating ones, Android's own, the adhan's, the
  /// alarm clock's rings.
  List<({String holder, int id})> everyId() => [
    for (final id in plugin.once.keys) (holder: 'plugin', id: id),
    for (final id in plugin.scheduled.keys) (holder: 'plugin', id: id),
    for (final alarm in soon.alarms) (holder: 'native', id: alarm.id),
    for (final alarm in adhan.alarms) (holder: 'adhan', id: alarm.id),
    for (final ring in alarmClock.rings) (holder: 'alarm clock', id: ring.id),
  ];

  /// The ids held twice, anywhere.
  List<int> everyDuplicate() {
    final seen = <int>{};
    return [
      for (final held in everyId())
        if (!seen.add(held.id)) held.id,
    ];
  }

  /// What the phone holds of every chain, one line for each id: where, when
  /// (when the phone says) and what it says.
  Map<int, String> everySnapshot() => {
    ...snapshot(),
    for (final MapEntry(:key, :value) in plugin.once.entries)
      if (!PrayerAlertPlan.owns(key))
        key:
            'plugin|${value.at.toIso8601String()}|${value.channel.id}|'
            '${value.title}|${value.body}|${value.silent}',
    for (final MapEntry(:key, :value) in plugin.scheduled.entries)
      key:
          'plugin|every day at ${value.minutes}|${plugin.channels[key]?.id}|'
          '${value.title}|${value.body}|${plugin.weekdays[key]}|'
          '${plugin.monthDays[key]}',
    for (final ring in alarmClock.rings)
      ring.id:
          'alarm clock|${ring.at.toIso8601String()}|${ring.key}|'
          '${ring.title}|${ring.noticeAt?.toIso8601String()}',
  };

  /// Whether the phone's native chains hold nothing of the prayers.
  bool get emptyHanded => held().isEmpty;
}
