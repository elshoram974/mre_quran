import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_logger.dart';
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

/// What saving an alarm came to.
enum AlarmSaveResult {
  /// Saved.
  saved,

  /// The person did not allow notifications, so it was saved switched off.
  permissionDenied,

  /// The person has set as many as are allowed.
  refused,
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
      unawaited(reschedule());
    });
    final alarms = await _repository.load();
    if (alarms.any((alarm) => alarm.enabled)) {
      unawaited(Future(() => _plan(alarms)));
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
    await _apply([
      for (final item in current)
        if (item.id != id) item,
    ]);
  }

  /// Sets the phone's alarms again from the saved ones: at start-up, and in
  /// the background re-plan.
  Future<void> reschedule() async {
    final alarms = await future;
    await _plan(alarms);
  }

  Future<void> _apply(List<PrayerAlarm> next) async {
    final previous = state.value;
    state = AsyncData(next);
    try {
      await _repository.save(next);
      await _plan(next);
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm update failed: ${error.runtimeType}');
      state = AsyncData(previous ?? const []);
    }
  }

  /// Whether the phone rings the alarms as an alarm clock (Android); else
  /// they come as notices (iOS).
  static bool get ringsAsAlarm =>
      defaultTargetPlatform == TargetPlatform.android;

  /// How many days ahead the alarms are planned: Android keeps a month
  /// itself; iOS keeps few notifications, shared with the prayer alerts.
  static int get planDays =>
      defaultTargetPlatform == TargetPlatform.android ? 30 : 2;

  /// The most rings handed to the notifications plugin (iOS): the prayer
  /// alerts take most of its 64.
  static const int notificationLimit = 6;

  Future<void> _plan(List<PrayerAlarm> alarms) async {
    try {
      for (final id in await _scheduler.pendingIds()) {
        if (PrayerAlarmPlan.owns(id)) await _scheduler.cancel(id);
      }
      final prayer = await ref.read(prayerProvider.future);
      final place = prayer.place;
      final platform = ref.read(prayerAlarmPlatformProvider);
      final rings = place == null
          ? const <AlarmRing>[]
          : PrayerAlarmPlan.compute(
              alarms: alarms,
              place: place,
              settings: prayer.settings,
              now: ref.read(clockProvider)(),
              days: planDays,
            );
      if (rings.isEmpty) {
        await platform.cancelAll();
        return;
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
      if (ringsAsAlarm) {
        final taken = await platform.schedule(
          [
            for (final ring in rings)
              PrayerAlarmRing(
                id: ring.id,
                key: ring.key,
                at: ring.at,
                title: title(ring),
                body: body(ring),
              ),
          ],
          PrayerAlarmConfig(
            stopLabel: l10n.alarmStop,
            snoozeLabel: l10n.alarmSnooze,
            channelName: l10n.alarmChannelName,
            payload: ReminderPayload.prayerTimes,
            rtl: language == 'ar',
          ),
        );
        if (taken) return;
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
          payload: ReminderPayload.prayerTimes,
          exact: true,
          settingsLabel: l10n.notificationSettings,
        );
      }
    } on Object catch (error) {
      AppLogger.debug('Prayer alarm schedule failed: ${error.runtimeType}');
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

/// When [alarm] rings, in words: «قبل الفجر بـ ساعة و٣٠ دقيقة», «عند المغرب».
/// [number] writes a number in the app's digits.
String alarmWhen(
  AppLocalizations l10n,
  PrayerAlarm alarm,
  String Function(int) number,
) {
  final prayer = alarmAnchorName(l10n, alarm.anchor);
  if (alarm.hours == 0 && alarm.minutes == 0) return l10n.alarmAt(prayer);
  final parts = [
    if (alarm.hours > 0) l10n.hoursCount(alarm.hours, number(alarm.hours)),
    if (alarm.minutes > 0)
      l10n.minutesCount(alarm.minutes, number(alarm.minutes)),
  ];
  final length = parts.join(l10n.alarmAnd);
  return alarm.before
      ? l10n.alarmBefore(prayer, length)
      : l10n.alarmAfter(prayer, length);
}
