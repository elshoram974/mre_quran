import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/maps/map_services.dart';
import 'package:mre_quran/features/mosques/application/mosque_providers.dart';
import 'package:mre_quran/features/mosques/data/mosque_source.dart';
import 'package:mre_quran/features/mosques/domain/mosque.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';

import '../../helpers/memory_settings_repository.dart';
import '../../helpers/mosque_fixtures.dart';

void main() {
  late FakeMosqueSource osm;
  late FakeGoogleMosqueSource google;

  // 222 m and 1.1 km from the place searched around.
  final near = mosqueAt('node/1', 30.042, 31.24, name: 'مسجد القريب');
  final far = mosqueAt('way/2', 30.05, 31.24, name: 'جامع البعيد');
  final googleNear = googleMosqueAt('a', 30.0421, 31.24, name: 'مسجد القريب');
  final googleOnly = googleMosqueAt('b', 30.041, 31.24, name: 'مسجد قوقل');

  setUp(() {
    osm = FakeMosqueSource()
      ..byRadius = {
        3000: [near, far],
      };
    google = FakeGoogleMosqueSource()..mosques = [googleOnly, googleNear];
  });

  ProviderContainer containerFor({bool maps = true}) {
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        mosqueSourceProvider.overrideWithValue(osm),
        googleMosqueSourceProvider.overrideWithValue(google),
        googleMapsAvailableProvider.overrideWith((ref) => maps),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<NearbyMosques> search({bool maps = true, int radius = 0}) =>
      completeSearch(containerFor(maps: maps), (
        latitude: 30.04,
        longitude: 31.24,
        radius: radius,
      ));

  /// Every list the automatic search gives, as it gives it.
  List<NearbyMosques> watch() {
    final given = <NearbyMosques>[];
    containerFor().listen(
      nearbyMosquesProvider((latitude: 30.04, longitude: 31.24, radius: 0)),
      (_, next) {
        if (next.value case final found?) given.add(found);
      },
    );
    return given;
  }

  List<String> ids(NearbyMosques nearby) => [
    for (final mosque in nearby.mosques) mosque.id,
  ];

  test('lists both, each mosque once, Google\'s place kept', () async {
    final found = await search();
    expect(ids(found), ['google/b', 'google/a', 'way/2']);
    expect(found.mosques[1].mapEntry, near);
    // Three are within 3 km once the two lists are one; Google is asked once,
    // for the widest circle.
    expect(found.radius, 3000);
    expect(google.asked, [(30.04, 31.24, 10000, 'ar')]);
  });

  test('stops widening when Google knows enough close by', () async {
    google.mosques = [
      googleOnly,
      googleNear,
      googleMosqueAt('c', 30.043, 31.24, name: 'مسجد ثالث'),
    ];
    final found = await search();
    expect(found.radius, 500);
    expect(osm.asked.map((asked) => asked.$3), [500]);
    expect(found.mosques, hasLength(3));
  });

  test('keeps to the radius chosen', () async {
    osm.byRadius = {
      300: [near],
    };
    final found = await search(radius: 300);
    expect(ids(found), ['google/b', 'google/a']);
    expect(google.asked.single.$3, 300);
  });

  test('never asks Google on a phone without its maps', () async {
    final found = await search(maps: false);
    expect(google.asked, isEmpty);
    expect(ids(found), ['node/1', 'way/2']);
  });

  test('is OpenStreetMap\'s alone when Google fails, silently', () async {
    for (final Object failure in [
      const MosqueSourceException('HTTP 403 SERVICE_DISABLED'),
      StateError('anything at all'),
    ]) {
      google.failure = failure;
      expect(ids(await search()), ['node/1', 'way/2']);
    }
  });

  test('is Google\'s alone when OpenStreetMap fails', () async {
    osm.failure = const MosqueSourceException('down', offline: true);
    final found = await search();
    expect(ids(found), ['google/b', 'google/a']);
    // It is asked once, not at every radius.
    expect(osm.asked, hasLength(1));
  });

  test('says it could not search when both fail', () async {
    osm.failure = const MosqueSourceException('down', offline: true);
    google.failure = const MosqueSourceException('down', offline: true);
    await expectLater(search(), throwsA(isA<MosqueSourceException>()));
  });

  test('lists Google\'s at once while the map is slow, then merges', () async {
    final hold = Completer<void>();
    osm.hold = hold.future;
    final given = watch();
    await pumpEventQueue();
    expect(given.single.complete, isFalse);
    expect(ids(given.single), ['google/b', 'google/a']);
    hold.complete();
    await pumpEventQueue();
    expect(given.last.complete, isTrue);
    expect(ids(given.last), ['google/b', 'google/a', 'way/2']);
    expect(google.asked, hasLength(1));
    expect(osm.asked.map((asked) => asked.$3), [500, 1000, 3000]);
  });

  test('lists the map\'s at once while Google is slow, then merges', () async {
    final hold = Completer<void>();
    google.hold = hold.future;
    osm.byRadius = {
      500: [near],
    };
    final given = watch();
    await pumpEventQueue();
    expect(given.single.complete, isFalse);
    expect(ids(given.single), ['node/1']);
    // Google is waited for before a wider circle is asked.
    expect(osm.asked, hasLength(1));
    google.mosques = [
      googleOnly,
      googleNear,
      googleMosqueAt('c', 30.043, 31.24, name: 'مسجد ثالث'),
    ];
    hold.complete();
    await pumpEventQueue();
    expect(given.last.complete, isTrue);
    expect(ids(given.last), ['google/b', 'google/a', 'google/c']);
    expect(given.last.mosques[1].mapEntry, near);
    expect(given.last.radius, 500);
    expect(osm.asked, hasLength(1));
  });

  test('keeps Google\'s list when the map fails after it', () async {
    final hold = Completer<void>();
    osm
      ..hold = hold.future
      ..failure = const MosqueSourceException('down');
    final given = watch();
    await pumpEventQueue();
    hold.complete();
    await pumpEventQueue();
    expect(given.last.complete, isTrue);
    expect(ids(given.last), ['google/b', 'google/a']);
  });

  test('finishes with what it has when the map fails after listing', () async {
    final hold = Completer<void>();
    google
      ..hold = hold.future
      ..failure = const MosqueSourceException('down');
    osm
      ..byRadius = {
        500: [near],
      }
      ..failingRadii = {1000};
    final given = watch();
    await pumpEventQueue();
    hold.complete();
    await pumpEventQueue();
    expect(given.last.complete, isTrue);
    expect(ids(given.last), ['node/1']);
    // Only what was searched is claimed.
    expect(given.last.radius, 500);
    expect(osm.asked.map((asked) => asked.$3), [500, 1000]);
  });
}
