import 'package:flutter/widgets.dart' show Locale;

import 'dart:async';

import 'package:mre_quran/core/maps/google_storage.dart';
import 'package:mre_quran/core/haptics/haptics.dart';
import 'package:mre_quran/features/adhkar/data/adhkar_progress_repository.dart';
import 'package:mre_quran/features/adhkar/data/adhkar_source.dart';
import 'package:mre_quran/features/adhkar/data/favorites_repository.dart';
import 'package:mre_quran/features/prayer/data/location_source.dart';
import 'package:mre_quran/features/prayer/data/prayer_repository.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/features/adhkar/data/reminders_repository.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_progress.dart';
import 'package:mre_quran/features/adhkar/domain/dhikr.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/adhkar/domain/quran_passage.dart';
import 'package:mre_quran/features/adhkar/domain/reminder_setting.dart';
import 'package:mre_quran/core/maps/place_name.dart';
import 'package:mre_quran/core/widgets/app_pin_map.dart';

/// The two groups the fixtures use.
const AdhkarGroup kDaily = AdhkarGroup(
  id: 'daily',
  titles: {'ar': 'الأذكار اليومية', 'en': 'Daily adhkar'},
  icon: AdhkarIcon.sunrise,
);

/// Prayer group.
const AdhkarGroup kPrayer = AdhkarGroup(
  id: 'prayer',
  titles: {'ar': 'الصلاة والمسجد', 'en': 'Prayer and the mosque'},
  icon: AdhkarIcon.prayer,
);

/// A dhikr with the given repeat count and a source, or with none when
/// [evidence] is false (a dua may have no evidence).
Dhikr dhikr(
  int order, {
  int repeat = 1,
  int variant = 0,
  String? virtue,
  Set<String> onlyAfter = const {},
  bool evidence = true,
}) => Dhikr(
  order: order,
  text: 'ذكر $order',
  repeat: repeat,
  repeatLabel: 'مرة',
  source: evidence ? 'المصدر $order' : null,
  variant: variant,
  virtue: virtue,
  onlyAfter: onlyAfter,
);

/// Two small collections: morning at 05:30 and evening at 17:30.
AdhkarCatalog fixtureCatalog() => AdhkarCatalog(
  [
    AdhkarCollection(
      id: 'morning',
      titles: const {'ar': 'أذكار الصباح', 'en': 'Morning adhkar'},
      icon: AdhkarIcon.sunrise,
      group: kDaily,
      reminderMinutes: 330,
      entries: [
        dhikr(1, virtue: 'فضل'),
        dhikr(2, repeat: 3),
      ],
    ),
    AdhkarCollection(
      id: 'evening',
      titles: const {'ar': 'أذكار المساء', 'en': 'Evening adhkar'},
      icon: AdhkarIcon.sunset,
      group: kDaily,
      reminderMinutes: 1050,
      entries: [dhikr(1), dhikr(2, repeat: 2)],
    ),
  ],
  groups: [kDaily],
);

/// Morning, evening and sleep, the three lists with a reminder time as the
/// bundled catalog has them.
AdhkarCatalog fixtureCatalogWithSleep() => AdhkarCatalog(
  [
    ...fixtureCatalog().collections,
    AdhkarCollection(
      id: 'sleep',
      titles: const {'ar': 'أذكار النوم', 'en': 'Sleep adhkar'},
      icon: AdhkarIcon.sleep,
      group: kDaily,
      reminderMinutes: 1350,
      entries: [dhikr(1)],
    ),
  ],
  groups: [kDaily],
);

/// Morning and evening plus an after-prayer list that keeps its counts for
/// 30 minutes.
AdhkarCatalog fixtureCatalogWithPrayer() {
  final base = fixtureCatalog();
  return AdhkarCatalog(
    [
      ...base.collections,
      AdhkarCollection(
        id: 'after_prayer',
        titles: const {'ar': 'أذكار بعد الصلاة', 'en': 'After prayer'},
        icon: AdhkarIcon.generic,
        group: kPrayer,
        sessionWindowMinutes: 30,
        entries: [dhikr(1, repeat: 3), dhikr(2)],
      ),
      AdhkarCollection(
        id: 'sleep',
        titles: const {'ar': 'أذكار النوم', 'en': 'Sleep'},
        icon: AdhkarIcon.generic,
        group: kDaily,
        entries: [dhikr(1)],
      ),
    ],
    groups: [kDaily, kPrayer],
  );
}

/// A group of the duas section.
const AdhkarGroup kTravel = AdhkarGroup(
  id: 'travel',
  titles: {'ar': 'السفر والحج', 'en': 'Travel and Hajj'},
  icon: AdhkarIcon.travel,
  section: AdhkarSection.duas,
);

/// Morning and evening, and a dua for riding in the duas section.
AdhkarCatalog fixtureCatalogWithDuas() {
  final base = fixtureCatalog();
  return AdhkarCatalog(
    [
      ...base.collections,
      AdhkarCollection(
        id: 'ride',
        titles: const {'ar': 'دعاء الركوب', 'en': 'Riding'},
        icon: AdhkarIcon.travel,
        group: kTravel,
        entries: [dhikr(1), dhikr(2)],
      ),
    ],
    groups: [kDaily, kTravel],
  );
}

/// Serves [fixtureCatalog] without touching assets.
class FakeAdhkarSource extends AdhkarSource {
  FakeAdhkarSource([AdhkarCatalog? catalog, this.hold])
    : _catalog = catalog ?? fixtureCatalog();

  final AdhkarCatalog _catalog;

  /// When set, the lists are read only once it completes.
  final Future<void>? hold;

  @override
  Future<AdhkarCatalog> load() async {
    await hold;
    return _catalog;
  }
}

class MemoryAdhkarProgressRepository implements AdhkarProgressRepository {
  AdhkarProgress? saved;
  bool fail = false;

  @override
  Future<AdhkarProgress> load(String day) async =>
      saved != null && saved!.day == day ? saved! : AdhkarProgress(day: day);

  @override
  Future<void> save(AdhkarProgress progress) async {
    if (fail) throw StateError('Storage unavailable');
    saved = progress;
  }
}

class MemoryRemindersRepository implements RemindersRepository {
  Map<String, ReminderSetting> saved = {};
  bool fail = false;

  /// When set, the reminders are read only once it completes.
  Future<void>? hold;

  @override
  Future<Map<String, ReminderSetting>> load() async {
    await hold;
    return saved;
  }

  @override
  Future<void> save(Map<String, ReminderSetting> settings) async {
    if (fail) throw StateError('Storage unavailable');
    saved = settings;
  }
}

/// A one-off notice as it was handed over.
typedef OnceNotice = ({
  DateTime at,
  String title,
  String body,
  String payload,
  ReminderChannel channel,
  bool exact,
  bool silent,
  String? settingsLabel,
});

/// Records what would be scheduled.
class FakeReminderScheduler implements ReminderScheduler {
  FakeReminderScheduler({this.allow = true, this.launch});

  bool allow;
  int permissionRequests = 0;
  final Map<
    int,
    ({
      int minutes,
      String title,
      String body,
      String payload,
      String? settingsLabel,
    })
  >
  scheduled = {};

  /// The weekday of each reminder scheduled for one day of the week.
  final Map<int, int> weekdays = {};

  /// The day of the month of each monthly reminder, and the channel of each.
  final Map<int, int> monthDays = {};
  final Map<int, ReminderChannel> channels = {};
  final StreamController<String> tapController = StreamController.broadcast();

  final String? launch;

  @override
  String? get launchPayload => launch;

  @override
  Stream<String> get taps => tapController.stream;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allow;
  }

  @override
  Future<bool> isAllowed() async => allow;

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
    if (weekday == null) {
      weekdays.remove(id);
    } else {
      weekdays[id] = weekday;
    }
    if (dayOfMonth == null) {
      monthDays.remove(id);
    } else {
      monthDays[id] = dayOfMonth;
    }
    channels[id] = channel;
    _heard(id, voice);
    scheduled[id] = (
      minutes: minutes,
      title: title,
      body: body,
      payload: payload,
      settingsLabel: settingsLabel,
    );
  }

  void _heard(int id, String? voice) {
    if (voice == null) {
      voices.remove(id);
    } else {
      voices[id] = voice;
    }
  }

  bool exactAllowed = true;
  int exactRequests = 0;
  final Map<int, OnceNotice> once = {};

  /// The iOS sound each notification was scheduled with.
  final Map<int, String?> sounds = {};

  /// The sound of its own each was scheduled with, when it had one.
  final Map<int, String> voices = {};

  @override
  Future<bool> canScheduleExact() async => exactAllowed;

  @override
  Future<bool> requestExact() async {
    exactRequests++;
    return exactAllowed;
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
    sounds[id] = iosSound;
    _heard(id, voice);
    once[id] = (
      at: at,
      title: title,
      body: body,
      payload: payload,
      channel: channel,
      exact: exact,
      silent: silent,
      settingsLabel: settingsLabel,
    );
  }

  @override
  Future<void> cancel(int id) async {
    scheduled.remove(id);
    weekdays.remove(id);
    monthDays.remove(id);
    channels.remove(id);
    once.remove(id);
  }

  @override
  Future<Set<int>> pendingIds() async => {...scheduled.keys, ...once.keys};
}

/// One list with an ayah (with the isti'adha) and a plain dhikr.
AdhkarCatalog fixtureCatalogWithQuran() => AdhkarCatalog(
  [
    AdhkarCollection(
      id: 'kursi',
      titles: const {'ar': 'آية الكرسي', 'en': 'Ayat al-Kursi'},
      icon: AdhkarIcon.generic,
      group: kDaily,
      entries: [
        const Dhikr(
          order: 1,
          text: '',
          repeat: 1,
          repeatLabel: 'مرة',
          source: 'رواه النسائي',
          variant: 0,
          quran: QuranPassage(
            recited: true,
            spans: [AyahSpan(surah: 2, from: 255, to: 255)],
          ),
        ),
        dhikr(2),
      ],
    ),
  ],
  groups: [kDaily],
);

class MemoryFavoritesRepository implements AdhkarFavoritesRepository {
  List<String> saved = [];
  bool fail = false;

  @override
  Future<List<String>> load() async => saved;

  @override
  Future<void> save(List<String> ids) async {
    if (fail) throw StateError('Storage unavailable');
    saved = ids;
  }
}

class MemoryPrayerRepository implements PrayerRepository {
  PrayerSettings settings = const PrayerSettings();
  PrayerPlace? place;

  /// When set, the settings are read only once it completes.
  Future<void>? hold;

  @override
  Future<PrayerSettings> loadSettings() async {
    await hold;
    return settings;
  }

  @override
  Future<void> saveSettings(PrayerSettings value) async => settings = value;

  @override
  Future<PrayerPlace?> loadPlace() async => place;

  @override
  Future<void> savePlace(PrayerPlace value) async => place = value;

  /// The places the Qibla and the mosques keep.
  final Map<PlaceOwner, PrayerPlace> own = {};

  @override
  Future<PrayerPlace?> loadOwnPlace(PlaceOwner owner) async => own[owner];

  @override
  Future<void> saveOwnPlace(PlaceOwner owner, PrayerPlace value) async =>
      own[owner] = value;
}

/// Answers [request] and [quiet] with fixed places and counts the calls.
class FakeLocationSource implements LocationSource {
  FakeLocationSource({this.requestResult, this.quietResult});

  PrayerPlace? requestResult;
  PrayerPlace? quietResult;
  int requests = 0;
  int quietReads = 0;

  /// What [problem] answers.
  LocationProblem blocking = LocationProblem.none;

  /// The problems whose settings were opened.
  final List<LocationProblem> openedSettings = [];

  @override
  Future<LocationProblem> problem() async => blocking;

  @override
  Future<void> openSettings(LocationProblem problem) async =>
      openedSettings.add(problem);

  @override
  Future<PrayerPlace?> request() async {
    requests++;
    return requestResult;
  }

  @override
  Future<PrayerPlace?> quiet() async {
    quietReads++;
    return quietResult;
  }

  @override
  Future<PrayerPlace?> current({bool ask = false}) => ask ? request() : quiet();
}

/// Names places from a fixed answer, and counts the asks.
class FakePlaceNameSource implements PlaceNameSource {
  FakePlaceNameSource([this.name]);

  String? name;
  final List<PrayerPlace> asked = [];

  @override
  Future<PlaceName?> nameOf(
    MapPoint place,
    Locale locale, {
    Future<void>? cancel,
  }) async {
    asked.add(PrayerPlace(place.latitude, place.longitude));
    final text = name;
    return text == null ? null : PlaceName(text, PlaceSource.openStreetMap);
  }
}

/// Records which feedback was asked for.
class RecordingHaptics implements HapticsBackend {
  final List<String> calls = [];

  @override
  Future<bool> isSupported() async => true;

  @override
  Future<void> tick() async => calls.add('tick');

  @override
  Future<void> step() async => calls.add('step');

  @override
  Future<void> celebrate() async => calls.add('celebrate');
}
