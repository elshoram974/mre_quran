import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:intl/intl.dart' show DateFormat;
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
import '../../adhan/application/adhan_providers.dart';
import '../../adhan/domain/adhan_settings.dart';
import '../../adhan/data/adhan_platform.dart';
import '../../adhan/data/ios_adhan_sounds.dart';
import '../../prayer_hadith/application/prayer_hadith_providers.dart';
import '../../prayer_hadith/application/prayer_hadith_text.dart';
import '../../prayer_hadith/data/prayer_hadith_source.dart';
import '../../prayer_hadith/domain/prayer_hadith.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../data/location_source.dart';
import '../data/prayer_repository.dart';
import '../data/prayer_activity_platform.dart';
import '../data/prayer_soon_platform.dart';
import '../domain/awaited_moment.dart';
import '../domain/eid.dart';
import '../domain/prayer_alerts.dart';
import '../domain/prayer_countdowns.dart';
import '../domain/prayer_times.dart';
import '../domain/prayer_tuning.dart';
import '../../../core/maps/place_name_provider.dart';

/// Provides the prayer store.
final prayerRepositoryProvider = Provider<PrayerRepository>(
  (ref) => LocalPrayerRepository(SharedPreferencesAsync()),
);

/// Provides the prayer notices Android keeps itself (the reminder before a
/// prayer that counts down to the adhan, and the plain ones). `main` overrides it with the platform's; the default
/// does nothing, which keeps tests off the platform channel.
final prayerSoonPlatformProvider = Provider<PrayerSoonPlatform>(
  (ref) => const _NoopPrayerSoonPlatform(),
);

class _NoopPrayerSoonPlatform implements PrayerSoonPlatform {
  const _NoopPrayerSoonPlatform();

  /// Takes nothing, so the notifications plugin gets the notices.
  @override
  Future<PrayerSoonResult> schedule(
    List<PrayerSoonAlarm> alarms,
    PrayerSoonConfig config,
  ) async => PrayerSoonResult.failed;

  @override
  Future<void> cancelAll() async {}
}

/// The iPhone's count downs (Live Activities). The app and the background
/// re-plan provide the platform's; tests override it.
final prayerActivityPlatformProvider = Provider<PrayerActivityPlatform>(
  (ref) => const _NoopPrayerActivityPlatform(),
);

class _NoopPrayerActivityPlatform implements PrayerActivityPlatform {
  const _NoopPrayerActivityPlatform();

  @override
  Future<PrayerActivitySupport> support() async =>
      PrayerActivitySupport.unsupported;

  @override
  Future<void> plan(
    List<PrayerActivity> activities, {
    required bool rtl,
    required bool arabicDigits,
  }) async {}
}

/// What this iPhone can do with a count down; unsupported anywhere else. Asked
/// again when the app comes back, for Live Activities may have been turned on
/// in the phone's settings meanwhile.
final prayerActivitySupportProvider =
    FutureProvider.autoDispose<PrayerActivitySupport>((ref) async {
      if (defaultTargetPlatform != TargetPlatform.iOS) {
        return PrayerActivitySupport.unsupported;
      }
      final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
      ref.onDispose(lifecycle.dispose);
      return ref.watch(prayerActivityPlatformProvider).support();
    });

/// Whether a count down to the adhan or the iqama can be shown: Android draws
/// it in the notification, an iPhone from iOS 26 as a Live Activity. Tests
/// override it.
final prayerCountdownSupportedProvider = Provider.autoDispose<bool>(
  (ref) =>
      defaultTargetPlatform == TargetPlatform.android ||
      (ref.watch(prayerActivitySupportProvider).value ??
              PrayerActivitySupport.unsupported) !=
          PrayerActivitySupport.unsupported,
);

/// Provides the location source. Tests override it.
final locationSourceProvider = Provider<LocationSource>(
  (ref) => const GeolocatorLocationSource(),
);

/// Why the location could not be read the last time it was asked for, so the
/// screens can say what to do. Cleared when a read works.
final locationProblemProvider =
    NotifierProvider<LocationProblemNotifier, LocationProblem>(
      LocationProblemNotifier.new,
    );

/// Owns [locationProblemProvider].
class LocationProblemNotifier extends Notifier<LocationProblem> {
  @override
  LocationProblem build() => LocationProblem.none;

  /// Notes [problem].
  void set(LocationProblem problem) => state = problem;
}

/// Whether the device's place is being read for the person now, so the
/// buttons that ask for it can say so and not ask twice.
final prayerLocatingProvider = NotifierProvider<PrayerLocatingNotifier, bool>(
  PrayerLocatingNotifier.new,
);

/// Owns [prayerLocatingProvider].
class PrayerLocatingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Notes whether a read is under way.
  void set(bool locating) => state = locating;
}

/// The id of the adhkar list the after-prayer reminder opens.
const String afterPrayerCollectionId = 'after_prayer';

/// The prayer choices and where the person is.
@immutable
class PrayerState {
  /// Creates the state.
  const PrayerState({required this.settings, this.place});

  /// The person's choices.
  final PrayerSettings settings;

  /// The last place worked out, if any.
  final PrayerPlace? place;

  /// The method in use: the one chosen, else the one that fits the place.
  /// Null while there is no place.
  PrayerMethod? get method {
    final here = place;
    if (here == null) return null;
    return settings.method ?? PrayerMethod.forPlace(here);
  }

  /// How the times are moved from the calculation: what the person chose,
  /// and the height of the place. Nothing while there is no place.
  PrayerTuning get tuning {
    final here = place;
    return here == null ? PrayerTuning.none : settings.tuningAt(here);
  }

  /// What the times of [day] are made from, for [PlanGate]: the point, the
  /// method and how they are moved. The height counts as the minutes it moves
  /// sunrise and sunset, so a GPS fix that wanders a few metres changes
  /// nothing.
  List<Object?> timesInputs(DateTime day) {
    final here = place;
    if (here == null) return const [];
    final moved = tuning;
    final horizon = PrayerElevation.shift(here, day, moved.elevation);
    return [
      here.latitude,
      here.longitude,
      method?.name,
      [for (final prayer in DailyPrayer.values) moved.offsetOf(prayer)],
      moved.daylight.name,
      horizon.sunrise,
      horizon.sunset,
    ];
  }
}

/// Outcome of an action that needs a permission.
enum PrayerResult {
  /// Done.
  ok,

  /// The person did not allow notifications.
  notificationsDenied,

  /// The person did not allow location, so there are no prayer times.
  locationDenied,
}

/// The prayer choices, the place, and the notifications that follow them.
final prayerProvider = AsyncNotifierProvider<PrayerNotifier, PrayerState>(
  PrayerNotifier.new,
);

/// Today's times at the person's place, read again as the day moves.
final prayerDayProvider = Provider<PrayerDay?>((ref) {
  final state = ref.watch(prayerProvider).value;
  final method = state?.method;
  final place = state?.place;
  if (place == null || method == null) return null;
  final now = ref.watch(tickingNowProvider);
  return PrayerDay.compute(place, method, now, tuning: state!.tuning);
});

/// The prayer that comes next, or null while there is no place.
final nextPrayerProvider = Provider<NextPrayer?>((ref) {
  final state = ref.watch(prayerProvider).value;
  final method = state?.method;
  final place = state?.place;
  if (place == null || method == null) return null;
  return nextPrayer(
    place,
    method,
    ref.watch(tickingNowProvider),
    tuning: state!.tuning,
  );
});

/// The moments besides the prayers for the hour the person is in (sunrise,
/// the middle of the night, its last third), or null while there is no place.
final dayMarksProvider = Provider<DayMarks?>((ref) {
  final state = ref.watch(prayerProvider).value;
  final method = state?.method;
  final place = state?.place;
  if (place == null || method == null) return null;
  return DayMarks.at(
    place,
    method,
    ref.watch(tickingNowProvider),
    tuning: state!.tuning,
  );
});

/// The iqama being waited for now, or null: its notice is on, and a prayer's
/// adhan has been called but not its iqama. Read again as the clock moves.
final iqamaWaitProvider = Provider<IqamaWait?>((ref) {
  final state = ref.watch(prayerProvider).value;
  final method = state?.method;
  final place = state?.place;
  if (place == null || method == null) return null;
  return IqamaClock.waiting(
    place: place,
    method: method,
    settings: state!.settings,
    now: ref.watch(tickingNowProvider),
  );
});

/// The one moment counted down to now: the iqama while one is waited for, else
/// sunrise while Fajr's time runs, else the next prayer; null with no place.
final awaitedMomentProvider = Provider<AwaitedMoment?>(
  (ref) => AwaitedMoment.of(
    next: ref.watch(nextPrayerProvider),
    marks: ref.watch(dayMarksProvider),
    iqama: ref.watch(iqamaWaitProvider),
  ),
);

/// Days the person moved the Hijri date: the calendar's tables can differ by a
/// day or two from the moon sighting where they are. Zero until it is loaded.
final hijriShiftProvider = Provider<int>(
  (ref) => ref.watch(
    prayerProvider.select((value) => value.value?.settings.hijriShift ?? 0),
  ),
);

/// Owns the prayer choices. Times are worked out on the device for the next
/// week and scheduled again each time the app starts, so they follow the
/// calendar and a change of place. Starting never asks for a permission: it
/// only reads the location when it is already allowed.
class PrayerNotifier extends AsyncNotifier<PrayerState> {
  PrayerRepository get _repository => ref.read(prayerRepositoryProvider);
  LocationSource get _location => ref.read(locationSourceProvider);
  ReminderScheduler get _scheduler => ref.read(reminderSchedulerProvider);
  Future<void> _scheduleQueue = Future.value();

  @override
  Future<PrayerState> build() async {
    // A language change rebuilds this, so the texts follow it.
    ref.watch(
      settingsProvider.select((value) => value.value?.localeCode ?? 'ar'),
    );
    // The adhan's voice or style changing moves the alerts without rebuilding
    // this (which would blink the page).
    ref.listen(adhanSettingsProvider, (previous, next) {
      final current = state.value;
      if (previous?.value == next.value || current == null) return;
      unawaited(_schedule(current.settings, current.place, ifChanged: true));
    });
    ref.listen(featuresProvider, (previous, next) {
      final current = state.value;
      if (previous == next || current == null) return;
      unawaited(_schedule(current.settings, current.place, ifChanged: true));
    });
    final settings = await _repository.loadSettings();
    final place = await _repository.loadPlace();
    // The saved place shows at once: a fix can take the phone up to 15
    // seconds, and the page waited for it with a skeleton. A place the device
    // gives is read again afterwards, and the alerts planned then. It is read
    // on every start once there is a place, alerts or not, so its height
    // follows the phone and is not kept from the first fix for ever.
    if (settings.automaticLocation &&
        (place != null || settings.needsSchedule)) {
      unawaited(_refreshPlace(place));
    } else if (settings.needsSchedule) {
      unawaited(_schedule(settings, place, ifChanged: true));
    }
    if (place != null) _nameLater(place);
    return PrayerState(settings: settings, place: place);
  }

  /// How far a fresh fix may lie from the saved place and still be the same
  /// place: a GPS fix wanders by more than the four decimals kept, and a new
  /// place would lose its name and be planned for again on every start.
  static const double _samePlaceKm = 1;

  /// Reads the device's place quietly, after the saved one is on screen, and
  /// plans the alerts for whichever place it is then. A fix within
  /// [_samePlaceKm] of [saved] keeps the saved place and its name, with the
  /// phone's latest height; a place chosen meanwhile is left alone.
  ///
  /// The phone's height is always kept with the place, so the tuning page
  /// shows the latest one. A height the person typed still wins over it (it
  /// may be a high floor the GPS cannot know) until they go back to the
  /// phone's reading, or until the place moves on by more than
  /// [_sameHeightKm], as [_apply] does for a place they set.
  Future<void> _refreshPlace(PrayerPlace? saved) async {
    final fresh = await _location.quiet();
    // The build has given its state by now; it is what is compared.
    final PrayerState current;
    try {
      current = await future;
    } on Object {
      return;
    }
    if (!ref.mounted) return;
    var place = current.place;
    if (fresh != null && place == saved) {
      // Built on the place held now, not on [saved]: its name may have been
      // found while the fix was coming, and would be lost and asked for again.
      final held = place;
      final next = held != null && held.distanceKm(fresh) <= _samePlaceKm
          ? held
                .withAltitude(fresh.altitude ?? held.altitude)
                // Found there again: the card says when.
                .withTakenAt(fresh.takenAt ?? held.takenAt)
          : fresh;
      if (next != held ||
          next.altitude != held?.altitude ||
          next.takenAt != held?.takenAt) {
        place = next;
        var settings = current.settings;
        final moved = held != null && held.distanceKm(next) > _sameHeightKm;
        if (moved && settings.elevation != null) {
          settings = settings.copyWith(height: (typed: null, device: false));
          unawaited(_repository.saveSettings(settings));
        }
        state = AsyncData(PrayerState(settings: settings, place: next));
        unawaited(_repository.savePlace(next));
        _nameLater(next);
      }
    }
    final settings = state.value?.settings ?? current.settings;
    if (settings.needsSchedule) {
      await _schedule(settings, place, ifChanged: true);
    }
  }

  /// The read of the device's place under way, which a second tap joins
  /// rather than starting another (a fix can take 15 seconds).
  Future<PrayerPlace?>? _locating;

  /// Asks for the location, and notes why when it cannot be had: a reason
  /// the phone gives, else that no fix came.
  Future<PrayerPlace?> _requestPlace() =>
      _locating ??= _readPlace().whenComplete(() => _locating = null);

  Future<PrayerPlace?> _readPlace() async {
    final location = _location;
    final busy = ref.read(prayerLocatingProvider.notifier)..set(true);
    final problems = ref.read(locationProblemProvider.notifier);
    try {
      final place = await location.request();
      final problem = place == null
          ? await location.problem()
          : LocationProblem.none;
      problems.set(
        place == null && problem == LocationProblem.none
            ? LocationProblem.noFix
            : problem,
      );
      return place;
    } finally {
      busy.set(false);
    }
  }

  /// Finds [place]'s name in the background and keeps it with the place, so
  /// the screens can say "Nasr City, Cairo, Egypt" rather than numbers. Nothing
  /// waits for it; without a name the numbers still show. A name in the app's
  /// language stays; one in another language (the person changed it) is asked
  /// for again, and the old one stays until the new one comes.
  void _nameLater(PrayerPlace place) {
    if (place.name != null && place.nameLanguage == _languageCode) return;
    unawaited(_name(place));
  }

  String get _languageCode =>
      ref.read(settingsProvider).value?.localeCode ?? 'ar';

  Future<void> _name(PrayerPlace place) async {
    final code = _languageCode;
    final name = await ref.read(placeNameSourceProvider).nameOf((
      latitude: place.latitude,
      longitude: place.longitude,
    ), Locale(code));
    // The name can come after the provider was rebuilt or closed.
    if (!ref.mounted) return;
    final current = state.value;
    // Still the place asked about, and not named meanwhile.
    if (name == null || current == null || current.place != place) return;
    if (current.place?.name != null && current.place?.nameLanguage == code) {
      return;
    }
    // On the place held now, which may have a newer height than the one asked
    // about.
    final named = current.place!.withName(
      name.text,
      language: code,
      source: name.source,
    );
    state = AsyncData(PrayerState(settings: current.settings, place: named));
    unawaited(_repository.savePlace(named));
  }

  /// Reads the approximate location, asking for permission if needed. Call it
  /// from the person's tap. It asks for nothing else: the alerts are offered
  /// by the prayer times page, where they are.
  Future<PrayerResult> locate() async {
    final current = state.value;
    if (current == null) return PrayerResult.locationDenied;
    final place = await _requestPlace();
    if (place == null) return PrayerResult.locationDenied;
    unawaited(_repository.savePlace(place));
    await _apply(current.settings.copyWith(automaticLocation: true), place);
    _nameLater(place);
    return PrayerResult.ok;
  }

  /// Saves a selected map location. A confirmed device fix can refresh later;
  /// a manually adjusted place remains fixed.
  Future<void> setPlace(
    PrayerPlace place, {
    bool automaticLocation = false,
  }) async {
    final current = state.value;
    if (current == null) return;
    unawaited(_repository.savePlace(place));
    await _apply(
      current.settings.copyWith(automaticLocation: automaticLocation),
      place,
    );
    _nameLater(place);
  }

  /// Takes [place], which the Qibla or the mosques found, as the adhan's
  /// where it has none yet, so every page and the alerts see one place
  /// (D-234). Where it has one, nothing changes.
  Future<void> adopt(PrayerPlace place) async {
    final current = await future;
    if (!ref.mounted || current.place != null) return;
    final taken = place.rounded();
    unawaited(_repository.savePlace(taken));
    await _apply(
      current.settings.copyWith(automaticLocation: !taken.picked),
      taken,
    );
    if (ref.mounted) _nameLater(taken);
  }

  /// Reads the device location for a map preview without saving it.
  Future<PrayerPlace?> previewDeviceLocation() => _requestPlace();

  /// Turns the alert at the time of [prayer] on or off.
  Future<PrayerResult> setAlert(DailyPrayer prayer, bool on) => setAlerts({
    for (final item in DailyPrayer.values)
      if (item == prayer
          ? on
          : (state.value?.settings.alerts.contains(item) ?? false))
        item,
  });

  /// Turns the alert on for every prayer, or off for all.
  Future<PrayerResult> setAllAlerts(bool on) =>
      setAlerts(on ? DailyPrayer.values.toSet() : const {});

  /// Sets which prayers alert at their time. Turning one on asks for what is
  /// missing, so call it from the person's tap.
  Future<PrayerResult> setAlerts(Set<DailyPrayer> alerts) => _change(
    needsPermission: alerts.isNotEmpty,
    change: (settings) => settings.copyWith(alerts: alerts),
  );

  /// Turns the after-prayer adhkar reminder on or off.
  Future<PrayerResult> setAdhkarReminder(bool on) => _change(
    needsPermission: on,
    change: (settings) => settings.copyWith(adhkarReminder: on),
  );

  /// Chooses how the times are worked out; null follows the place.
  Future<void> setMethod(PrayerMethod? method) => _change(
    needsPermission: false,
    change: (settings) => method == null
        ? settings.copyWith(automaticMethod: true)
        : settings.copyWith(method: method),
  );

  /// Turns the reminder before each alerting prayer on or off.
  Future<void> setBeforeReminder(bool on) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(beforeReminder: on),
  );

  /// Lets the reminder before each prayer make its sound, or keeps it silent.
  Future<void> setBeforeSound(bool on) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(beforeSound: on),
  );

  /// Turns the notice at each prayer's iqama on or off. Turning it on asks for
  /// what is missing, so call it from the person's tap.
  /// Turns the hadith in the notice at a prayer's time on or off.
  Future<void> setHadithReminder(bool on) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(hadithReminder: on),
  );

  Future<PrayerResult> setIqamaReminder(bool on) => _change(
    needsPermission: on,
    change: (settings) => settings.copyWith(iqamaReminder: on),
  );

  /// Lets the iqama's notice make its sound, or keeps it silent.
  Future<void> setIqamaSound(bool on) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(iqamaSound: on),
  );

  /// Turns the iqama of [prayer] on or off, the others as they are.
  Future<void> setIqamaFor(DailyPrayer prayer, bool on) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(
      iqamaOff: on
          ? ({...settings.iqamaOff}..remove(prayer))
          : {...settings.iqamaOff, prayer},
    ),
  );

  /// Shows or hides the count down from the adhan to the iqama.
  Future<void> setIqamaCountdown(bool on) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(iqamaCountdown: on),
  );

  /// Puts the iqama of [prayer] [minutes] after its adhan, between
  /// [PrayerSettings.minIqama] and [PrayerSettings.maxIqama].
  Future<void> setIqamaMinutes(DailyPrayer prayer, int minutes) => _change(
    needsPermission: false,
    change: (settings) {
      final clamped = minutes.clamp(
        PrayerSettings.minIqama,
        PrayerSettings.maxIqama,
      );
      return settings.copyWith(
        iqamaMinutes: {
          for (final MapEntry(:key, :value) in settings.iqamaMinutes.entries)
            if (key != prayer) key: value,
          if (clamped != PrayerSettings.defaultIqamaMinutes[prayer])
            prayer: clamped,
        },
      );
    },
  );

  /// Puts every prayer's iqama back to the usual gap.
  Future<void> resetIqamaMinutes() => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(iqamaMinutes: const {}),
  );

  /// Makes the reminder before each prayer count down to its adhan, or not.
  Future<void> setBeforeCountdown(bool on) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(beforeCountdown: on),
  );

  /// Changes how long before the prayer its reminder comes.
  Future<void> setBeforeMinutes(int minutes) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(beforeMinutes: minutes),
  );

  /// Changes how long after the adhan the adhkar reminder comes; null goes
  /// back to the smart default, after the iqama and the prayer (D-126).
  Future<void> setAfterMinutes(int? minutes) => _change(
    needsPermission: false,
    change: (settings) => minutes == null
        ? settings.copyWith(automaticAfter: true)
        : settings.copyWith(afterMinutes: minutes),
  );

  /// Moves the time of [prayer] by [minutes], at most
  /// [PrayerTuning.maxOffset] either way; zero puts it back.
  Future<void> setOffset(DailyPrayer prayer, int minutes) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(
      offsets: {
        for (final MapEntry(:key, :value) in settings.offsets.entries)
          if (key != prayer) key: value,
        if (minutes != 0)
          prayer: minutes.clamp(
            -PrayerTuning.maxOffset,
            PrayerTuning.maxOffset,
          ),
      },
    ),
  );

  /// Puts every prayer back to the calculated time.
  Future<void> resetOffsets() => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(offsets: const {}),
  );

  /// Says whether the place is on summer time, or follows the phone's clock.
  Future<void> setDaylight(DaylightSaving daylight) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(daylight: daylight),
  );

  /// Sets the height the times are worked out at: [metres] the person typed,
  /// else the phone's GPS reading with [device], else none (sea level).
  Future<void> setElevation(int? metres, {bool device = false}) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(
      height: (
        typed: metres?.clamp(0, PrayerTuning.maxElevation),
        device: device,
      ),
    ),
  );

  /// Moves the Hijri date by [days], at most
  /// [PrayerSettings.maxHijriShift] either way.
  Future<void> setHijriShift(int days) => _change(
    needsPermission: false,
    change: (settings) => settings.copyWith(
      hijriShift: days.clamp(
        -PrayerSettings.maxHijriShift,
        PrayerSettings.maxHijriShift,
      ),
    ),
  );

  /// Opens the system page and replaces approximate alarms after approval.
  Future<bool> allowExactAlarms() async {
    final allowed = await _scheduler.requestExact();
    if (allowed) await reschedule();
    return allowed;
  }

  /// Replaces pending alarms using the current permissions and settings. With
  /// [ifChanged], only when they differ from what the phone holds.
  Future<void> reschedule({bool ifChanged = false}) async {
    final current = await future;
    if (current.settings.needsSchedule) {
      await _schedule(current.settings, current.place, ifChanged: ifChanged);
    }
  }

  Future<PrayerResult> _change({
    required bool needsPermission,
    required PrayerSettings Function(PrayerSettings) change,
  }) async {
    final current = state.value;
    if (current == null) return PrayerResult.locationDenied;
    var place = current.place;
    if (needsPermission) {
      if (!await _scheduler.requestPermission()) {
        return PrayerResult.notificationsDenied;
      }
      if (place == null) {
        place = await _requestPlace();
        if (place == null) return PrayerResult.locationDenied;
        unawaited(_repository.savePlace(place));
      }
    }
    await _apply(change(current.settings), place);
    return PrayerResult.ok;
  }

  /// How far the person may move before a height they typed no longer fits.
  static const double _sameHeightKm = 1;

  Future<void> _apply(PrayerSettings settings, PrayerPlace? place) async {
    final previous = state.value;
    final before = previous?.place;
    // A height typed for one place is not the height of another: it is dropped
    // when the place moves on (not for the few metres a GPS fix wanders).
    if (settings.elevation != null &&
        before != null &&
        place != null &&
        before.distanceKm(place) > _sameHeightKm) {
      settings = settings.copyWith(height: (typed: null, device: false));
    }
    state = AsyncData(PrayerState(settings: settings, place: place));
    try {
      await _repository.saveSettings(settings);
      await _schedule(settings, place);
    } on Object catch (error) {
      AppLogger.debug('Prayer settings failed: ${error.runtimeType}');
      if (previous != null) state = AsyncData(previous);
    }
  }

  /// Hands [atTime] to the adhan player. Returns whether it took them: it
  /// needs the style switched on, a platform that can play by itself, and
  /// exact alarms (a late adhan is worse than a normal notification).
  Future<bool> _scheduleAdhan(
    AppLocalizations l10n,
    Iterable<PrayerAlert> atTime,
    String Function(PrayerAlert alert) bodyOf,
    String Function(PrayerAlert alert) targetOf,
  ) async {
    final platform = ref.read(adhanPlatformProvider);
    try {
      final settings = await ref.read(adhanSettingsProvider.future);
      final usable =
          atTime.isNotEmpty &&
          ref.read(featuresProvider).has(AppFeature.adhan) &&
          settings.playAdhan &&
          await platform.isSupported() &&
          await _scheduler.canScheduleExact();
      if (!usable) {
        await platform.cancelAll();
        return false;
      }
      final config = await buildAdhanConfig(
        settings: settings,
        voices: await ref.read(adhanCatalogProvider.future),
        store: ref.read(voiceStoreProvider),
        l10n: l10n,
      );
      final taken = await platform.schedule([
        for (final alert in atTime)
          AdhanAlarm(
            id: alert.id,
            key: alert.key,
            at: alert.at,
            title: l10n.prayerAlertTitle(_alertName(l10n, alert)),
            body: bodyOf(alert),
            payload: targetOf(alert),
            fajr: alert.prayer == DailyPrayer.fajr,
            announce: _isJumuah(alert) ? 'jumuah' : alert.prayer.name,
          ),
      ], config);
      // A plan the platform did not take may have left an older one armed:
      // it goes, so the notices that come instead do not ring twice.
      if (!taken) await platform.cancelAll();
      return taken;
    } on Object catch (error) {
      // Whatever went wrong, the alerts stay: as normal notifications.
      AppLogger.debug('Adhan schedule failed: ${error.runtimeType}');
      return false;
    }
  }

  /// Hands the notices Android keeps itself to the platform, replacing those
  /// it had. With none, it removes them. Says what became of them.
  Future<PrayerSoonResult> _scheduleSoon(
    AppLocalizations l10n, {
    required bool rtl,
    required bool sound,
    required List<PrayerSoonAlarm> alarms,
  }) async {
    final platform = ref.read(prayerSoonPlatformProvider);
    if (alarms.isEmpty) {
      await platform.cancelAll();
      return PrayerSoonResult.taken;
    }
    // The adhan's ways of stopping silence the notices' voices too.
    final adhan =
        ref.read(adhanSettingsProvider).value ?? const AdhanSettings();
    return platform.schedule(
      alarms,
      PrayerSoonConfig(
        dismissLabel: l10n.prayerSoonDismiss,
        sound: sound,
        stopWhenFlipped: adhan.stopWhenFlipped,
        stopWithVolumeKeys: adhan.stopWithVolumeKeys,
        settingsLabel: l10n.notificationSettings,
        payload: ReminderPayload.prayerTimes,
        settingsPayload: ReminderChannel.prayerSoonFajr.settings,
        rtl: rtl,
      ),
    );
  }

  /// How many days ahead the alerts are planned. Android arms only the next
  /// adhan at a time and takes the rest from its own list, so a month costs
  /// nothing and the adhan goes on even when the app is not opened. iOS
  /// keeps at most 64 pending notifications, so a week.
  static int get planDays =>
      defaultTargetPlatform == TargetPlatform.android ? 30 : 7;

  /// The most prayer notifications handed to the notifications plugin at
  /// once: on iOS within its 64, leaving room for the adhkar reminders; on
  /// Android (only when the app's own scheduler did not take them) well below
  /// the alarms a phone allows an app.
  static int get notificationLimit =>
      defaultTargetPlatform == TargetPlatform.android ? 300 : 48;

  /// How late a plain notice may still be shown on Android, when the phone
  /// held its alarm back. The reminder before a prayer is shown until the
  /// adhan.
  static Duration _lateness(PrayerAlertKind kind) => switch (kind) {
    PrayerAlertKind.atTime => const Duration(minutes: 30),
    PrayerAlertKind.iqama => const Duration(minutes: 15),
    // A count down ends at its iqama.
    PrayerAlertKind.iqamaCountdown => Duration.zero,
    PrayerAlertKind.afterPrayer => const Duration(hours: 1),
    PrayerAlertKind.beforePrayer => Duration.zero,
    PrayerAlertKind.sunrise => const Duration(minutes: 30),
  };

  /// Plans the alerts for [settings] at [place]. Replacing a plan cancels
  /// and recreates a month of alarms, so plans run one at a time (an older
  /// start-up or voice-change plan never lands after a newer one), and a plan
  /// still waiting its turn is replaced by the newer one rather than run:
  /// thirty taps on a stepper plan at most twice, not thirty times. The
  /// future completes once the plan that covers this call is made.
  Future<void> _schedule(
    PrayerSettings settings,
    PrayerPlace? place, {
    bool ifChanged = false,
  }) {
    // A plan still waiting is replaced by this one, which may be skipped only
    // when both might be.
    _waitingIfChanged = ifChanged && (_waitingRun == null || _waitingIfChanged);
    _waitingPlan = (settings: settings, place: place);
    final waiting = _waitingRun;
    if (waiting != null) return waiting;
    final next = _scheduleQueue.then((_) {
      final plan = _waitingPlan!;
      final onlyIfChanged = _waitingIfChanged;
      _waitingPlan = null;
      _waitingRun = null;
      // Queued before the provider was closed: nothing is left to plan with.
      if (!ref.mounted) return null;
      return ref
          .read(planGateProvider)
          .run(
            'prayers',
            ifChanged: onlyIfChanged,
            inputs: () => _planInputs(plan.settings, plan.place),
            plan: () => _replaceSchedule(plan.settings, plan.place),
          );
    });
    _waitingRun = next;
    _scheduleQueue = next;
    return next;
  }

  /// The newest plan not started yet, and the run that will make it.
  ({PrayerSettings settings, PrayerPlace? place})? _waitingPlan;
  Future<void>? _waitingRun;
  bool _waitingIfChanged = false;

  /// Everything the alerts for [settings] at [place] are made from.
  Future<Object?> _planInputs(
    PrayerSettings settings,
    PrayerPlace? place,
  ) async {
    // What still loads would read as its default, and be planned for twice.
    await ref.read(settingsProvider.future);
    final app = ref.read(settingsProvider).value;
    final features = ref.read(featuresProvider);
    final adhan = await ref.read(adhanSettingsProvider.future);
    // The recordings' files, which come and go apart from the choice of them.
    final files = await buildAdhanConfig(
      settings: adhan,
      voices: await ref.read(adhanCatalogProvider.future),
      store: ref.read(voiceStoreProvider),
      l10n: lookupAppLocalizations(Locale(app?.localeCode ?? 'ar')),
    );
    return [
      settings.toJson(),
      PrayerState(
        settings: settings,
        place: place,
      ).timesInputs(ref.read(clockProvider)()),
      app?.localeCode,
      app?.appArabicDigits,
      features.has(AppFeature.prayerTimes),
      features.has(AppFeature.adhan),
      // The notices' hadith come from the list as well as the switch.
      features.has(AppFeature.prayerHadith),
      PrayerHadithSource.sha256Hex,
      PrayerHadith.fridayAyahId,
      PrayerHadithBook.notUrging.join(','),
      planDays,
      [
        adhan.playAdhan,
        adhan.announce,
        adhan.duaAfter,
        adhan.dua.name,
        adhan.stopWhenFlipped,
        adhan.stopWithVolumeKeys,
        adhan.sunriseBirds,
        adhan.voiceId,
        adhan.fajrVoiceId,
        files.voicePath,
        files.fajrVoicePath,
        files.duaPath,
      ],
    ];
  }

  /// The hadith list, when the plan's notices are to carry hadith: the person
  /// has them on and the feature is on. `whole` is false when they are wanted and
  /// the list could not be read, so the plan is made without them and is not
  /// noted as made: the next start tries again.
  Future<({PrayerHadithBook? book, bool whole})> _hadithBook(
    PrayerSettings settings,
  ) async {
    if (!settings.hadithReminder ||
        settings.alerts.isEmpty ||
        !ref.read(featuresProvider).has(AppFeature.prayerHadith)) {
      return (book: null, whole: true);
    }
    try {
      final list = await ref.read(prayerHadithBookProvider.future);
      PrayerHadith? ayah;
      try {
        ayah = await ref.read(fridayAyahProvider.future);
      } on Object catch (error) {
        AppLogger.debug('Friday ayah unread: ${error.runtimeType}');
      }
      return (
        book: PrayerHadithBook(list.hadiths, fridayAyah: ayah),
        whole: ayah != null,
      );
    } on Object catch (error) {
      AppLogger.debug('Prayer hadith unread: ${error.runtimeType}');
      return (book: null, whole: false);
    }
  }

  /// Returns whether the phone was given the plan.
  Future<bool> _replaceSchedule(
    PrayerSettings settings,
    PrayerPlace? place,
  ) async {
    try {
      final needed =
          settings.needsSchedule &&
          place != null &&
          ref.read(featuresProvider).has(AppFeature.prayerTimes);
      // What the new notices are made from is read before the old ones are
      // cancelled: reading the Quran for the Friday ayah takes a while, and a
      // run ended meanwhile must leave the phone its alerts.
      ({PrayerHadithBook? book, bool whole}) hadith = (book: null, whole: true);
      if (needed) {
        // In the background the settings are still loading: the notices wait
        // for them, so they come in the person's language and digits.
        try {
          await ref.read(settingsProvider.future);
        } on Object catch (error) {
          AppLogger.debug('Settings unread for the plan: ${error.runtimeType}');
        }
        if (!ref.mounted) return false;
        // An iPhone's count downs first, before the slower reading and the
        // notices: the app may be open only for a moment.
        try {
          await _planActivities(place, settings);
        } on Object catch (error) {
          // Never at the notices' cost.
          AppLogger.debug('Count downs unplanned: ${error.runtimeType}');
        }
        if (!ref.mounted) return false;
        hadith = await _hadithBook(settings);
        if (!ref.mounted) return false;
      }
      for (final id in await _scheduler.pendingIds()) {
        if (PrayerAlertPlan.owns(id)) await _scheduler.cancel(id);
      }
      if (!needed) {
        await ref.read(adhanPlatformProvider).cancelAll();
        await ref.read(prayerSoonPlatformProvider).cancelAll();
        await _planActivities(null, null);
        return true;
      }
      final language = ref.read(settingsProvider).value?.localeCode ?? 'ar';
      final l10n = lookupAppLocalizations(Locale(language));
      final alerts = PrayerAlertPlan.compute(
        place: place,
        settings: settings,
        now: ref.read(clockProvider)(),
        days: planDays,
        // Only Android counts down inside a notification.
        countdown: defaultTargetPlatform == TargetPlatform.android,
        sunrise:
            ref.read(adhanSettingsProvider).value?.sunriseBirds ??
            const AdhanSettings().sunriseBirds,
      );
      final number = ref.read(digitsFormatterProvider);
      final digits = ref.read(displayDigitsFormatterProvider);
      // The schedule may be made before the app's screens have loaded the
      // language's dates.
      await initializeDateFormatting(language);
      String clock(DateTime at) => digits(DateFormat.jm(language).format(at));
      final shift = settings.hijriShift;
      final method = settings.method ?? PrayerMethod.forPlace(place);
      final tuning = settings.tuningAt(place);

      // The day's hadith of [alert]'s notice, or null without hadith: before
      // a prayer about getting ready for it, at its adhan about praying,
      // after it about what is said then.
      PrayerHadith? hadithOf(PrayerAlert alert) {
        final occasion = switch (alert.kind) {
          PrayerAlertKind.beforePrayer => HadithOccasion.before,
          PrayerAlertKind.atTime => HadithOccasion.adhan,
          PrayerAlertKind.afterPrayer => HadithOccasion.after,
          PrayerAlertKind.iqama ||
          PrayerAlertKind.iqamaCountdown ||
          PrayerAlertKind.sunrise => null,
        };
        return occasion == null
            ? null
            : hadith.book?.shownAt(occasion, alert.prayer, alert.day);
      }

      // [words] with the hadith of [alert]'s notice under them.
      String withHadith(String words, PrayerAlert alert) => [
        words,
        if (hadithOf(alert) case final said?)
          PrayerHadithText.body(l10n, said, number),
      ].join('\n');

      // What the notice at a prayer's time says: on an Eid's morning, when
      // its prayer is; when Dhul-Hijjah's ten days begin, and on Eid al-Fitr's
      // eve, the takbeer; the sunnah prayed before the prayer; the day's hadith
      // about praying it; else where tapping it leads.
      String atTimeBody(PrayerAlert alert) {
        final fajr = alert.prayer == DailyPrayer.fajr;
        final eid = fajr ? Eid.on(alert.day, shift: shift) : null;
        final lines = [
          if (eid != null)
            l10n.eidMorningBody(
              eidName(l10n, eid),
              clock(
                Eid.prayerTime(
                  PrayerDay.compute(place, method, alert.day, tuning: tuning),
                ),
              ),
            ),
          if (fajr && Takbeer.tenDaysBegin(alert.day, shift: shift))
            l10n.takbeerTenDays,
          if (alert.prayer == DailyPrayer.maghrib &&
              Takbeer.fitrEve(alert.day, shift: shift))
            l10n.takbeerFitrEve,
          ?_sunnahBefore(l10n, alert),
          if (hadithOf(alert) case final said?)
            PrayerHadithText.body(l10n, said, number),
        ];
        return lines.isEmpty ? l10n.prayerAlertBody : lines.join('\n');
      }

      // What a tap on a notice opens: its hadith's page, else the times.
      String hadithTarget(PrayerAlert alert) {
        final said = hadithOf(alert);
        return said == null
            ? ReminderPayload.prayerTimes
            : PrayerHadithText.payload(said);
      }

      // The adhkar after a prayer, with the takbeer said after it from
      // Arafah to the days of Tashreeq, and the sunnah prayed after it.
      String afterBody(PrayerAlert alert) => [
        l10n.adhkarPrayerReminderBody(prayerName(l10n, alert.prayer)),
        if (Takbeer.afterPrayer(alert.prayer, alert.day, shift: shift))
          l10n.takbeerAfterPrayer,
        ?_sunnahAfter(l10n, alert),
      ].join('\n');

      // The adhan that plays by itself takes the at-time alerts when the phone
      // can; otherwise they stay normal notifications.
      final byAdhan = await _scheduleAdhan(
        l10n,
        alerts.where((alert) => alert.kind == PrayerAlertKind.atTime),
        atTimeBody,
        hadithTarget,
      );
      final notices = [
        for (final alert in alerts)
          if (!byAdhan || alert.kind != PrayerAlertKind.atTime) alert,
      ];
      // iOS plays no long sound by itself: its alert at prayer time rings
      // with the adhan's opening (the Fajr adhan's at Fajr) when the adhan
      // is on.
      final iosSounds =
          defaultTargetPlatform == TargetPlatform.iOS &&
          await ref.read(iosAdhanSoundsProvider).install();
      final iosAdhan =
          iosSounds &&
          (ref.read(adhanSettingsProvider).value?.playAdhan ?? true);
      final minutes = settings.beforeMinutes;
      final android = defaultTargetPlatform == TargetPlatform.android;
      // On Android the reminder before a prayer counts down to the adhan in a
      // notification of its own, which the platform shows; elsewhere, and
      // without the countdown, it is a normal notification whose words say
      // how long is left.
      final countdown = settings.beforeCountdown && android;
      DateTime adhanOf(PrayerAlert alert) =>
          alert.at.add(Duration(minutes: minutes));
      PrayerSoonAlarm soonOf(PrayerAlert alert) {
        final adhan = adhanOf(alert);
        final channel = _soonChannel(alert);
        return PrayerSoonAlarm(
          id: alert.id,
          key: alert.key,
          at: alert.at,
          adhan: adhan,
          title: l10n.prayerSoonTitle(_alertName(l10n, alert)),
          body: l10n.prayerSoonCountdownBody(clock(adhan)),
          channel: channel.id,
          channelName: l10n.prayerSoonChannelNamed(_alertName(l10n, alert)),
          sound: channel.sound!,
          detail: switch (hadithOf(alert)) {
            final said? => PrayerHadithText.body(l10n, said, number),
            null => null,
          },
          payload: hadithTarget(alert),
        );
      }

      PrayerSoonAlarm toIqamaOf(PrayerAlert alert) {
        final iqama = alert.at.add(
          Duration(minutes: settings.iqamaAfter(alert.prayer)),
        );
        final prayer = _alertName(l10n, alert);
        return PrayerSoonAlarm(
          id: alert.id,
          key: alert.key,
          at: alert.at,
          adhan: iqama,
          title: l10n.iqamaCountdownTitle(prayer),
          body: l10n.iqamaCountdownBody(clock(iqama)),
          channel: ReminderChannel.iqamaCountdown.id,
          channelName: l10n.iqamaCountdownChannelName,
          sound: null,
          // The adhan is playing when it comes.
          silent: true,
        );
      }

      _PlainNotice plainOf(PrayerAlert alert) {
        final prayer = _alertName(l10n, alert);
        return switch (alert.kind) {
          PrayerAlertKind.iqamaCountdown => throw StateError(
            'A count down has no plain form',
          ),
          PrayerAlertKind.beforePrayer => (
            title: l10n.prayerSoonTitle(prayer),
            body: withHadith(
              l10n.prayerSoonBody(minutes, number(minutes)),
              alert,
            ),
            channel: _soonChannel(alert),
            channelName: l10n.prayerSoonChannelNamed(prayer),
            payload: hadithTarget(alert),
            exact: true,
            iosSound: iosSounds
                ? LibraryIosAdhanSounds.forChannel(_soonChannel(alert))
                : null,
            silent: !settings.beforeSound,
            until: adhanOf(alert),
          ),
          PrayerAlertKind.iqama => (
            title: l10n.iqamaTitle(prayer),
            body: l10n.iqamaBody,
            channel: ReminderChannel.iqama,
            channelName: l10n.iqamaChannelName,
            payload: ReminderPayload.prayerTimes,
            exact: true,
            iosSound: iosSounds
                ? LibraryIosAdhanSounds.forChannel(ReminderChannel.iqama)
                : null,
            silent: !settings.iqamaSound,
            until: alert.at.add(_lateness(alert.kind)),
          ),
          PrayerAlertKind.atTime => (
            title: l10n.prayerAlertTitle(prayer),
            body: atTimeBody(alert),
            channel: ReminderChannel.prayer,
            channelName: l10n.prayerChannelName,
            // On iOS, the notice that starts the whole adhan in the app.
            payload: iosAdhan
                ? ReminderPayload.adhanNotice(
                    alert.at,
                    fajr: alert.prayer == DailyPrayer.fajr,
                    hadith: hadithOf(alert)?.id,
                  )
                : hadithTarget(alert),
            exact: true,
            iosSound: iosAdhan
                ? LibraryIosAdhanSounds.of(
                    fajr: alert.prayer == DailyPrayer.fajr,
                  )
                : null,
            silent: false,
            until: alert.at.add(_lateness(alert.kind)),
          ),
          PrayerAlertKind.sunrise => (
            title: l10n.sunriseTitle,
            body: l10n.sunriseBody,
            channel: ReminderChannel.sunrise,
            channelName: l10n.sunriseChannelName,
            payload: ReminderPayload.prayerTimes,
            exact: true,
            iosSound: iosSounds
                ? LibraryIosAdhanSounds.forChannel(ReminderChannel.sunrise)
                : null,
            silent: false,
            until: alert.at.add(_lateness(alert.kind)),
          ),
          PrayerAlertKind.afterPrayer => (
            title: l10n.adhkarPrayerReminderTitle,
            body: withHadith(afterBody(alert), alert),
            channel: ReminderChannel.adhkar,
            channelName: l10n.adhkarReminderChannel,
            payload: ReminderPayload.forCollection(afterPrayerCollectionId),
            exact: false,
            iosSound: null,
            silent: false,
            until: alert.at.add(_lateness(alert.kind)),
          ),
        };
      }

      bool counts(PrayerAlert alert) =>
          countdown && alert.kind == PrayerAlertKind.beforePrayer;

      // Android keeps every prayer notice itself, handed over in one call:
      // the plugin takes them one at a time and rewrites its whole list for
      // each, which held the app's start for seconds.
      if (android) {
        final taken = await _scheduleSoon(
          l10n,
          rtl: language == 'ar',
          sound: settings.beforeSound,
          alarms: [
            for (final alert in notices)
              if (alert.kind == PrayerAlertKind.iqamaCountdown)
                toIqamaOf(alert)
              else if (counts(alert))
                soonOf(alert)
              else
                _plainAlarm(alert, plainOf(alert)),
          ],
        );
        if (taken == PrayerSoonResult.taken) return hadith.whole;
        // An engine with no way to reach Android's scheduler (the one the
        // audio service starts without a screen, when the system resumes
        // the media session) has not changed the notices it keeps: the
        // plugin is not given a second copy under the same ids, which rang
        // the iqama twice and showed the plain reminder over the
        // countdown. The plan is not noted as made, so the next start that
        // has the channels makes it.
        if (taken == PrayerSoonResult.absent) return false;
        // The plugin takes them instead: an older plan Android still holds
        // goes, so they do not ring twice.
        await ref.read(prayerSoonPlatformProvider).cancelAll();
      } else {
        await ref.read(prayerSoonPlatformProvider).cancelAll();
      }
      // Elsewhere, or when Android did not take them: the plugin, within its
      // limit, and without the countdowns.
      // On iOS the last of them is followed by a notice to open the app, as
      // nothing plans again until it is opened.
      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      final planned = PrayerAlertPlan.within([
        for (final alert in notices)
          if (alert.kind != PrayerAlertKind.iqamaCountdown) alert,
      ], ios ? notificationLimit - 1 : notificationLimit);
      for (final alert in planned) {
        final notice = plainOf(alert);
        await _scheduler.scheduleOnce(
          id: alert.id,
          at: alert.at,
          title: notice.title,
          body: notice.body,
          channel: notice.channel,
          channelName: notice.channelName,
          payload: notice.payload,
          exact: notice.exact,
          iosSound: notice.iosSound,
          silent: notice.silent,
          settingsLabel: l10n.notificationSettings,
        );
      }
      if (ios && planned.isNotEmpty) {
        await _scheduler.scheduleOnce(
          id: PrayerAlertPlan.renewId,
          at: planned.last.at.add(const Duration(minutes: 1)),
          title: l10n.prayerRenewTitle,
          body: l10n.prayerRenewBody,
          channel: ReminderChannel.prayer,
          channelName: l10n.prayerChannelName,
          payload: ReminderPayload.prayerTimes,
        );
      }
      return hadith.whole;
    } on Object catch (error) {
      AppLogger.debug('Prayer schedule failed: ${error.runtimeType}');
      return false;
    }
  }

  /// Hands the iPhone the count downs of [settings] at [place], beside its
  /// notices; none without them.
  Future<void> _planActivities(
    PrayerPlace? place,
    PrayerSettings? settings,
  ) async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    final language = ref.read(settingsProvider).value?.localeCode ?? 'ar';
    final l10n = lookupAppLocalizations(Locale(language));
    final digits = ref.read(displayDigitsFormatterProvider);
    String clock(DateTime at) => digits(DateFormat.jm(language).format(at));
    final activities = <PrayerActivity>[];
    if (place != null && settings != null) {
      await initializeDateFormatting(language);
      for (final countdown in PrayerCountdown.compute(
        place: place,
        settings: settings,
        now: ref.read(clockProvider)(),
      )) {
        final prayer = prayerNameOn(l10n, countdown.prayer, countdown.day);
        final iqama = countdown.iqama;
        final before = countdown.before != null;
        final toIqama = iqama == null
            ? ''
            : l10n.iqamaCountdownBody(clock(iqama));
        activities.add(
          PrayerActivity(
            key: countdown.key,
            start: countdown.start,
            turn: countdown.turn,
            end: countdown.end,
            title: before
                ? l10n.prayerSoonTitle(prayer)
                : l10n.iqamaCountdownTitle(prayer),
            line: before
                ? l10n.prayerSoonCountdownBody(clock(countdown.adhan))
                : toIqama,
            afterTitle: !before
                ? l10n.iqamaTitle(prayer)
                : iqama == null
                ? l10n.prayerAlertTitle(prayer)
                : l10n.iqamaCountdownTitle(prayer),
            afterLine: before ? toIqama : '',
          ),
        );
      }
    }
    await ref
        .read(prayerActivityPlatformProvider)
        .plan(
          activities,
          rtl: language == 'ar',
          arabicDigits:
              language == 'ar' &&
              (ref.read(settingsProvider).value?.appArabicDigits ?? true),
        );
  }

  /// [notice] as Android shows it itself.
  static PrayerSoonAlarm _plainAlarm(PrayerAlert alert, _PlainNotice notice) =>
      PrayerSoonAlarm.plain(
        id: alert.id,
        key: alert.key,
        at: alert.at,
        until: notice.until,
        title: notice.title,
        body: notice.body,
        channel: notice.channel.id,
        channelName: notice.channelName,
        sound: notice.channel.sound,
        // The iqama stops an adhan still playing.
        endsAdhan: notice.channel == ReminderChannel.iqama,
        silent: notice.silent,
        payload: notice.payload,
        settingsPayload: notice.channel.settings,
      );

  /// The channel of the reminder before [alert]'s prayer: one for each, and
  /// one for the Friday prayer.
  static ReminderChannel _soonChannel(PrayerAlert alert) => _isJumuah(alert)
      ? ReminderChannel.prayerSoonJumuah
      : switch (alert.prayer) {
          DailyPrayer.fajr => ReminderChannel.prayerSoonFajr,
          DailyPrayer.dhuhr => ReminderChannel.prayerSoonDhuhr,
          DailyPrayer.asr => ReminderChannel.prayerSoonAsr,
          DailyPrayer.maghrib => ReminderChannel.prayerSoonMaghrib,
          DailyPrayer.isha => ReminderChannel.prayerSoonIsha,
        };

  /// Whether [alert] is Dhuhr on a Friday: the Friday prayer.
  static bool _isJumuah(PrayerAlert alert) => alert.prayer.isJumuahOn(alert.at);

  /// The sunnah prayed before [alert]'s prayer: Fajr's two rak'ahs, Dhuhr's
  /// four. The Friday prayer has no set sunnah before it.
  static String? _sunnahBefore(AppLocalizations l10n, PrayerAlert alert) =>
      switch (alert.prayer) {
        _ when _isJumuah(alert) => null,
        DailyPrayer.fajr => l10n.sunnahBeforeFajr,
        DailyPrayer.dhuhr => l10n.sunnahBeforeDhuhr,
        _ => null,
      };

  /// The sunnah prayed after [alert]'s prayer, which the reminder of the
  /// adhkar after it carries: two rak'ahs after Dhuhr, Maghrib and Isha, and
  /// after the Friday prayer four (or two at home). None after Fajr or Asr,
  /// when voluntary prayer is not prayed.
  static String? _sunnahAfter(AppLocalizations l10n, PrayerAlert alert) =>
      switch (alert.prayer) {
        _ when _isJumuah(alert) => l10n.sunnahAfterJumuah,
        DailyPrayer.dhuhr => l10n.sunnahAfterDhuhr,
        DailyPrayer.maghrib => l10n.sunnahAfterMaghrib,
        DailyPrayer.isha => l10n.sunnahAfterIsha,
        DailyPrayer.fajr || DailyPrayer.asr => null,
      };

  /// The prayer's name as an alert says it: the Friday prayer by its own.
  static String _alertName(AppLocalizations l10n, PrayerAlert alert) =>
      _isJumuah(alert) ? l10n.prayerJumuah : prayerName(l10n, alert.prayer);
}

/// The name of [prayer] on [day]: Dhuhr on a Friday is the Friday prayer.
String prayerNameOn(AppLocalizations l10n, DailyPrayer prayer, DateTime day) =>
    prayer.isJumuahOn(day) ? l10n.prayerJumuah : prayerName(l10n, prayer);

/// The localized name of [eid]: «عيد الفطر».
String eidName(AppLocalizations l10n, Eid eid) => switch (eid) {
  Eid.fitr => l10n.eidFitr,
  Eid.adha => l10n.eidAdha,
};

/// The localized name of [prayer].
String prayerName(AppLocalizations l10n, DailyPrayer prayer) =>
    switch (prayer) {
      DailyPrayer.fajr => l10n.prayerFajr,
      DailyPrayer.dhuhr => l10n.prayerDhuhr,
      DailyPrayer.asr => l10n.prayerAsr,
      DailyPrayer.maghrib => l10n.prayerMaghrib,
      DailyPrayer.isha => l10n.prayerIsha,
    };

/// A prayer notice without a countdown, as either the plugin or Android shows
/// it: its words, channel, what a tap opens, its sound, and how late it may
/// still come.
typedef _PlainNotice = ({
  String title,
  String body,
  ReminderChannel channel,
  String channelName,
  String payload,
  bool exact,
  String? iosSound,
  bool silent,
  DateTime until,
});
