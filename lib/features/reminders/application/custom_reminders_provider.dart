import 'dart:async';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/notifications/plan_gate.dart';
import '../../../core/notifications/reminder_payload.dart';
import '../../../core/notifications/reminder_scheduler.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/time/ticking_clock.dart';
import '../../adhkar/application/reminders_provider.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/prayer_tuning.dart';
import '../../settings/application/settings_provider.dart';
import '../data/custom_reminders_repository.dart';
import '../data/reminder_voices.dart';
import '../domain/custom_reminder.dart';

/// Provides the store of the reminders the person made. Tests override it.
final customRemindersRepositoryProvider = Provider<CustomRemindersRepository>(
  (ref) => LocalCustomRemindersRepository(SharedPreferencesAsync()),
);

/// The reminders' own sounds. Tests override it.
final reminderVoicesProvider = Provider<ReminderVoices>(
  (ref) => const PlatformReminderVoices(),
);

/// Whether this install can give a reminder a sound of its own.
final reminderVoiceSupportedProvider = FutureProvider<bool>(
  (ref) => ref.watch(reminderVoicesProvider).isSupported(),
);

/// The reminders the person made, in the order they were made.
final customRemindersProvider =
    AsyncNotifierProvider<CustomRemindersNotifier, List<CustomReminder>>(
      CustomRemindersNotifier.new,
    );

/// What saving a reminder came to.
enum ReminderSaveResult {
  /// Saved.
  saved,

  /// The person did not allow notifications, so it was saved switched off.
  permissionDenied,

  /// It cannot be saved as it is (see [CustomReminder.problem]), or the person
  /// has made as many as are allowed.
  refused,
}

/// Owns the reminders the person made, and keeps the device's schedule in step
/// with them.
///
/// One that follows a prayer is planned from the prayer times of the person's
/// place, one notification a day for the coming days ([RemindersNotifier]
/// shares the horizon of the adhkar's: 7 days, 3 on iOS), and planned again
/// when the place, the method or the tuning changes, when the date or the zone
/// turns ([ReminderClockWatcher]) and in the background re-plan. Until the
/// place is known it comes at its fixed times.
class CustomRemindersNotifier extends AsyncNotifier<List<CustomReminder>> {
  CustomRemindersRepository get _repository =>
      ref.read(customRemindersRepositoryProvider);
  ReminderScheduler get _scheduler => ref.read(reminderSchedulerProvider);
  Future<void> _queue = Future.value();

  @override
  Future<List<CustomReminder>> build() async {
    // A language change rebuilds this, so the scheduled words follow it.
    final language = ref.watch(
      settingsProvider.select((value) => value.value?.localeCode ?? 'ar'),
    );
    // The prayer times move with the place, the method and the tuning, and so
    // do the reminders that follow a prayer. Not waited for: a reminder at
    // fixed times needs none, and this builds again when they are known.
    ref.watch(
      prayerProvider.select((value) {
        final state = value.value;
        return state == null ? null : (state.place, state.method, state.tuning);
      }),
    );
    ref.watch(featuresProvider.select((f) => f.has(AppFeature.reminders)));
    final reminders = await _repository.load();
    for (final reminder in reminders) {
      unawaited(_sync(reminder, language, ifChanged: true));
    }
    return reminders;
  }

  /// Whether the person may make another reminder.
  bool get canAdd => (state.value?.length ?? 0) < CustomReminder.maxReminders;

  /// Saves [reminder]: a new one when no reminder has its id, else it replaces
  /// that one. One that comes asks for the notification permission first, so
  /// call it from the person's tap; without it the reminder is kept but off.
  Future<ReminderSaveResult> save(CustomReminder reminder) async {
    final current = state.value;
    if (current == null) return ReminderSaveResult.refused;
    var clean = reminder.normalized();
    final exists = current.any((item) => item.id == clean.id);
    if (clean.problem != null ||
        (!exists && current.length >= CustomReminder.maxReminders)) {
      return ReminderSaveResult.refused;
    }
    var result = ReminderSaveResult.saved;
    if (clean.enabled && !await _scheduler.requestPermission()) {
      clean = clean.copyWith(enabled: false);
      result = ReminderSaveResult.permissionDenied;
    }
    await _apply([
      if (exists)
        for (final item in current) item.id == clean.id ? clean : item
      else ...[...current, clean],
    ], changed: clean);
    return result;
  }

  /// Turns the reminder [id] on or off. Turning it on asks for the
  /// notification permission first, so call it from the person's tap.
  Future<ReminderToggleResult> setEnabled(String id, bool enabled) async {
    final current = state.value;
    final reminder = current?.where((item) => item.id == id).firstOrNull;
    if (current == null || reminder == null) {
      return ReminderToggleResult.disabled;
    }
    if (enabled && !await _scheduler.requestPermission()) {
      return ReminderToggleResult.permissionDenied;
    }
    final next = reminder.copyWith(enabled: enabled);
    await _apply([
      for (final item in current) item.id == id ? next : item,
    ], changed: next);
    return enabled
        ? ReminderToggleResult.enabled
        : ReminderToggleResult.disabled;
  }

  /// Plans every reminder that is on again, from the prayer times as they are
  /// now: in the background re-plan.
  Future<void> reschedule() async {
    final reminders = await future;
    try {
      await ref.read(prayerProvider.future);
    } on Object catch (error) {
      AppLogger.debug('Prayer times unread: ${error.runtimeType}');
    }
    final language = ref.read(settingsProvider).value?.localeCode ?? 'ar';
    for (final reminder in reminders) {
      await _sync(reminder, language);
    }
  }

  /// Deletes the reminder [id] and takes it off the schedule.
  Future<void> remove(String id) async {
    final current = state.value;
    final reminder = current?.where((item) => item.id == id).firstOrNull;
    if (current == null || reminder == null) return;
    await _apply([
      for (final item in current)
        if (item.id != id) item,
    ], removed: reminder);
  }

  Future<void> _apply(
    List<CustomReminder> next, {
    CustomReminder? changed,
    CustomReminder? removed,
  }) async {
    final previous = state.value;
    state = AsyncData(next);
    try {
      await _repository.save(next);
      final language = ref.read(settingsProvider).value?.localeCode ?? 'ar';
      if (removed != null) {
        await _cancelAll(removed.id);
        await ref.read(planGateProvider).forget('custom:${removed.id}');
      }
      if (changed != null) await _sync(changed, language);
      // Tidying up, which saving does not wait for.
      if (changed != null || removed != null) unawaited(_sweepSounds(next));
    } on Object catch (error) {
      AppLogger.debug('Reminder update failed: ${error.runtimeType}');
      state = AsyncData(previous ?? const []);
    }
  }

  /// Removes the sounds made and not kept: one listened to, then left.
  Future<void> sweepSounds() async {
    final reminders = state.value;
    // Not read yet, nothing is known to be unused.
    if (reminders != null) await _sweepSounds(reminders);
  }

  /// Removes the sounds no reminder plays any more.
  Future<void> _sweepSounds(List<CustomReminder> reminders) async {
    try {
      await ref.read(reminderVoicesProvider).keepOnly({
        for (final reminder in reminders) ?reminder.voice?.sound,
      });
    } on Object catch (error) {
      // An install with no sounds of its own has none to remove, and what is
      // left goes with the next change.
      AppLogger.debug('Reminder sounds not swept: ${error.runtimeType}');
    }
  }

  /// The sound [reminder] is heard as, or null for the phone's: also when its
  /// own is no longer there. Unread in the background, it is taken as there.
  Future<String?> _voiceOf(CustomReminder reminder) async {
    final sound = reminder.voice?.sound;
    if (sound == null) return null;
    try {
      return await ref.read(reminderVoicesProvider).exists(sound)
          ? sound
          : null;
    } on ReminderVoiceException {
      return sound;
    }
  }

  /// The notification id of moment [index] of the reminder [id].
  static int notificationId(String id, int index) =>
      ReminderPayload.notificationId('custom:$id:$index');

  Future<void> _cancelAll(String id) async {
    for (var index = 0; index < CustomReminder.maxRepeats; index++) {
      await _scheduler.cancel(notificationId(id, index));
    }
  }

  /// How many days ahead a reminder that follows a prayer is planned.
  static int get _days => defaultTargetPlatform == TargetPlatform.iOS
      ? RemindersNotifier.iosDays
      : RemindersNotifier.androidDays;

  /// Puts the schedule of [reminder] right: all its moments cleared, and its
  /// current ones set when it is on. One change at a time, so an older plan
  /// never lands after a newer one.
  Future<void> _sync(
    CustomReminder reminder,
    String language, {
    bool ifChanged = false,
  }) {
    final next = _queue.then(
      (_) => !ref.mounted
          ? null
          : ref
                .read(planGateProvider)
                .run(
                  'custom:${reminder.id}',
                  ifChanged: ifChanged,
                  inputs: () async => [
                    reminder.toJson(),
                    language,
                    ref.read(featuresProvider).has(AppFeature.reminders),
                    if (reminder.prayer != null)
                      ref
                          .read(prayerProvider)
                          .value
                          ?.timesInputs(ref.read(clockProvider)()),
                  ],
                  plan: () => _replace(reminder, language),
                ),
    );
    _queue = next;
    return next;
  }

  /// Returns whether the phone was given the plan.
  Future<bool> _replace(CustomReminder reminder, String language) async {
    try {
      await _cancelAll(reminder.id);
      if (!reminder.enabled ||
          !ref.read(featuresProvider).has(AppFeature.reminders)) {
        return true;
      }
      final l10n = lookupAppLocalizations(Locale(language));
      final body = reminder.note.isEmpty
          ? l10n.customReminderBody
          : reminder.note;
      final voice = await _voiceOf(reminder);
      final prayers = ref.read(prayerProvider).value;
      final place = prayers?.place;
      final method = prayers?.method;
      if (reminder.prayer != null && place != null && method != null) {
        final planned = reminder.planFromPrayer(
          place: place,
          method: method,
          tuning: prayers?.tuning ?? PrayerTuning.none,
          now: ref.read(clockProvider)(),
          days: _days,
        );
        for (final moment in planned) {
          await _scheduler.scheduleOnce(
            // One per day, by its distance from today: planned again, a day
            // takes the place of the same one.
            id: notificationId(reminder.id, moment.dayOffset + 1),
            at: moment.at,
            title: reminder.title,
            body: body,
            channel: ReminderChannel.custom,
            channelName: l10n.customReminderChannel,
            payload: ReminderPayload.remindersSettings,
            settingsLabel: l10n.notificationSettings,
            voice: voice,
          );
        }
        return true;
      }
      final slots = reminder.slots;
      for (var index = 0; index < slots.length; index++) {
        final slot = slots[index];
        await _scheduler.schedule(
          id: notificationId(reminder.id, index),
          minutes: slot.minutes,
          weekday: slot.weekday,
          dayOfMonth: slot.dayOfMonth,
          title: reminder.title,
          body: body,
          channel: ReminderChannel.custom,
          channelName: l10n.customReminderChannel,
          payload: ReminderPayload.remindersSettings,
          settingsLabel: l10n.notificationSettings,
          voice: voice,
        );
      }
      return true;
    } on Object catch (error) {
      AppLogger.debug('Reminder schedule failed: ${error.runtimeType}');
      return false;
    }
  }
}
