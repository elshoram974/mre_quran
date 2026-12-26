import 'dart:async';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/notifications/plan_gate.dart';
import '../../../core/notifications/reminder_payload.dart';
import '../../../core/notifications/reminder_scheduler.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../adhkar/application/reminders_provider.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/hijri_date.dart';
import '../../settings/application/settings_provider.dart';
import '../domain/occasions.dart';
import 'occasion_text.dart';

/// The preferences the choices are kept in. Tests override it.
final occasionsPreferencesProvider = Provider<SharedPreferencesAsync>(
  (ref) => SharedPreferencesAsync(),
);

/// The occasions whose reminder is off; keeps the device's schedule in step
/// from the app's start.
final occasionRemindersProvider =
    AsyncNotifierProvider<OccasionRemindersNotifier, Set<Occasion>>(
      OccasionRemindersNotifier.new,
    );

/// Owns the occasions' reminders: one each, the evening before the next time
/// it comes. They are on until turned off.
class OccasionRemindersNotifier extends AsyncNotifier<Set<Occasion>> {
  static const String _key = 'occasions.off';

  SharedPreferencesAsync get _preferences =>
      ref.read(occasionsPreferencesProvider);
  ReminderScheduler get _scheduler => ref.read(reminderSchedulerProvider);
  Future<void> _queue = Future.value();

  @override
  Future<Set<Occasion>> build() async {
    // The words and the days follow the language and the moved Hijri date.
    ref.watch(
      settingsProvider.select((value) => value.value?.localeCode ?? 'ar'),
    );
    ref.watch(hijriShiftProvider);
    ref.watch(featuresProvider.select((f) => f.has(AppFeature.reminders)));
    final names = await _preferences.getStringList(_key) ?? const [];
    final off = {
      for (final occasion in Occasion.values)
        if (names.contains(occasion.name)) occasion,
    };
    unawaited(_schedule(off, ifChanged: true));
    return off;
  }

  /// Plans the reminders again: in the background re-plan, and as each passes.
  Future<void> reschedule() async => _schedule(await future);

  /// Turns the reminder of [occasion] on or off. Turning it on asks for the
  /// notification permission first, so call it from the person's tap.
  Future<ReminderToggleResult> setReminder(Occasion occasion, bool on) async {
    if (on && !await _scheduler.requestPermission()) {
      return ReminderToggleResult.permissionDenied;
    }
    final previous = state.value ?? await future;
    final off = on
        ? ({...previous}..remove(occasion))
        : {...previous, occasion};
    state = AsyncData(off);
    try {
      await _preferences.setStringList(_key, [for (final o in off) o.name]);
      await _schedule(off);
    } on Object catch (error) {
      AppLogger.debug('Occasion reminders failed: ${error.runtimeType}');
      state = AsyncData(previous);
    }
    return on ? ReminderToggleResult.enabled : ReminderToggleResult.disabled;
  }

  /// Replaces the planned reminders, one plan at a time so an older one never
  /// lands after a newer one.
  Future<void> _schedule(Set<Occasion> off, {bool ifChanged = false}) {
    final next = _queue.then(
      (_) => !ref.mounted
          ? null
          : ref
                .read(planGateProvider)
                .run(
                  'occasions',
                  ifChanged: ifChanged,
                  inputs: () async {
                    await ref.read(settingsProvider.future);
                    final now = ref.read(clockProvider)();
                    return [
                      [for (final occasion in off) occasion.index]..sort(),
                      ref.read(hijriShiftProvider),
                      ref.read(settingsProvider).value?.localeCode,
                      ref.read(featuresProvider).has(AppFeature.reminders),
                      // A passed reminder is replaced by next year's.
                      for (final date in _upcoming(now))
                        '${date.occasion.name} ${date.day.toIso8601String()}',
                    ];
                  },
                  plan: () => _replace(off),
                ),
    );
    _queue = next;
    return next;
  }

  List<OccasionDate> _upcoming(DateTime now) => OccasionPlan.next(
    today: now,
    after: now,
    hijriOf: (day) => HijriDate.of(day, shift: ref.read(hijriShiftProvider)),
  );

  /// Returns whether the phone was given the plan.
  Future<bool> _replace(Set<Occasion> off) async {
    try {
      for (final id in await _scheduler.pendingIds()) {
        if (OccasionPlan.owns(id)) await _scheduler.cancel(id);
      }
      if (!ref.read(featuresProvider).has(AppFeature.reminders)) return true;
      final language = ref.read(settingsProvider).value?.localeCode ?? 'ar';
      final l10n = lookupAppLocalizations(Locale(language));
      for (final date in _upcoming(ref.read(clockProvider)())) {
        final occasion = date.occasion;
        if (!occasion.reminds || off.contains(occasion)) continue;
        await _scheduler.scheduleOnce(
          id: OccasionPlan.idOf(occasion),
          at: OccasionPlan.reminderAt(date.day),
          title: OccasionText.name(l10n, occasion),
          body: OccasionText.notice(l10n, occasion),
          channel: ReminderChannel.occasions,
          channelName: l10n.occasionsTitle,
          payload: ReminderPayload.occasions,
          settingsLabel: l10n.notificationSettings,
        );
      }
      return true;
    } on Object catch (error) {
      AppLogger.debug('Occasion schedule failed: ${error.runtimeType}');
      return false;
    }
  }
}
