import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/maps/place_name_provider.dart';
import 'package:mre_quran/features/prayer/application/place_providers.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/data/location_source.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';

import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';

final _cairo = PrayerPlace(30.04, 31.24, takenAt: DateTime(2026, 12));
final _madinah = PrayerPlace(24.47, 39.61, takenAt: DateTime(2026, 12, 3));
final _jeddah = PrayerPlace(21.49, 39.19, takenAt: DateTime(2026, 12, 2));

/// A phone whose fix comes when the test says.
class _SlowLocation extends FakeLocationSource {
  final Completer<PrayerPlace?> fix = Completer();

  @override
  Future<PrayerPlace?> current({bool ask = false}) => fix.future;
}

void main() {
  late MemoryPrayerRepository repository;
  late FakeLocationSource location;

  ProviderContainer open() {
    final container = ProviderContainer.test(
      overrides: [
        prayerRepositoryProvider.overrideWithValue(repository),
        locationSourceProvider.overrideWithValue(location),
        placeNameSourceProvider.overrideWithValue(FakePlaceNameSource()),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
      ],
    );
    container.listen(shownPlaceProvider(PlaceOwner.qibla), (_, _) {});
    return container;
  }

  Future<ShownPlace?> shown(ProviderContainer container) async {
    await container.read(prayerProvider.future);
    for (final owner in [PlaceOwner.qibla, PlaceOwner.mosques]) {
      await container.read(ownPlaceProvider(owner).future);
    }
    await container.read(visitPlaceProvider(PlaceOwner.qibla).future);
    await pumpEventQueue();
    return container.read(shownPlaceProvider(PlaceOwner.qibla));
  }

  setUp(() {
    repository = MemoryPrayerRepository();
    location = FakeLocationSource();
  });

  test('its own saved place comes before a newer one elsewhere', () async {
    repository
      ..place = _madinah
      ..own[PlaceOwner.qibla] = _cairo;

    final at = await shown(open());

    expect(at, (place: _cairo, from: PlaceOwner.qibla, now: false));
  });

  test('with none of its own, the newest of the others is used', () async {
    repository
      ..place = _jeddah
      ..own[PlaceOwner.mosques] = _madinah;

    final at = await shown(open());

    expect(at?.from, PlaceOwner.mosques);
    expect(at?.place, _madinah);
  });

  test('a place saved before dates were kept counts as the oldest', () async {
    repository
      ..place = PrayerPlace(30, 31)
      ..own[PlaceOwner.mosques] = _cairo;

    expect((await shown(open()))?.from, PlaceOwner.mosques);
  });

  test('the phone\'s place is saved for the Qibla alone', () async {
    repository
      ..place = _cairo
      // The adhan's was chosen by hand, so it stays where it is.
      ..settings = const PrayerSettings(automaticLocation: false);
    location.quietResult = _madinah;

    final at = await shown(open());

    expect(at, (place: _madinah, from: PlaceOwner.qibla, now: true));
    expect(repository.own[PlaceOwner.qibla], _madinah);
    expect(repository.place, _cairo);
  });

  test('prayer times with no place take the one the Qibla found', () async {
    location.quietResult = _madinah;
    final container = open();

    await shown(container);

    expect(repository.place, _madinah);
    expect(container.read(prayerProvider).value?.place, _madinah);
  });

  test(
    'a place picked on the map stays when the app is come back to',
    () async {
      location.quietResult = _cairo;
      final container = open();
      await shown(container);
      final visit = container.read(
        visitPlaceProvider(PlaceOwner.qibla).notifier,
      );
      final picked = PrayerPlace(21.42, 39.82, picked: true);

      await visit.choose(picked);
      visit.refresh();

      expect((await shown(container))?.place, picked);
    },
  );

  test(
    'a place kept before the saved one is read is not undone by it',
    () async {
      repository.place = _cairo;
      final container = open();

      await container
          .read(ownPlaceProvider(PlaceOwner.mosques).notifier)
          .keep(_madinah);
      await pumpEventQueue();

      expect(
        container.read(ownPlaceProvider(PlaceOwner.mosques)).value,
        _madinah,
      );
    },
  );

  test(
    'a fix that comes late does not replace a place picked meanwhile',
    () async {
      final slow = _SlowLocation();
      location = slow;
      repository.own[PlaceOwner.qibla] = _cairo;
      final container = open();
      await pumpEventQueue();
      final visit = container.read(
        visitPlaceProvider(PlaceOwner.qibla).notifier,
      );
      final picked = PrayerPlace(21.42, 39.82, picked: true);

      await visit.choose(picked);
      slow.fix.complete(_madinah);
      await pumpEventQueue();

      expect(
        container.read(shownPlaceProvider(PlaceOwner.qibla))?.place,
        picked,
      );
      expect(repository.own[PlaceOwner.qibla], picked);
    },
  );

  test('the mosques are not searched again for a few metres', () async {
    repository.own[PlaceOwner.mosques] = _madinah;
    location.quietResult = PrayerPlace(24.4701, 39.61);
    final container = open();
    container.listen(visitPlaceProvider(PlaceOwner.mosques), (_, _) {});

    final visit = await container.read(
      visitPlaceProvider(PlaceOwner.mosques).future,
    );

    expect(visit?.latitude, _madinah.latitude);
    await pumpEventQueue();
  });

  test('a place picked clears what was said of the phone\'s', () async {
    final container = open();
    await shown(container);
    final visit = container.read(visitPlaceProvider(PlaceOwner.qibla).notifier);
    location.blocking = LocationProblem.denied;
    await visit.take();

    await visit.choose(PrayerPlace(21.42, 39.82, picked: true));

    expect(container.read(locationProblemProvider), LocationProblem.none);
    await pumpEventQueue();
  });

  test('an exact fix is kept exactly, and a picked mark with it', () {
    const fix = PrayerPlace.exact(21.422511, 39.826195, picked: true);

    final read = PrayerPlace.tryFromJson(fix.toJson())!;

    expect(read.latitude, fix.latitude);
    expect(read.longitude, fix.longitude);
    expect(read.picked, isTrue);
  });
}
