import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/notifications/plan_gate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/time/ticking_clock.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/prayer_times.dart';
import '../../prayer/domain/prayer_tuning.dart';
import '../../settings/application/settings_provider.dart';
import '../../../core/notifications/reminder_scheduler.dart';
import '../data/reminders_repository.dart';
import '../domain/adhkar_collection.dart';
import '../domain/adhkar_reminder_plan.dart';
import '../../../core/notifications/reminder_payload.dart';
import '../domain/reminder_setting.dart';
import 'adhkar_providers.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';

/// Provides the reminder store.
final remindersRepositoryProvider = Provider<RemindersRepository>(
  (ref) => LocalRemindersRepository(SharedPreferencesAsync()),
);

/// Outcome of turning a reminder on.
enum ReminderToggleResult {
  /// The reminder is on.
  enabled,

  /// The reminder is off.
  disabled,

  /// The person did not allow notifications, so the reminder stayed off.
  permissionDenied,
}

/// The reminder of every collection, by collection id. Holds the default for a
/// collection the person has not touched: the morning adhkar shortly after
/// Fajr, the evening adhkar shortly after Asr, the sleep adhkar an hour after
/// Isha (see [AdhkarReminderDefaults]).
final remindersProvider =
    AsyncNotifierProvider<RemindersNotifier, Map<String, ReminderSetting>>(
      RemindersNotifier.new,
    );

/// Owns the reminders and keeps the device schedule in step with them.
///
/// A reminder tied to a prayer is planned from the prayer times of the
/// person's place, one notification a day for the coming days ([androidDays],
/// or [iosDays] where the phone keeps 64 and the prayer alerts share them),
/// and planned again when the place, the method or the tuning changes, when
/// the date turns, and in the background re-plan. A fixed time repeats daily.
/// Until the place is known, a prayer-tied reminder comes at its fixed time.
class RemindersNotifier extends AsyncNotifier<Map<String, ReminderSetting>> {
  RemindersRepository get _repository => ref.read(remindersRepositoryProvider);
  ReminderScheduler get _scheduler => ref.read(reminderSchedulerProvider);
  Future<void> _queue = Future.value();

  /// How many days ahead Android plans a prayer-tied reminder.
  static const int androidDays = 7;

  /// How many days ahead iOS plans one.
  static const int iosDays = 3;

  @override
  Future<Map<String, ReminderSetting>> build() async {
    // A language change rebuilds this, so the scheduled texts follow it.
    final language = ref.watch(
      settingsProvider.select((value) => value.value?.localeCode ?? 'ar'),
    );
    // The prayer times move with the place, the method and the tuning, and so
    // do the reminders tied to them.
    try {
      await ref.watch(
        prayerProvider.selectAsync(
          (value) => (value.place, value.method, value.tuning),
        ),
      );
    } on Object catch (error) {
      AppLogger.debug('Prayer times unread: ${error.runtimeType}');
    }
    ref.watch(featuresProvider.select((f) => f.has(AppFeature.reminders)));
    final catalog = await ref.watch(adhkarCatalogProvider.future);
    final saved = await _repository.load();
    final settings = {
      for (final collection in catalog.collections)
        if (collection.reminderMinutes != null)
          collection.id: AdhkarReminderDefaults.resolve(
            collection.id,
            collection.reminderMinutes!,
            saved[collection.id],
          ),
    };
    for (final collection in catalog.collections) {
      final setting = settings[collection.id];
      if (setting != null && setting.enabled) {
        unawaited(_sync(collection, setting, language, ifChanged: true));
      }
    }
    return settings;
  }

  /// Turns the reminder of [collection] on or off. Turning it on asks for the
  /// notification permission first, so call this from the person's tap.
  Future<ReminderToggleResult> setEnabled(
    AdhkarCollection collection,
    bool enabled,
  ) async {
    if (enabled && !await _scheduler.requestPermission()) {
      return ReminderToggleResult.permissionDenied;
    }
    await _update(collection, (setting) => setting.copyWith(enabled: enabled));
    return enabled
        ? ReminderToggleResult.enabled
        : ReminderToggleResult.disabled;
  }

  /// Moves the reminder of [collection] to the fixed time [minutes] after
  /// midnight.
  Future<void> setTime(AdhkarCollection collection, int minutes) =>
      _update(collection, (setting) => setting.atFixedTime(minutes));

  /// Ties the reminder of [collection] to [prayer]: [offset] minutes after its
  /// time (negative: before it).
  Future<void> setAfterPrayer(
    AdhkarCollection collection,
    DailyPrayer prayer,
    int offset,
  ) => _update(collection, (setting) => setting.afterPrayer(prayer, offset));

  /// Plans every reminder that is on again, from the saved choices: in the
  /// background re-plan, and when the prayer times are known afresh.
  Future<void> reschedule() async {
    final settings = await future;
    final catalog = await ref.read(adhkarCatalogProvider.future);
    for (final collection in catalog.collections) {
      final setting = settings[collection.id];
      if (setting != null && setting.enabled) {
        await _sync(collection, setting, _language);
      }
    }
  }

  Future<void> _update(
    AdhkarCollection collection,
    ReminderSetting Function(ReminderSetting) change,
  ) async {
    final previous = state.value;
    final current = previous?[collection.id];
    if (previous == null || current == null) return;
    final next = {...previous, collection.id: change(current)};
    state = AsyncData(next);
    try {
      await _repository.save(next);
      await _sync(collection, next[collection.id]!, _language);
    } on Object catch (error) {
      AppLogger.debug('Reminder update failed: ${error.runtimeType}');
      state = AsyncData(previous);
    }
  }

  String get _language => ref.read(settingsProvider).value?.localeCode ?? 'ar';

  /// The place, method and tuning the prayer times come from, or a null
  /// place while none is known.
  ({PrayerPlace? place, PrayerMethod? method, PrayerTuning tuning}) get _times {
    final state = ref.read(prayerProvider).value;
    return (
      place: state?.place,
      method: state?.method,
      tuning: state?.tuning ?? PrayerTuning.none,
    );
  }

  /// Plans [collection] one change at a time, so an older plan never lands
  /// after a newer one.
  Future<void> _sync(
    AdhkarCollection collection,
    ReminderSetting setting,
    String language, {
    bool ifChanged = false,
  }) {
    final next = _queue.then(
      (_) => !ref.mounted
          ? null
          : ref
                .read(planGateProvider)
                .run(
                  'adhkar:${collection.id}',
                  ifChanged: ifChanged,
                  inputs: () async {
                    final features = ref.read(featuresProvider);
                    return [
                      setting.toJson(),
                      language,
                      features.has(AppFeature.reminders),
                      features.any(const [AppFeature.adhkar, AppFeature.duas]),
                      if (setting.prayer != null)
                        ref
                            .read(prayerProvider)
                            .value
                            ?.timesInputs(ref.read(clockProvider)()),
                    ];
                  },
                  plan: () => _replace(collection, setting, language),
                ),
    );
    _queue = next;
    return next;
  }

  /// Returns whether the phone was given the plan.
  Future<bool> _replace(
    AdhkarCollection collection,
    ReminderSetting setting,
    String language,
  ) async {
    final id = ReminderPayload.notificationId(collection.id);
    try {
      // The repeating one and each planned day's own, whichever kind the
      // reminder was before.
      final pending = await _scheduler.pendingIds();
      for (var day = 0; day <= AdhkarReminderPlan.maxDays; day++) {
        if (pending.contains(id + day)) await _scheduler.cancel(id + day);
      }
      final features = ref.read(featuresProvider);
      if (!setting.enabled ||
          !features.has(AppFeature.reminders) ||
          !features.any(const [AppFeature.adhkar, AppFeature.duas])) {
        return true;
      }
      final l10n = lookupAppLocalizations(Locale(language));
      final title = collection.title(language);
      final times = _times;
      final place = times.place;
      final method = times.method;
      if (setting.prayer == null || place == null || method == null) {
        await _scheduler.schedule(
          id: id,
          minutes: setting.minutes,
          title: title,
          body: l10n.adhkarReminderBody,
          channelName: l10n.adhkarReminderChannel,
          payload: ReminderPayload.forCollection(collection.id),
          settingsLabel: l10n.notificationSettings,
        );
        return true;
      }
      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      final planned = AdhkarReminderPlan.compute(
        setting: setting,
        place: place,
        method: method,
        tuning: times.tuning,
        now: ref.read(clockProvider)(),
        days: ios ? iosDays : androidDays,
      );
      for (final moment in planned) {
        await _scheduler.scheduleOnce(
          id: id + moment.dayOffset + 1,
          at: moment.at,
          title: title,
          body: l10n.adhkarReminderBody,
          channel: ReminderChannel.adhkar,
          channelName: l10n.adhkarReminderChannel,
          payload: ReminderPayload.forCollection(collection.id),
          settingsLabel: l10n.notificationSettings,
        );
      }
      return true;
    } on Object catch (error) {
      AppLogger.debug('Reminder schedule failed: ${error.runtimeType}');
      return false;
    }
  }
}
