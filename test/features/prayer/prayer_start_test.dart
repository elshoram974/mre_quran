import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/maps/google_storage.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/data/location_source.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';

import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/prayer_soon_fixtures.dart';

import 'package:mre_quran/core/maps/place_name_provider.dart';
import 'package:mre_quran/core/maps/place_name.dart';
import 'package:mre_quran/core/widgets/app_pin_map.dart';

/// A phone whose quiet fix comes only when the test says so.
class _SlowLocation implements LocationSource {
  final Completer<PrayerPlace?> fix = Completer<PrayerPlace?>();
  int quietReads = 0;

  @override
  Future<LocationProblem> problem() async => LocationProblem.none;

  @override
  Future<void> openSettings(LocationProblem problem) async {}

  @override
  Future<PrayerPlace?> request() async => null;

  @override
  Future<PrayerPlace?> quiet() {
    quietReads++;
    return fix.future;
  }

  @override
  Future<PrayerPlace?> current({bool ask = false}) => quiet();
}

final _saved = PrayerPlace(
  30.0444,
  31.2357,
  name: 'Cairo, Egypt',
  nameLanguage: 'ar',
);

/// Names a place only when the test says so.
class _SlowNames implements PlaceNameSource {
  final Completer<String?> name = Completer<String?>();

  @override
  Future<PlaceName?> nameOf(
    MapPoint place,
    Locale locale, {
    Future<void>? cancel,
  }) async {
    final text = await name.future;
    return text == null ? null : PlaceName(text, PlaceSource.openStreetMap);
  }
}

void main() {
  late MemoryPrayerRepository repository;
  late FakeReminderScheduler scheduler;
  late FakePlaceNameSource names;
  late _SlowLocation location;
  late FakePrayerSoonPlatform soon;

  ProviderContainer start({DateTime? now}) {
    final c = ProviderContainer(
      overrides: [
        placeNameSourceProvider.overrideWithValue(names),
        reminderSchedulerProvider.overrideWithValue(scheduler),
        prayerSoonPlatformProvider.overrideWithValue(soon),
        locationSourceProvider.overrideWithValue(location),
        prayerRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => now ?? DateTime(2026, 10, 8, 3)),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    repository = MemoryPrayerRepository()
      ..settings = const PrayerSettings(alerts: {DailyPrayer.dhuhr})
      ..place = _saved;
    scheduler = FakeReminderScheduler();
    names = FakePlaceNameSource('Somewhere else');
    location = _SlowLocation();
    soon = FakePrayerSoonPlatform();
  });

  test('a name that comes after the provider is closed is dropped', () async {
    final slow = _SlowNames();
    repository.place = PrayerPlace(30.0444, 31.2357);
    final c = ProviderContainer(
      overrides: [
        placeNameSourceProvider.overrideWithValue(slow),
        reminderSchedulerProvider.overrideWithValue(scheduler),
        prayerSoonPlatformProvider.overrideWithValue(soon),
        locationSourceProvider.overrideWithValue(location),
        prayerRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => DateTime(2026, 10, 8, 3)),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
      ],
    );
    await c.read(prayerProvider.future);
    c.dispose();
    slow.name.complete('Cairo');
    // Nothing is thrown, and nothing is kept.
    await pumpEventQueue();
    expect(repository.place!.name, isNull);
  });

  test('the saved place shows at once, without waiting for a fix', () async {
    final c = start();
    final state = await c.read(prayerProvider.future);
    expect(state.place, _saved);
    expect(state.place!.name, 'Cairo, Egypt');
    expect(location.quietReads, 1);
    expect(location.fix.isCompleted, isFalse);
  });

  test('a fix within a kilometre keeps the place and its name', () async {
    final c = start();
    await c.read(prayerProvider.future);
    // About 300 m away, with a height.
    location.fix.complete(PrayerPlace(30.0470, 31.2370, altitude: 40));
    await pumpEventQueue();
    final place = c.read(prayerProvider).value!.place!;
    expect(place, _saved);
    expect(place.name, 'Cairo, Egypt');
    expect(place.altitude, 40);
    expect(repository.place!.name, 'Cairo, Egypt');
    expect(names.asked, isEmpty);
  });

  test('a name found before the fix is kept, and not asked again', () async {
    repository.place = PrayerPlace(30.0444, 31.2357);
    names = FakePlaceNameSource('Cairo');
    final c = start();
    await c.read(prayerProvider.future);
    await pumpEventQueue();
    expect(c.read(prayerProvider).value!.place!.name, 'Cairo');
    // The phone's height comes after the name, and differs from the saved one.
    location.fix.complete(PrayerPlace(30.0445, 31.2358, altitude: 40));
    await pumpEventQueue();
    expect(c.read(prayerProvider).value!.place!.name, 'Cairo');
    expect(repository.place!.name, 'Cairo');
    expect(names.asked, hasLength(1));
  });

  test('a name found after the fix keeps the height the phone read', () async {
    final slow = _SlowNames();
    repository.place = PrayerPlace(30.0444, 31.2357);
    final c = ProviderContainer(
      overrides: [
        placeNameSourceProvider.overrideWithValue(slow),
        reminderSchedulerProvider.overrideWithValue(scheduler),
        prayerSoonPlatformProvider.overrideWithValue(soon),
        locationSourceProvider.overrideWithValue(location),
        prayerRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => DateTime(2026, 10, 8, 3)),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
      ],
    );
    addTearDown(c.dispose);
    await c.read(prayerProvider.future);
    location.fix.complete(PrayerPlace(30.0445, 31.2358, altitude: 40));
    await pumpEventQueue();
    slow.name.complete('Cairo');
    await pumpEventQueue();
    final place = c.read(prayerProvider).value!.place!;
    expect(place.name, 'Cairo');
    expect(place.altitude, 40);
    expect(repository.place!.altitude, 40);
  });

  test(
    'a fix far away becomes the place, named afresh and planned for',
    () async {
      final c = start();
      await c.read(prayerProvider.future);
      final riyadh = PrayerPlace(24.71, 46.68);
      location.fix.complete(riyadh);
      await pumpEventQueue();
      final place = c.read(prayerProvider).value!.place!;
      expect(place, riyadh);
      expect(place.name, 'Somewhere else');
      expect(repository.place, riyadh);
      expect(handedOver(scheduler, soon), isNotEmpty);
    },
  );

  test('with no alerts the fix is still read, and its height kept', () async {
    repository.settings = const PrayerSettings();
    final c = start();
    await c.read(prayerProvider.future);
    expect(location.quietReads, 1);
    location.fix.complete(PrayerPlace(30.0444, 31.2357, altitude: 55));
    await pumpEventQueue();
    expect(c.read(prayerProvider).value!.place!.altitude, 55);
    // Kept with the place, and counted only once the person asks for it.
    expect(c.read(prayerProvider).value!.tuning.elevation, 0);
    expect(repository.place!.altitude, 55);
    expect(handedOver(scheduler, soon), isEmpty);
  });

  test('with no place and no alerts nothing is read', () async {
    repository
      ..settings = const PrayerSettings()
      ..place = null;
    final c = start();
    await c.read(prayerProvider.future);
    expect(location.quietReads, 0);
  });

  test('a typed height stays over a fix nearby', () async {
    repository.settings = const PrayerSettings(
      alerts: {DailyPrayer.dhuhr},
      elevation: 120,
    );
    final c = start();
    await c.read(prayerProvider.future);
    location.fix.complete(PrayerPlace(30.0470, 31.2370, altitude: 40));
    await pumpEventQueue();
    final state = c.read(prayerProvider).value!;
    expect(state.place!.altitude, 40);
    expect(state.settings.elevation, 120);
    expect(state.tuning.elevation, 120);
  });

  test('a typed height is dropped when a fix is far away', () async {
    repository.settings = const PrayerSettings(
      alerts: {DailyPrayer.dhuhr},
      elevation: 120,
    );
    final c = start();
    await c.read(prayerProvider.future);
    location.fix.complete(PrayerPlace(24.71, 46.68, altitude: 610));
    await pumpEventQueue();
    final state = c.read(prayerProvider).value!;
    // Back to counting none, not to the phone's reading of the new place.
    expect(state.settings.elevation, isNull);
    expect(state.tuning.elevation, 0);
    expect(repository.settings.elevationSource, ElevationSource.off);
  });

  test('a place chosen while the fix is read is not replaced', () async {
    final c = start();
    await c.read(prayerProvider.future);
    final makkah = PrayerPlace(21.42, 39.83);
    await c.read(prayerProvider.notifier).setPlace(makkah);
    location.fix.complete(PrayerPlace(24.71, 46.68));
    await pumpEventQueue();
    expect(c.read(prayerProvider).value!.place, makkah);
    expect(repository.place, makkah);
  });

  test('without a fix the alerts are planned for the saved place', () async {
    final c = start();
    await c.read(prayerProvider.future);
    location.fix.complete(null);
    await pumpEventQueue();
    expect(c.read(prayerProvider).value!.place, _saved);
    expect(
      handedOver(scheduler, soon).keys.every(PrayerAlertPlan.owns),
      isTrue,
    );
    expect(handedOver(scheduler, soon), isNotEmpty);
  });

  test(
    'the notices name the sunnah: before Fajr and Dhuhr at their time, '
    'after Dhuhr, Maghrib, Isha and the Friday prayer with the adhkar',
    () async {
      repository.settings = PrayerSettings(
        automaticLocation: false,
        alerts: DailyPrayer.values.toSet(),
        beforeReminder: false,
        adhkarReminder: true,
      );
      final c = start();
      await c.read(prayerProvider.future);
      await pumpEventQueue();
      final notices = handedOver(scheduler, soon).values.toList();
      // Thursday 8 October 2026, and the Friday after it.
      Iterable<String> on(int day, String title) => [
        for (final notice in notices)
          if (notice.at.day == day && notice.title.contains(title)) notice.body,
      ];
      expect(on(8, 'صلاة الفجر'), [contains('سنة الفجر: ركعتان')]);
      expect(on(8, 'صلاة الظهر'), [contains('سنة الظهر القبلية: أربع')]);
      expect(on(8, 'صلاة العصر'), ['اضغط لعرض مواقيت الصلاة.']);
      // The Friday prayer has no set sunnah before it.
      expect(on(9, 'صلاة الجمعة'), ['اضغط لعرض مواقيت الصلاة.']);
      String after(int day, String prayer) => notices
          .firstWhere(
            (n) => n.at.day == day && n.body.startsWith('بعد صلاة $prayer'),
          )
          .body;
      expect(after(8, 'الظهر'), contains('سنة الظهر البعدية: ركعتان'));
      expect(after(8, 'المغرب'), contains('سنة المغرب البعدية: ركعتان'));
      expect(after(8, 'العشاء'), contains('سنة العشاء البعدية: ركعتان'));
      expect(after(9, 'الظهر'), contains('سنة الجمعة البعدية: أربع'));
      expect(after(8, 'الفجر'), isNot(contains('سنة')));
      expect(after(8, 'العصر'), isNot(contains('سنة')));
    },
  );

  test('on the eve and the morning of an Eid the notices say the takbeer '
      'and when the Eid prayer is', () async {
    repository.settings = PrayerSettings(
      automaticLocation: false,
      alerts: DailyPrayer.values.toSet(),
      beforeReminder: false,
      adhkarReminder: true,
    );
    // The day before Eid al-Fitr 1448 (Tuesday 9 March 2027).
    final c = start(now: DateTime(2027, 3, 8, 3));
    await c.read(prayerProvider.future);
    await pumpEventQueue();
    final notices = handedOver(scheduler, soon).values.toList();
    String body(int day, String title) => notices
        .firstWhere((n) => n.at.day == day && n.title.contains(title))
        .body;
    expect(body(8, 'صلاة المغرب'), contains('الليلة ليلة عيد الفطر'));
    expect(body(8, 'صلاة العشاء'), isNot(contains('عيد')));
    final eid = body(9, 'صلاة الفجر');
    expect(eid, startsWith('اليوم عيد الفطر'));
    expect(eid, contains('سنة الفجر'));
    expect(body(8, 'صلاة الفجر'), isNot(contains('عيد')));
  });
}
