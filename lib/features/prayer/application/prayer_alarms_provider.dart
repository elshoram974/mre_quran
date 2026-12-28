import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener, Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/notifications/plan_gate.dart';
import '../../../core/notifications/reminder_payload.dart';
import '../../../core/notifications/reminder_scheduler.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../data/prayer_alarm_platform.dart';
import '../data/prayer_alarms_repository.dart';
import '../domain/prayer_alarm.dart';
import 'prayer_provider.dart';

/// Provides the store of the prayer alarms. Tests override it.
final prayerAlarmsRepositoryProvider = Provider<PrayerAlarmsRepository>(
  (ref) => LocalPrayerAlarmsRepository(SharedPreferencesAsync()),
);

/// Provides Android's own alarm clock for the prayer alarms. Tests override
/// it.
final prayerAlarmPlatformProvider = Provider<PrayerAlarmPlatform>(
  (ref) => const ChannelPrayerAlarmPlatform(),
);

/// The prayer alarms the person set, in the order they were set.
final prayerAlarmsProvider =
    AsyncNotifierProvider<PrayerAlarmsNotifier, List<PrayerAlarm>>(
      PrayerAlarmsNotifier.new,
    );

/// The choices every prayer alarm shares: snooze, volume buttons, vibration.
final prayerAlarmOptionsProvider =
    AsyncNotifierProvider<PrayerAlarmOptionsNotifier, PrayerAlarmOptions>(
      PrayerAlarmOptionsNotifier.new,
    );

/// Owns the choices every prayer alarm shares, and sets the alarms again
/// when they change, since the phone keeps them with each ring.
class PrayerAlarmOptionsNotifier extends AsyncNotifier<PrayerAlarmOptions> {
  @override
  Future<PrayerAlarmOptions> build() =>
      ref.read(prayerAlarmsRepositoryProvider).loadOptions();

  /// Saves [next] and sets the alarms again with it.
  Future<void> save(PrayerAlarmOptions next) async {
    final previous = state.value;
    state = AsyncData(next);
    try {
      await ref.read(prayerAlarmsRepositoryProvider).saveOptions(next);
      await ref.read(prayerAlarmsProvider.notifier).reschedule();
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm options failed: ${error.runtimeType}');
      if (previous != null) state = AsyncData(previous);
    }
  }
}

/// Whether a ringing alarm may fill the screen (always true off Android 14).
/// Asked again when the app comes back, for the person may have allowed it in
/// the phone's settings meanwhile.
final alarmFillsScreenProvider =
    AsyncNotifierProvider.autoDispose<AlarmFillsScreen, bool>(
      AlarmFillsScreen.new,
    );

/// Owns [alarmFillsScreenProvider].
class AlarmFillsScreen extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    final lifecycle = AppLifecycleListener(
      onResume: () => unawaited(_refresh()),
    );
    ref.onDispose(lifecycle.dispose);
    return ref.read(prayerAlarmPlatformProvider).canFillScreen();
  }

  Future<void> _refresh() async {
    final allowed = await ref.read(prayerAlarmPlatformProvider).canFillScreen();
    if (ref.mounted) state = AsyncData(allowed);
  }
}

/// Whether the phone lets the app show notifications (a ringing alarm needs
/// them for its screen and its buttons). Asked again when the app comes back,
/// for the person may have allowed them in the phone's settings meanwhile.
final alarmNotificationsAllowedProvider =
    AsyncNotifierProvider.autoDispose<AlarmNotificationsAllowed, bool>(
      AlarmNotificationsAllowed.new,
    );

/// Owns [alarmNotificationsAllowedProvider].
class AlarmNotificationsAllowed extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    final lifecycle = AppLifecycleListener(
      onResume: () => unawaited(_refresh()),
    );
    ref.onDispose(lifecycle.dispose);
    return ref.read(prayerAlarmPlatformProvider).canNotify();
  }

  Future<void> _refresh() async {
    final allowed = await ref.read(prayerAlarmPlatformProvider).canNotify();
    if (ref.mounted) state = AsyncData(allowed);
  }

  /// Asks for the permission where the phone still asks; where it no longer
  /// does (the person refused for good), opens the app's notification
  /// settings. Call it from the person's tap.
  Future<void> allow() async {
    final granted = await ref
        .read(reminderSchedulerProvider)
        .requestPermission();
    if (!ref.mounted) return;
    if (granted) {
      state = const AsyncData(true);
      // The alarms the person set while it was off may be planned now.
      unawaited(ref.read(prayerAlarmsProvider.notifier).reschedule());
      return;
    }
    await ref.read(prayerAlarmPlatformProvider).openNotificationSettings();
  }
}

/// What the phone's alarm clock does for the prayer alarms.
@immutable
class PrayerAlarmAbilities {
  /// Creates the abilities.
  const PrayerAlarmAbilities({
    required this.ringsAsAlarm,
    required this.phoneTones,
    required this.volumeKeys,
    required this.vibration,
    this.extras = false,
  });

  /// Whether the alarms ring as the phone's alarm clock (Android, iOS 26 and
  /// later); else they come as notices.
  final bool ringsAsAlarm;

  /// Whether the person may pick one of the phone's own sounds (Android: iOS
  /// lets no app use them).
  final bool phoneTones;

  /// Whether the app chooses what the volume buttons do (Android: on iOS the
  /// system does).
  final bool volumeKeys;

  /// Whether the app chooses vibration (Android: on iOS the system does).
  final bool vibration;

  /// Whether there are the app's further tones, sound files, the volume, the
  /// rise, the ring's length and the trial (see
  /// [PrayerAlarmPlatform.hasExtras]).
  final bool extras;
}

/// What the phone's alarm clock does here, for the pages to offer only that.
final prayerAlarmAbilitiesProvider = FutureProvider<PrayerAlarmAbilities>((
  ref,
) async {
  final ringsAsAlarm = await ref
      .read(prayerAlarmPlatformProvider)
      .isSupported();
  final android = defaultTargetPlatform == TargetPlatform.android;
  return PrayerAlarmAbilities(
    ringsAsAlarm: ringsAsAlarm,
    phoneTones: ringsAsAlarm && android,
    volumeKeys: ringsAsAlarm && android,
    vibration: ringsAsAlarm && android,
    extras:
        ringsAsAlarm &&
        android &&
        await ref.read(prayerAlarmPlatformProvider).hasExtras(),
  );
});

/// What saving an alarm came to.
enum AlarmSaveResult {
  /// Saved.
  saved,

  /// The person did not allow notifications, so it was saved switched off.
  permissionDenied,

  /// The person has set as many as are allowed.
  refused,
}

/// The single rings still to come that the person dismissed from their
/// «upcoming alarm» notice, by key, with the moment of each. Read again when
/// the app comes back, for the notice's button is pressed outside it.
final skippedRingsProvider =
    AsyncNotifierProvider.autoDispose<SkippedRings, Map<String, DateTime>>(
      SkippedRings.new,
    );

/// Owns [skippedRingsProvider].
class SkippedRings extends AsyncNotifier<Map<String, DateTime>> {
  @override
  Future<Map<String, DateTime>> build() async {
    final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
    ref.onDispose(lifecycle.dispose);
    final platform = ref.read(prayerAlarmPlatformProvider);
    final repository = ref.read(prayerAlarmsRepositoryProvider);
    return {...await platform.skipped(), ...await repository.loadSkipped()};
  }
}

/// Owns the prayer alarms, and keeps the phone's alarms in step with them,
/// with the prayer times and with the place.
class PrayerAlarmsNotifier extends AsyncNotifier<List<PrayerAlarm>> {
  PrayerAlarmsRepository get _repository =>
      ref.read(prayerAlarmsRepositoryProvider);
  ReminderScheduler get _scheduler => ref.read(reminderSchedulerProvider);

  @override
  Future<List<PrayerAlarm>> build() async {
    // A language change rebuilds this, so the words rung follow it.
    ref.watch(
      settingsProvider.select((value) => value.value?.localeCode ?? 'ar'),
    );
    // The prayer times moving (a new place, method or offset) moves the
    // alarms set by them.
    ref.listen(prayerProvider, (previous, next) {
      final before = previous?.value;
      final after = next.value;
      if (after == null ||
          (before?.place == after.place &&
              before?.settings == after.settings)) {
        return;
      }
      unawaited(reschedule(ifChanged: true));
    });
    ref.listen(featuresProvider, (previous, next) {
      if (previous?.has(AppFeature.prayerAlarms) !=
          next.has(AppFeature.prayerAlarms)) {
        unawaited(reschedule(ifChanged: true));
      }
    });
    // iOS alarms allowed in the phone's settings are taken up on the way back;
    // nothing is planned again when nothing changed.
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final lifecycle = AppLifecycleListener(
        onResume: () => unawaited(reschedule(ifChanged: true)),
      );
      ref.onDispose(lifecycle.dispose);
    }
    final alarms = await _repository.load();
    if (alarms.any((alarm) => alarm.enabled)) {
      unawaited(Future(() => _plan(alarms, ifChanged: true)));
    }
    return alarms;
  }

  /// Whether the person may set another alarm.
  bool get canAdd => (state.value?.length ?? 0) < PrayerAlarm.maxAlarms;

  /// Saves [alarm]: a new one when no alarm has its id, else it replaces that
  /// one. One that rings asks for the notification permission first, so call
  /// it from the person's tap; without it the alarm is kept but off.
  Future<AlarmSaveResult> save(PrayerAlarm alarm) async {
    final current = state.value;
    if (current == null) return AlarmSaveResult.refused;
    final exists = current.any((item) => item.id == alarm.id);
    if (!exists && current.length >= PrayerAlarm.maxAlarms) {
      return AlarmSaveResult.refused;
    }
    var clean = alarm;
    var result = AlarmSaveResult.saved;
    if (clean.enabled && !await _scheduler.requestPermission()) {
      clean = clean.copyWith(enabled: false);
      result = AlarmSaveResult.permissionDenied;
    }
    // Where the phone asks (iOS), for its alarm clock too. Without it the
    // alarm still comes, as a notice.
    if (clean.enabled) {
      await ref.read(prayerAlarmPlatformProvider).requestPermission();
    }
    if (clean.enabled &&
        current.any((item) => item.id == clean.id && !item.enabled)) {
      await _liftSkips(clean.id);
    }
    await _apply([
      if (exists)
        for (final item in current) item.id == clean.id ? clean : item
      else ...[...current, clean],
    ]);
    return result;
  }

  /// Turns the alarm [id] on or off. Turning it on asks for the notification
  /// permission first, so call it from the person's tap. Returns whether it
  /// is on afterwards.
  Future<bool> setEnabled(String id, bool enabled) async {
    final current = state.value;
    final alarm = current?.where((item) => item.id == id).firstOrNull;
    if (current == null || alarm == null) return false;
    if (enabled && !await _scheduler.requestPermission()) return false;
    if (enabled) {
      await ref.read(prayerAlarmPlatformProvider).requestPermission();
      // Switched on again, nothing of it stays dismissed.
      await _liftSkips(id);
    }
    await _apply([
      for (final item in current)
        item.id == id ? item.copyWith(enabled: enabled) : item,
    ]);
    return enabled;
  }

  /// Deletes the alarm [id].
  Future<void> remove(String id) async {
    final current = state.value;
    if (current == null) return;
    await _liftSkips(id);
    await _apply([
      for (final item in current)
        if (item.id != id) item,
    ]);
  }

  /// Dismisses the one ring [key] due at [at], and no other: the button of the
  /// app's own notice (iOS). Android's notice does it by itself.
  Future<void> skip(String key, DateTime at) async {
    final alarms = await future;
    final now = ref.read(clockProvider)();
    if (!at.isAfter(now)) return;
    await _repository.saveSkipped({
      ...await _repository.loadSkipped(),
      key: at,
    });
    await _plan(alarms);
    if (ref.mounted) ref.invalidate(skippedRingsProvider);
  }

  /// Sets the dismissed ring [key] again.
  Future<void> turnBackOn(String key) async {
    await _unskip((other) => other == key);
    await reschedule();
    if (ref.mounted) ref.invalidate(skippedRingsProvider);
  }

  Future<void> _liftSkips(String id) async {
    await _unskip((key) => key.startsWith(AlarmRing.keyPrefix(id)));
    if (ref.mounted) ref.invalidate(skippedRingsProvider);
  }

  Future<void> _unskip(bool Function(String key) matching) async {
    try {
      final platform = ref.read(prayerAlarmPlatformProvider);
      for (final key in (await platform.skipped()).keys) {
        if (matching(key)) await platform.unskip(key);
      }
      final own = await _repository.loadSkipped();
      if (own.keys.any(matching)) {
        await _repository.saveSkipped({
          for (final MapEntry(:key, :value) in own.entries)
            if (!matching(key)) key: value,
        });
      }
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm unskip failed: ${error.runtimeType}');
    }
  }

  /// Sets the phone's alarms again from the saved ones. With [ifChanged],
  /// only when they differ from what the phone holds.
  Future<void> reschedule({bool ifChanged = false}) async {
    final alarms = await future;
    await _plan(alarms, ifChanged: ifChanged);
  }

  Future<void> _apply(List<PrayerAlarm> next) async {
    final previous = state.value;
    state = AsyncData(next);
    try {
      await _repository.save(next);
      await _plan(next);
      // The sound files of alarms removed or changed go.
      await ref.read(prayerAlarmPlatformProvider).keepTones([
        for (final alarm in next)
          if (alarm.tone.source == AlarmToneSource.file) alarm.tone.uri,
      ]);
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm update failed: ${error.runtimeType}');
      state = AsyncData(previous ?? const []);
    }
  }

  /// How many days ahead the alarms are planned when the phone rings them as
  /// its alarm clock: a month (iOS keeps the soonest [iosAlarmLimit]).
  static const int alarmClockDays = 30;

  /// How many days ahead they are planned as notices (iOS before 26): iOS
  /// keeps few notifications, shared with the prayer alerts.
  static const int noticeDays = 2;

  /// The most rings handed to iOS's alarm clock at once; the next plan (on
  /// opening the app, or the background re-plan) sets the later ones.
  static const int iosAlarmLimit = 60;

  /// The most rings handed to the notifications plugin (iOS): the prayer
  /// alerts take most of its 64.
  static const int notificationLimit = 6;

  /// The most «upcoming alarm» notices handed to the notifications plugin
  /// (iOS, and Android where the alarm clock was not taken): the soonest
  /// rings only, for the 64 pending notifications are shared.
  static const int upcomingLimit = 4;

  /// The shared choices as saved; the defaults when they cannot be read, so
  /// the alarms still ring.
  Future<PrayerAlarmOptions> _options() async {
    try {
      return await _repository.loadOptions();
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm options unread: ${error.runtimeType}');
      return const PrayerAlarmOptions();
    }
  }

  /// How soon the notice of a ring already inside its window comes.
  static const Duration _atOnce = Duration(seconds: 5);

  /// The quiet notices that the next alarms are coming, as notifications
  /// through the planner (iOS: no code runs when one comes, so it stays after
  /// the ring until the app next plans; its button opens the app, which
  /// dismisses that ring). A ring already inside its window is told about at
  /// once, and only once: [handed] says which were.
  Future<Map<String, UpcomingNotice>> _planUpcoming(
    List<AlarmRing> rings,
    DateTime now,
    int lead,
    Map<String, UpcomingNotice> handed,
    AppLocalizations l10n,
    String Function(AlarmRing) body,
  ) async {
    final notices = <String, UpcomingNotice>{};
    for (final ring in rings.take(upcomingLimit)) {
      var at = ring.noticeAt(lead);
      if (at == null) continue;
      final id = PrayerAlarmPlan.noticeId(ring);
      if (!at.isAfter(now)) {
        // Told already, or about to be: that moment stands.
        final soon = now.add(_atOnce);
        final earlier = handed[ring.key]?.at;
        at = earlier != null && !earlier.isAfter(soon) ? earlier : soon;
      }
      notices[ring.key] = (id: id, at: at);
      if (!at.isAfter(now)) continue;
      await _scheduler.scheduleOnce(
        id: id,
        at: at,
        title: l10n.alarmUpcomingTitle,
        body: body(ring),
        channel: ReminderChannel.alarm,
        channelName: l10n.alarmChannelName,
        payload: ReminderPayload.upcomingAlarm(ring.key, ring.at),
        silent: true,
      );
    }
    return notices;
  }

  /// Takes away the alarms' notifications, shown or to come, except the shown
  /// notices of rings still in [current].
  Future<void> _clearNotifications(
    Map<String, UpcomingNotice> handed,
    Set<String> current,
    DateTime now,
  ) async {
    final shown = {
      for (final MapEntry(:key, :value) in handed.entries)
        if (current.contains(key) && !value.at.isAfter(now)) value.id,
    };
    final stale = {
      for (final notice in handed.values) notice.id,
      for (final id in await _scheduler.pendingIds())
        if (PrayerAlarmPlan.owns(id)) id,
    }..removeAll(shown);
    for (final id in stale) {
      await _scheduler.cancel(id);
    }
  }

  /// Plans run one after another, so an older one never overwrites a newer
  /// one (a ring dismissed while the start-up plan was running).
  Future<void> _planning = Future.value();

  Future<void> _plan(List<PrayerAlarm> alarms, {bool ifChanged = false}) =>
      _planning = _planning.then(
        (_) => !ref.mounted
            ? null
            : ref
                  .read(planGateProvider)
                  .run(
                    'alarms',
                    ifChanged: ifChanged,
                    inputs: () => _planInputs(alarms),
                    plan: () => _planNow(alarms),
                  ),
      );

  /// Everything the phone's alarms are made from.
  Future<Object?> _planInputs(List<PrayerAlarm> alarms) async {
    final prayer = await ref.read(prayerProvider.future);
    await ref.read(settingsProvider.future);
    final app = ref.read(settingsProvider).value;
    return [
      [for (final alarm in alarms) alarm.toJson()],
      (await _options()).toJson(),
      (await _repository.loadSkipped()).keys.toList()..sort(),
      prayer.settings.toJson(),
      prayer.timesInputs(ref.read(clockProvider)()),
      app?.localeCode,
      app?.appArabicDigits,
      ref.read(featuresProvider).has(AppFeature.prayerAlarms),
      // Allowed from the phone's settings, the alarms move to its alarm clock.
      // Android is not asked: only a screen can answer there.
      if (defaultTargetPlatform == TargetPlatform.iOS)
        await ref.read(prayerAlarmPlatformProvider).canFillScreen(),
    ];
  }

  /// What every ring shares, in the app's words.
  PrayerAlarmConfig _config(
    AppLocalizations l10n,
    PrayerAlarmOptions options,
    String language,
    List<String> on,
  ) {
    final number = ref.read(digitsFormatterProvider);
    return PrayerAlarmConfig(
      stopLabel: l10n.alarmStop,
      snoozeLabel: l10n.alarmSnoozeFor(
        l10n.minutesCount(options.snoozeMinutes, number(options.snoozeMinutes)),
      ),
      channelName: l10n.alarmChannelName,
      payload: ReminderPayload.prayerAlarms,
      rtl: language == 'ar',
      snoozedText: l10n.alarmSnoozedUntil('{time}'),
      ringNowLabel: l10n.alarmRingNow,
      snoozeStopLabel: l10n.alarmSnoozeDismiss,
      language: language,
      digits: ref.read(displayDigitsFormatterProvider)('0123456789'),
      snoozeMinutes: options.snoozeMinutes,
      volumeKeys: options.volumeKeys,
      vibrate: options.vibrate,
      volume: options.volume,
      riseSeconds: options.riseSeconds,
      ringMinutes: options.ringMinutes,
      noticeTitle: l10n.alarmUpcomingTitle,
      skipLabel: l10n.alarmUpcomingSkip,
      dismissLabel: l10n.alarmUpcomingDismiss,
      missedTitle: l10n.alarmMissedTitle,
      missedTitleMany: l10n.alarmsMissedTitle,
      missedHint: l10n.alarmMissedHint,
      missedChannelName: l10n.alarmMissedChannel,
      alarmIds: on,
    );
  }

  /// The id of a trial's ring and notice, which no set alarm has.
  static const int trialId = PrayerAlarmPlan.firstId - 1;

  /// Rings now as [alarm] would, with the shared choices, setting nothing.
  /// Asks for the notification permission first, without which it could not
  /// be stopped from the screen, so call it from the person's tap. It puts
  /// itself off, and is then forgotten, after a minute.
  Future<AlarmSaveResult> tryNow(PrayerAlarm alarm) async {
    if (!await _scheduler.requestPermission()) {
      return AlarmSaveResult.permissionDenied;
    }
    await ref.read(settingsProvider.future);
    final language = ref.read(settingsProvider).value?.localeCode ?? 'ar';
    final l10n = lookupAppLocalizations(Locale(language));
    final started = await ref
        .read(prayerAlarmPlatformProvider)
        .tryNow(
          PrayerAlarmRing(
            id: trialId,
            key: 'alarm:trial',
            at: ref.read(clockProvider)(),
            title: l10n.alarmTryTitle,
            body: alarm.label.isNotEmpty
                ? alarm.label
                : alarmAnchorName(l10n, alarm.anchor),
            tone: alarm.tone,
          ),
          _config(
            l10n,
            (await _options()).copyWith(ringMinutes: 1),
            language,
            const [],
          ),
        );
    return started ? AlarmSaveResult.saved : AlarmSaveResult.refused;
  }

  /// Returns whether the phone was given the plan.
  Future<bool> _planNow(List<PrayerAlarm> alarms) async {
    try {
      // Turned off, the saved alarms are kept and none is armed.
      if (!ref.read(featuresProvider).has(AppFeature.prayerAlarms)) {
        alarms = const [];
      }
      final prayer = await ref.read(prayerProvider.future);
      final place = prayer.place;
      final platform = ref.read(prayerAlarmPlatformProvider);
      final alarmClock = await platform.isSupported();
      // Android always rings its alarms itself, so its "no" is an engine
      // without the platform's channel: the one `audio_service` starts for
      // the media service, which runs `main` with no activity. It cannot plan,
      // and what it handed to the notifications plugin instead would show
      // beside the notices the real plan holds, each ring twice.
      if (!alarmClock && defaultTargetPlatform == TargetPlatform.android) {
        AppLogger.debug('Prayer alarm platform out of reach: not planned');
        return false;
      }
      final on = [
        for (final alarm in alarms)
          if (alarm.enabled) alarm.id,
      ];
      final now = ref.read(clockProvider)();
      final dismissed = await _repository.loadSkipped();
      final rings = place == null
          ? const <AlarmRing>[]
          : [
              for (final ring in PrayerAlarmPlan.compute(
                alarms: alarms,
                place: place,
                settings: prayer.settings,
                now: now,
                days: alarmClock ? alarmClockDays : noticeDays,
              ))
                if (!dismissed.containsKey(ring.key)) ring,
            ];
      final handed = await _repository.loadNotices();
      await _clearNotifications(handed, {
        for (final ring in rings) ring.key,
      }, now);
      if (rings.isEmpty) {
        if (handed.isNotEmpty) await _repository.saveNotices(const {});
        await platform.cancelAll(alarmIds: on);
        return true;
      }
      await ref.read(settingsProvider.future);
      final language = ref.read(settingsProvider).value?.localeCode ?? 'ar';
      final l10n = lookupAppLocalizations(Locale(language));
      final digits = ref.read(displayDigitsFormatterProvider);
      final number = ref.read(digitsFormatterProvider);
      await initializeDateFormatting(language);
      String clock(DateTime at) => digits(DateFormat.jm(language).format(at));
      String title(AlarmRing ring) => ring.alarm.label.isNotEmpty
          ? ring.alarm.label
          : alarmWhen(l10n, ring.alarm, number);
      String body(AlarmRing ring) => l10n.alarmRingBody(
        alarmAnchorName(l10n, ring.alarm.anchor),
        clock(ring.prayerAt),
      );
      final options = await _options();
      final lead = options.upcomingMinutes;
      // The quiet «upcoming alarm» notice, as one line, in the app's words.
      String upcoming(AlarmRing ring) => l10n.alarmUpcomingBody(
        ring.alarm.label.isNotEmpty
            ? ring.alarm.label
            : alarmAnchorName(l10n, ring.alarm.anchor),
        clock(ring.at),
      );

      if (alarmClock) {
        final handover = await platform.schedule([
          for (final ring
              in defaultTargetPlatform == TargetPlatform.iOS
                  ? rings.take(iosAlarmLimit)
                  : rings)
            PrayerAlarmRing(
              id: ring.id,
              key: ring.key,
              at: ring.at,
              title: title(ring),
              body: body(ring),
              tone: ring.alarm.tone,
              // Only Android shows it by itself (see below for the rest).
              noticeAt: defaultTargetPlatform == TargetPlatform.android
                  ? ring.noticeAt(lead)
                  : null,
              noticeBody: upcoming(ring),
            ),
        ], _config(l10n, options, language, on));
        final taken = handover != AlarmHandover.refused;
        if (taken && defaultTargetPlatform == TargetPlatform.android) {
          if (handed.isNotEmpty) await _repository.saveNotices(const {});
          return true;
        }
        if (taken) {
          await _repository.saveNotices(
            await _planUpcoming(rings, now, lead, handed, l10n, upcoming),
          );
          // Part of it did not take: not noted as done, so it is tried again.
          return handover == AlarmHandover.complete;
        }
        // The alarm clock did not take them: what it held of an older plan
        // goes, or each ring would sound there and be a notice here, under
        // the same id. A platform that cannot cancel them must not take the
        // notices with it.
        try {
          await platform.cancelAll(alarmIds: on);
        } on Object catch (error) {
          AppLogger.debug('Prayer alarm cancel failed: ${error.runtimeType}');
        }
      }
      // Elsewhere, or when Android did not take them: notices that cut
      // through Focus, the nearest only.
      for (final ring in rings.take(notificationLimit)) {
        await _scheduler.scheduleOnce(
          id: ring.id,
          at: ring.at,
          title: title(ring),
          body: body(ring),
          channel: ReminderChannel.alarm,
          channelName: l10n.alarmChannelName,
          payload: ReminderPayload.prayerAlarms,
          exact: true,
          settingsLabel: l10n.notificationSettings,
        );
      }
      await _repository.saveNotices(
        await _planUpcoming(rings, now, lead, handed, l10n, upcoming),
      );
      return true;
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm schedule failed: ${error.runtimeType}');
      return false;
    }
  }
}

/// The name of [anchor], as an alarm says it: «الفجر», «صلاة العيد».
String alarmAnchorName(AppLocalizations l10n, AlarmAnchor anchor) =>
    switch (anchor) {
      AlarmAnchor.fajr => l10n.prayerFajr,
      AlarmAnchor.sunrise => l10n.prayerSunrise,
      AlarmAnchor.dhuhr => l10n.prayerDhuhr,
      AlarmAnchor.jumuah => l10n.prayerJumuah,
      AlarmAnchor.asr => l10n.prayerAsr,
      AlarmAnchor.maghrib => l10n.prayerMaghrib,
      AlarmAnchor.isha => l10n.prayerIsha,
      AlarmAnchor.eid => l10n.alarmAnchorEid,
    };

/// A length of time in words: «ساعة و٣٠ دقيقة», «٣٠ دقيقة». [number] writes a
/// number in the app's digits.
String alarmLength(
  AppLocalizations l10n,
  int hours,
  int minutes,
  String Function(int) number,
) => [
  if (hours > 0) l10n.hoursCount(hours, number(hours)),
  if (minutes > 0) l10n.minutesCount(minutes, number(minutes)),
].join(l10n.alarmAnd);

/// When [alarm] rings, in words: «قبل الفجر بـ ساعة و٣٠ دقيقة», «عند المغرب».
/// [number] writes a number in the app's digits.
String alarmWhen(
  AppLocalizations l10n,
  PrayerAlarm alarm,
  String Function(int) number,
) {
  final prayer = alarmAnchorName(l10n, alarm.anchor);
  if (alarm.hours == 0 && alarm.minutes == 0) return l10n.alarmAt(prayer);
  final length = alarmLength(l10n, alarm.hours, alarm.minutes, number);
  return alarm.before
      ? l10n.alarmBefore(prayer, length)
      : l10n.alarmAfter(prayer, length);
}
