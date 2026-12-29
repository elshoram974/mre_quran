import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../diagnostics/app_logger.dart';
import 'reminder_payload.dart';

/// Where a notification is grouped in the system settings. Each channel has its
/// own sound and importance, which the person can change there.
///
/// Every channel is made at high importance, so each notice shows as a banner
/// on top of the screen, the app open or not. A channel keeps the importance
/// and sound it was made with, so the ids change when either does: the old ones
/// are in [ReminderChannel.legacyIds] and are removed.
///
/// A channel with a sound of its own plays a voice or birdsong
/// (`docs/AUDIO_SOURCES.md`); the others the phone's notification sound. No
/// bells or instruments.
enum ReminderChannel {
  /// Adhkar reminders.
  adhkar('adhkar_reminders_v2'),

  /// The alert at a prayer time, when the adhan does not play.
  prayer('prayer_time'),

  /// The reminder a while before a prayer time, in a channel for each prayer
  /// (and the Friday prayer), because its voice says that prayer's name:
  /// «اقتربت صلاة الظهر». A channel keeps the sound it was made with, so each
  /// has its own, and none has the old id `prayer_soon`.
  prayerSoonFajr('prayer_soon_fajr_v2', sound: 'prayer_near_fajr'),

  /// The reminder before Dhuhr.
  prayerSoonDhuhr('prayer_soon_dhuhr_v2', sound: 'prayer_near_dhuhr'),

  /// The reminder before the Friday prayer.
  prayerSoonJumuah('prayer_soon_jumuah_v2', sound: 'prayer_near_jumuah'),

  /// The reminder before Asr.
  prayerSoonAsr('prayer_soon_asr_v2', sound: 'prayer_near_asr'),

  /// The reminder before Maghrib.
  prayerSoonMaghrib('prayer_soon_maghrib_v2', sound: 'prayer_near_maghrib'),

  /// The reminder before Isha.
  prayerSoonIsha('prayer_soon_isha_v2', sound: 'prayer_near_isha'),

  /// The reminder, the evening before, of a day it is sunnah to fast.
  fasting('fasting_reminders_v2'),

  /// The reminder, the evening before, of an occasion of the Hijri year.
  occasions('occasion_reminders'),

  /// The reminders the person made for themselves.
  custom('custom_reminders_v2'),

  /// The notice at the iqama, a set time after the adhan, with its phrase.
  iqama('prayer_iqama', sound: 'iqama_phrase'),

  /// The count down from the adhan to the iqama (Android). It has no sound:
  /// the adhan is playing when it comes.
  iqamaCountdown('prayer_iqama_countdown'),

  /// An alarm the person set before or after a prayer, where the phone
  /// cannot ring it as an alarm clock (iOS): a notice that cuts through
  /// Focus.
  alarm('prayer_alarm'),

  /// The notice at sunrise, when Fajr's time ends, with birdsong.
  sunrise('sunrise_birds', sound: 'sunrise_birds');

  const ReminderChannel(this.id, {this.sound});

  /// Channel id on Android.
  final String id;

  /// The name of the sound the channel plays, or null for the phone's own
  /// notification sound: the raw resource of that name on Android, the file
  /// `<name>.caf` in `Library/Sounds` on iOS.
  final String? sound;

  /// The name of [sound] as an iOS notification plays it, or null for the
  /// phone's own.
  String? get iosSound => sound == null ? null : '$sound.caf';

  /// The id of the channel the reminder before a prayer used before it had a
  /// voice.
  static const String legacyPrayerSoonId = 'prayer_soon';

  /// The ids of channels no longer used: [legacyPrayerSoonId], the channels
  /// made at default importance, which showed no banner, and those of the
  /// builds that gave the notices made-up tones and the hadith a notice of its
  /// own. They are removed, so the phone's settings show the channels in use
  /// only.
  static const List<String> legacyIds = [
    legacyPrayerSoonId,
    'adhkar_reminders',
    'prayer_soon_fajr',
    'prayer_soon_dhuhr',
    'prayer_soon_jumuah',
    'prayer_soon_asr',
    'prayer_soon_maghrib',
    'prayer_soon_isha',
    'fasting_reminders',
    'custom_reminders',
    'prayer_time_v2',
    'adhkar_reminders_v3',
    'fasting_reminders_v3',
    'custom_reminders_v3',
    'prayer_hadith_v1',
    'prayer_hadith_v2',
  ];

  /// Whether this is one of the reminders before a prayer.
  bool get isPrayerSoon => name.startsWith('prayerSoon');

  /// What the settings button of a notification of this channel opens: the
  /// prayer times, where the prayers' alerts are chosen, or the reminders.
  String get settings => switch (this) {
    adhkar || fasting || custom => ReminderPayload.remindersSettings,
    _ => ReminderPayload.prayerSettings,
  };

  /// The iOS category of its notifications, which carries that button.
  String get iosCategory => switch (this) {
    adhkar || fasting || custom => 'reminders',
    _ => 'prayer',
  };
}

/// Schedules local notifications on the device.
abstract interface class ReminderScheduler {
  /// Payload of the notification that launched the app, or null.
  String? get launchPayload;

  /// Payloads of notifications tapped while the app runs.
  Stream<String> get taps;

  /// Asks the person to allow notifications. Returns whether they are allowed.
  /// Call it only from an action the person took.
  Future<bool> requestPermission();

  /// Whether the phone lets notifications show, without asking.
  Future<bool> isAllowed();

  /// Whether alarms may fire at the exact minute. Always true off Android.
  Future<bool> canScheduleExact();

  /// Opens the system page where the person may allow exact alarms. Returns
  /// whether they are allowed afterwards. Call it only from an action the
  /// person took.
  Future<bool> requestExact();

  /// Fires a notification every day at [minutes] after midnight, local time;
  /// with [weekday] (1 Monday to 7 Sunday, as `DateTime.weekday`), once a week
  /// on that day; with [dayOfMonth] (1 to 28, so every month has it), once a
  /// month on that day. It comes in [channel]. Replaces any reminder with the
  /// same [id]. With
  /// [settingsLabel], it has a button of that name that opens the reminders'
  /// settings.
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
  });

  /// Shows a notification once, at the local time [at]. Replaces any reminder
  /// with the same [id]. With [exact] it fires on the minute when exact alarms
  /// are allowed, and a little late otherwise. On iOS, [iosSound] names a
  /// sound in the app's `Library/Sounds` to play with it (30 seconds at
  /// most), and a prayer's alerts come through Focus ("Time Sensitive").
  ///
  /// With [silent], it makes no sound or vibration.
  ///
  /// With [settingsLabel], it has a button of that name that opens the
  /// settings of what it reminds of (see [ReminderChannel.settings]).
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
  });

  /// Removes the reminder [id], if any.
  Future<void> cancel(int id);

  /// The ids of the reminders still to come.
  Future<Set<int>> pendingIds();
}

/// [ReminderScheduler] over `flutter_local_notifications`.
///
/// Reminders use inexact alarms: a daily reminder does not need to the second,
/// and exact alarms need a permission Google Play restricts. The system may
/// shift one by a few minutes.
class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler._(
    this._plugin,
    this._tapController,
    this.launchPayload,
    this._installSounds,
  );

  /// Starts the plugin. Asks for no permission. [settingsLabel] and
  /// [skipAlarmLabel] give the names of the notifications' settings button and
  /// of the «upcoming alarm» notice's dismiss button, which iOS takes once, at
  /// start-up, in the app's language then. [installSounds] puts the
  /// notifications' sounds where iOS finds them; it runs before the first
  /// notice is given to an iPhone, and says whether it did.
  static Future<LocalReminderScheduler> create({
    Future<String?> Function()? settingsLabel,
    Future<String?> Function()? skipAlarmLabel,
    Future<bool> Function()? installSounds,
  }) async {
    final plugin = FlutterLocalNotificationsPlugin();
    String? pendingTap;
    late final StreamController<String> taps;
    taps = StreamController<String>.broadcast(
      onListen: () {
        final payload = pendingTap;
        pendingTap = null;
        if (payload != null) taps.add(payload);
      },
    );
    void deliver(String payload) {
      if (taps.hasListener) {
        taps.add(payload);
      } else {
        pendingTap = payload;
      }
    }

    var opened = false;
    String? launchPayload;
    // A tap that makes Android rebuild the screen from its saved state comes
    // both as a tap and as what opened the app (D-201): it is one tap.
    var starting = true;
    final early = <String>{};
    try {
      Future<String?> initialize() async {
        final label = await settingsLabel?.call();
        final skipLabel = await skipAlarmLabel?.call();
        await plugin.initialize(
          settings: InitializationSettings(
            android: const AndroidInitializationSettings(
              '@drawable/ic_stat_mre',
            ),
            iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false,
              notificationCategories: [
                if (label != null)
                  // One category for each place a settings button opens.
                  for (final MapEntry(key: category, value: settings) in {
                    for (final channel in ReminderChannel.values)
                      channel.iosCategory: channel.settings,
                  }.entries)
                    DarwinNotificationCategory(
                      category,
                      actions: [
                        DarwinNotificationAction.plain(
                          settings,
                          label,
                          options: {DarwinNotificationActionOption.foreground},
                        ),
                      ],
                    ),
                if (skipLabel != null)
                  DarwinNotificationCategory(
                    ReminderPayload.upcomingAlarmCategory,
                    actions: [
                      // In the foreground: only the app can take the ring out.
                      DarwinNotificationAction.plain(
                        ReminderPayload.skipAlarmAction,
                        skipLabel,
                        options: {DarwinNotificationActionOption.foreground},
                      ),
                    ],
                  ),
              ],
            ),
          ),
          onDidReceiveNotificationResponse: (response) {
            final payload = _payloadOf(response);
            if (payload == null || payload.isEmpty) return;
            if (starting) early.add(payload);
            deliver(payload);
          },
        );
        // Not waited for: the first frame must not wait for a clean-up.
        unawaited(_removeOldChannels(plugin));
        final launch = await plugin.getNotificationAppLaunchDetails();
        starting = false;
        if (launch != null && launch.didNotificationLaunchApp) {
          final response = launch.notificationResponse;
          final payload = response == null ? null : _payloadOf(response);
          if (early.contains(payload)) {
            // Held for a listener: said as what opened the app instead.
            if (!opened && pendingTap == payload) pendingTap = null;
          } else if (opened && payload != null) {
            deliver(payload);
          }
          return payload;
        }
        return null;
      }

      launchPayload = await initialize().timeout(
        const Duration(seconds: 2),
        onTimeout: () {
          opened = true;
          return null;
        },
      );
    } on Object catch (error) {
      AppLogger.debug('Notifications unavailable: ${error.runtimeType}');
    }
    return LocalReminderScheduler._(plugin, taps, launchPayload, installSounds);
  }

  /// The channels no longer used ([ReminderChannel.legacyIds]) cannot be
  /// given a sound or a banner: they are removed, and the channels in use are
  /// made when first notified on.
  static Future<void> _removeOldChannels(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    for (final id in ReminderChannel.legacyIds) {
      try {
        await android.deleteNotificationChannel(channelId: id);
      } on Object catch (error) {
        AppLogger.debug('Old channel not removed: ${error.runtimeType}');
      }
    }
  }

  final Future<bool> Function()? _installSounds;
  Future<bool>? _soundsInstalled;

  /// Puts the sounds in place once; a failure is tried again next time, and
  /// until then iOS plays its own sound.
  Future<void> _ensureSounds() async {
    final install = _installSounds;
    if (install == null || defaultTargetPlatform != TargetPlatform.iOS) return;
    if (!await (_soundsInstalled ??= install())) _soundsInstalled = null;
  }

  /// What a tap opens: the settings, for the settings button; else what
  /// the notification points at.
  static String? _payloadOf(NotificationResponse response) {
    final action = response.actionId;
    final payload = response.payload;
    if (action == ReminderPayload.skipAlarmAction && payload != null) {
      return ReminderPayload.skipAlarm(payload);
    }
    return action != null && ReminderPayload.isSettings(action)
        ? action
        : response.payload;
  }

  /// The settings button of a notification of [channel], named [label].
  static AndroidNotificationAction _settingsButton(
    ReminderChannel channel,
    String label,
  ) => AndroidNotificationAction(
    channel.settings,
    label,
    showsUserInterface: true,
  );

  /// The Android channel a notice comes in: a channel keeps the sound it was
  /// made with, so each [voice] has its own, named for what it says. The
  /// phone's code removes those no reminder uses any more.
  @visibleForTesting
  static String channelId(ReminderChannel channel, String? voice) =>
      voice == null
      ? channel.id
      : '${channel.id}_voice_${ReminderPayload.notificationId(voice)}';

  static String _channelName(String name, String title, String? voice) =>
      voice == null ? name : '$name · $title';

  static AndroidNotificationSound? _sound(
    ReminderChannel channel,
    String? voice,
  ) {
    if (voice != null) return UriAndroidNotificationSound(voice);
    final sound = channel.sound;
    return sound == null ? null : RawResourceAndroidNotificationSound(sound);
  }

  /// The first time a repeating reminder comes after [now], in [now]'s time
  /// zone: at [minutes] after midnight, on the next [weekday] (1 Monday to 7
  /// Sunday) or [dayOfMonth] when one is given.
  ///
  /// Days are counted on the calendar, never as 24 hours, so a day when the
  /// clocks change (23 or 25 hours long) keeps the time. A day on which the
  /// time does not exist, in the hour skipped when the clocks go forward, is
  /// passed over: the system repeats the first firing's hour and minute, so a
  /// first firing moved into the next hour would move every one after it.
  static tz.TZDateTime firstFiring(
    tz.TZDateTime now, {
    required int minutes,
    int? weekday,
    int? dayOfMonth,
  }) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    tz.TZDateTime on(int month, int day) =>
        tz.TZDateTime(now.location, now.year, month, day, hour, minute);
    bool fits(tz.TZDateTime at) =>
        at.isAfter(now) && at.hour == hour && at.minute == minute;
    if (dayOfMonth != null) {
      // A year and a month always holds a month whose day has the time.
      for (var month = now.month; month <= now.month + 13; month++) {
        if (on(month, dayOfMonth) case final at when fits(at)) return at;
      }
      return on(now.month + 1, dayOfMonth);
    }
    // Two weeks always hold a day, on the weekday, that has the time.
    for (var day = now.day; day <= now.day + 14; day++) {
      final at = on(now.month, day);
      if ((weekday == null || at.weekday == weekday) && fits(at)) return at;
    }
    return on(now.month, now.day + 1);
  }

  /// A time zone to plan in when the device's cannot be read: [last], the
  /// last one read, while it still keeps the device's offsets from UTC, else
  /// one of the database's that keeps them over the coming year, else [last]
  /// or UTC. [offsetAt] gives the device's offset at a moment; Dart reads it
  /// from the system, which knows the offsets but not the zone's name.
  @visibleForTesting
  static tz.Location zoneLike(
    DateTime now, {
    tz.Location? last,
    Duration Function(DateTime moment)? offsetAt,
  }) {
    final offset =
        offsetAt ?? ((DateTime moment) => moment.toLocal().timeZoneOffset);
    // A moment in each week of the coming year catches the summer time.
    final moments = [
      for (var week = 0; week <= 52; week++)
        DateTime.utc(now.year, now.month, now.day + 7 * week, 12),
    ];
    bool keeps(tz.Location zone) => moments.every(
      (moment) =>
          zone.timeZone(moment.millisecondsSinceEpoch).offset == offset(moment),
    );
    if (last != null && keeps(last)) return last;
    for (final zone in tz.timeZoneDatabase.locations.values) {
      if (keeps(zone)) return zone;
    }
    return last ?? tz.UTC;
  }

  final FlutterLocalNotificationsPlugin _plugin;
  final StreamController<String> _tapController;

  /// How long a reading of the device's time zone serves before it is read
  /// again: one planning pass makes many calls in a burst and reads it once,
  /// and the next pass, seconds or days later, reads it afresh.
  static const Duration _zoneLasts = Duration(seconds: 2);
  final Stopwatch _zoneAge = Stopwatch();
  Future<void>? _zoneRead;

  /// The zone last read from the device, or null before the first good read.
  tz.Location? _deviceZone;
  bool _zoneFailureReported = false;

  @override
  final String? launchPayload;

  @override
  Stream<String> get taps => _tapController.stream;

  @override
  Future<bool> requestPermission() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(alert: true, sound: true) ?? false;
    } on Object catch (error) {
      AppLogger.debug('Notification permission failed: ${error.runtimeType}');
      return false;
    }
  }

  @override
  Future<bool> isAllowed() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.areNotificationsEnabled() ?? true;
      }
      return !await _refusedByIos();
    } on Object catch (error) {
      AppLogger.debug('Notification state unreadable: ${error.runtimeType}');
      // Not known to be off: nothing is said.
      return true;
    }
  }

  // iOS throws for every notification set while it may not show any, as it is
  // until the person is asked. The next re-plan after they say yes sets them.
  Future<bool> _refusedByIos() async {
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios == null) return false;
    return (await ios.checkPermissions())?.isEnabled == false;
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
  }) async {
    if (await _refusedByIos()) return;
    await _ensureZone();
    await _ensureSounds();
    final first = firstFiring(
      tz.TZDateTime.now(tz.local),
      minutes: minutes,
      weekday: weekday,
      dayOfMonth: dayOfMonth,
    );
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: first,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId(channel, voice),
          _channelName(channelName, title, voice),
          // A banner on top of the screen, the app open or not.
          importance: Importance.high,
          priority: Priority.high,
          sound: _sound(channel, voice),
          actions: settingsLabel == null
              ? null
              : [_settingsButton(channel, settingsLabel)],
        ),
        // Shown as a banner with the app open too.
        iOS: DarwinNotificationDetails(
          sound: voice ?? channel.iosSound,
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: true,
          categoryIdentifier: settingsLabel == null
              ? null
              : channel.iosCategory,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: dayOfMonth != null
          ? DateTimeComponents.dayOfMonthAndTime
          : weekday == null
          ? DateTimeComponents.time
          : DateTimeComponents.dayOfWeekAndTime,
      payload: payload,
    );
  }

  @override
  Future<bool> canScheduleExact() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    try {
      return await android.canScheduleExactNotifications() ?? false;
    } on Object catch (error) {
      AppLogger.debug('Exact alarm check failed: ${error.runtimeType}');
      return false;
    }
  }

  @override
  Future<bool> requestExact() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    try {
      return await android.requestExactAlarmsPermission() ?? false;
    } on Object catch (error) {
      AppLogger.debug('Exact alarm request failed: ${error.runtimeType}');
      return false;
    }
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
  }) async {
    if (await _refusedByIos()) return;
    await _ensureSounds();
    final urgent =
        channel == ReminderChannel.prayer ||
        channel == ReminderChannel.iqama ||
        channel == ReminderChannel.alarm;
    final prayer = urgent || channel.isPrayerSoon;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: momentOf(at),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId(channel, voice),
          _channelName(channelName, title, voice),
          // A banner on top of the screen, the app open or not.
          importance: Importance.high,
          priority: Priority.high,
          silent: silent,
          sound: _sound(channel, voice),
          // A long body reads whole when the notification is opened.
          styleInformation: BigTextStyleInformation(body),
          actions: [
            if (settingsLabel != null) _settingsButton(channel, settingsLabel),
          ],
        ),
        // Shown as a banner with the app open too.
        iOS: DarwinNotificationDetails(
          // A sound named here plays whatever presentSound says, so a silent
          // notice names none.
          sound: silent ? null : voice ?? iosSound ?? channel.iosSound,
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: !silent,
          interruptionLevel: prayer ? InterruptionLevel.timeSensitive : null,
          categoryIdentifier: ReminderPayload.isUpcomingAlarm(payload)
              ? ReminderPayload.upcomingAlarmCategory
              : settingsLabel == null
              ? null
              : channel.iosCategory,
        ),
      ),
      androidScheduleMode: exact && await canScheduleExact()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<Set<int>> pendingIds() async => {
    for (final request in await _plugin.pendingNotificationRequests())
      request.id,
  };

  /// [at] as a one-time notice is handed to the phone: the moment itself, in
  /// UTC. Given in the device's zone, the phone would read the hour with its
  /// own rules for that zone, which may be newer than the app's database, and
  /// ring at another moment.
  @visibleForTesting
  static tz.TZDateTime momentOf(DateTime at) => tz.TZDateTime.from(at, tz.UTC);

  /// Makes [tz.local] the device's time zone, read again for each planning
  /// pass: the person may have travelled, or changed the zone, since the last.
  Future<void> _ensureZone() {
    final read = _zoneRead;
    if (read != null && _zoneAge.elapsed < _zoneLasts) return read;
    _zoneAge
      ..reset()
      ..start();
    return _zoneRead = _readZone();
  }

  Future<void> _readZone() async {
    _loadZones();
    try {
      final name = await readDeviceTimeZone();
      final zone = tz.getLocation(name);
      _deviceZone = zone;
      if (tz.local.name != zone.name) tz.setLocalLocation(zone);
    } on Object catch (error, stack) {
      // Never UTC unnoticed: a daily reminder would come hours off. The last
      // zone read, or one with the device's offsets, stands in.
      final zone = zoneLike(DateTime.now(), last: _deviceZone);
      if (tz.local.name != zone.name) tz.setLocalLocation(zone);
      final kept = identical(zone, _deviceZone);
      AppLogger.debug(
        'Time zone unreadable (${error.runtimeType}); planning in '
        '${kept ? 'the last zone read' : 'a zone with the same offsets'}',
      );
      if (!_zoneFailureReported) {
        _zoneFailureReported = true;
        AppLogger.recovered(error, stack, 'Time zone unreadable');
      }
    }
  }
}

/// Whether the time zone database is loaded; once is enough.
bool _zonesLoaded = false;

void _loadZones() {
  if (_zonesLoaded) return;
  tzdata.initializeTimeZones();
  _zonesLoaded = true;
}

/// The device's time zone, by its IANA name (`Africa/Cairo`). Throws when the
/// platform cannot say.
Future<String> readDeviceTimeZone() async =>
    (await FlutterTimezone.getLocalTimezone()).identifier;
