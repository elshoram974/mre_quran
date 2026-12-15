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

  Future<NearbyMosques> search({bool maps = true, int radius = 0}) async {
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
    final provider = nearbyMosquesProvider((
      latitude: 30.04,
      longitude: 31.24,
      radius: radius,
    ));
    container.listen(provider, (_, _) {});
    return container.read(provider.future);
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
}
