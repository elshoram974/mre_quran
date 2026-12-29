import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/features/prayer/data/prayer_activity_platform.dart';
import 'package:mre_quran/features/prayer/data/prayer_soon_platform.dart';

import 'adhkar_fixtures.dart';

/// Records the count downs the app hands an iPhone.
class FakePrayerActivityPlatform implements PrayerActivityPlatform {
  /// One whose times are one, two and three seconds in.
  static final PrayerActivity sample = PrayerActivity(
    key: 'fajr:2026-12-16',
    start: DateTime.fromMillisecondsSinceEpoch(1000),
    turn: DateTime.fromMillisecondsSinceEpoch(2000),
    end: DateTime.fromMillisecondsSinceEpoch(3000),
    title: 'title',
    line: 'line',
    afterTitle: 'after',
  );

  /// What the phone says it can do.
  PrayerActivitySupport answer = PrayerActivitySupport.enabled;

  /// Every list handed over.
  final List<List<PrayerActivity>> plans = [];

  /// Whether handing one over fails.
  bool fails = false;

  @override
  Future<PrayerActivitySupport> support() async => answer;

  @override
  Future<void> plan(
    List<PrayerActivity> activities, {
    required bool rtl,
    required bool arabicDigits,
  }) async {
    if (fails) throw StateError('No count downs');
    plans.add(activities);
  }
}

/// Records the prayer notices the app hands to the platform.
class FakePrayerSoonPlatform implements PrayerSoonPlatform {
  /// The reminders as last scheduled.
  List<PrayerSoonAlarm> alarms = [];

  /// The config they were scheduled with.
  PrayerSoonConfig? config;

  /// How many times they were all removed.
  int cancels = 0;

  /// What the fake platform does with the notices: [PrayerSoonResult.taken],
  /// or as if the call failed, or as if no channel answered.
  PrayerSoonResult result = PrayerSoonResult.taken;

  /// The countdown reminders as last scheduled.
  List<PrayerSoonAlarm> get countdowns =>
      alarms.where((alarm) => alarm.countdown).toList();

  /// The plain notices as last scheduled.
  List<PrayerSoonAlarm> get plain =>
      alarms.where((alarm) => !alarm.countdown).toList();

  @override
  Future<PrayerSoonResult> schedule(
    List<PrayerSoonAlarm> alarms,
    PrayerSoonConfig config,
  ) async {
    if (result != PrayerSoonResult.taken) return result;
    this.alarms = alarms;
    this.config = config;
    return PrayerSoonResult.taken;
  }

  @override
  Future<void> cancelAll() async {
    cancels++;
    alarms = [];
  }
}

/// Every prayer notice without a countdown that was handed over: to the
/// notifications plugin ([scheduler]), and on Android to the app's own
/// scheduler ([soon]), by id, in the plugin's terms.
Map<int, OnceNotice> handedOver(
  FakeReminderScheduler scheduler,
  FakePrayerSoonPlatform soon,
) => {
  ...scheduler.once,
  for (final alarm in soon.plain)
    alarm.id: (
      at: alarm.at,
      title: alarm.title,
      body: alarm.body,
      payload: alarm.payload!,
      channel: ReminderChannel.values.firstWhere(
        (channel) => channel.id == alarm.channel,
      ),
      // Android's own scheduler arms each to the minute, as it arms one at
      // a time and a late one would hold back the rest.
      exact: true,
      silent: alarm.silent!,
      settingsLabel: soon.config?.settingsLabel,
    ),
};
