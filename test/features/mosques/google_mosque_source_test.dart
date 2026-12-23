import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/config/app_config.dart';
import 'package:mre_quran/core/maps/google_maps_api.dart';
import 'package:mre_quran/core/maps/map_services.dart';
import 'package:mre_quran/features/mosques/data/google_mosque_source.dart';
import 'package:mre_quran/features/mosques/domain/mosque.dart';

/// A Nearby Search answer of [count] mosques.
String _answer(int count) => jsonEncode({
  'places': [
    for (var i = 0; i < count; i++)
      {
        'id': 'p$i',
        'displayName': {'text': 'مسجد $i', 'languageCode': 'ar'},
        'location': {'latitude': 30.0, 'longitude': 31.0},
      },
  ],
});

/// Google's service as a test sees it.
class _Google {
  final requests = <(Uri, Map<String, String>, Map<String, Object?>)>[];
  int status = 200;
  String body = _answer(1);
  Object? failure;
  DateTime now = DateTime(2026, 12, 16, 9);
  PlacesAccess? access = (
    key: 'test-key',
    headers: {'X-Ios-Bundle-Identifier': 'test.bundle'},
  );

  late final PlacesMosqueSource source = PlacesMosqueSource(
    GoogleMapsApi(
      http: (method, uri, headers, sent, abort) async {
        requests.add((
          uri,
          headers,
          jsonDecode(sent ?? '{}') as Map<String, Object?>,
        ));
        if (failure case final failure?) throw failure;
        return (status, body);
      },
      access: () async => access,
      available: () async => true,
      clock: () => now,
      timeout: const Duration(milliseconds: 40),
    ),
    clock: () => now,
  );

  Future<void> search({
    double latitude = 30.044,
    int radius = 10000,
    String language = 'ar',
  }) => source.around(latitude, 31.236, radius, language: language);
}

void main() {
  test('asks one mosque for toilets and parking, once', () async {
    final google = _Google()
      ..body = jsonEncode({
        'restroom': false,
        'parkingOptions': {'freeParkingLot': false, 'valetParking': true},
        'attributions': [
          {'provider': 'Someone'},
        ],
      });
    final details = await google.source.details('ChIJ1');
    await google.source.details('ChIJ1');
    final (uri, headers, _) = google.requests.single;
    expect(uri.toString(), '${AppConfig.placesDetails}ChIJ1');
    expect(headers['X-Goog-FieldMask'], 'restroom,parkingOptions,attributions');
    expect(details.facilities, {
      MosqueFacility.toilets: false,
      MosqueFacility.parking: true,
    });
    expect(details.attributions.single.provider, 'Someone');
    google.now = google.now.add(PlacesMosqueSource.keep);
    await google.source.details('ChIJ1');
    expect(google.requests, hasLength(2));
  });

  test('what Google does not know is left out, never «no»', () {
    expect(PlacesMosqueSource.parseDetails('{}').facilities, isEmpty);
    expect(
      PlacesMosqueSource.parseDetails(
        '{"parkingOptions":{"freeParkingLot":false}}',
      ).facilities,
      isEmpty,
    );
    final mosque = PlacesMosqueSource.parse(
      jsonEncode({
        'places': [
          {
            'id': 'a',
            'location': {'latitude': 30.0, 'longitude': 31.0},
            'accessibilityOptions': {'wheelchairAccessibleEntrance': true},
          },
          {
            'id': 'b',
            'location': {'latitude': 30.0, 'longitude': 31.0},
            'accessibilityOptions': {'wheelchairAccessibleParking': false},
          },
        ],
      }),
      language: 'ar',
    );
    expect(mosque.first.googleFacilities, {MosqueFacility.wheelchair: true});
    expect(mosque.first.facilities, isEmpty);
    expect(mosque.last.googleFacilities, isEmpty);
  });

  test('a refused details request leaves the searches alone', () async {
    final google = _Google()..status = 429;
    await expectLater(
      google.source.details('ChIJ1'),
      throwsA(isA<GoogleUnavailable>()),
    );
    google
      ..status = 200
      ..body = _answer(1);
    await google.search();
    expect(google.requests, hasLength(2));
  });

  test('asks for the nearest mosques, and only what is shown', () async {
    final google = _Google();
    await google.search();
    final (uri, headers, body) = google.requests.single;
    expect(uri.toString(), AppConfig.placesNearbySearch);
    expect(headers['X-Goog-Api-Key'], 'test-key');
    expect(headers['X-Ios-Bundle-Identifier'], 'test.bundle');
    // Every field here is priced as Nearby Search Pro; none dearer
    // (accessibility is; toilets and parking are not).
    expect(
      headers['X-Goog-FieldMask'],
      'places.id,places.displayName,places.location,'
      'places.shortFormattedAddress,places.attributions,'
      'places.accessibilityOptions',
    );
    expect(body['includedTypes'], ['mosque']);
    expect(body['rankPreference'], 'DISTANCE');
    expect(body['maxResultCount'], 20);
    expect(body['languageCode'], 'ar');
    expect(body['locationRestriction'], {
      'circle': {
        'center': {'latitude': 30.044, 'longitude': 31.236},
        'radius': 10000,
      },
    });
  });

  test('reads names, places, addresses and who else to credit', () {
    final mosque = PlacesMosqueSource.parse(
      jsonEncode({
        'places': [
          {
            'id': 'ChIJ1',
            'displayName': {'text': 'Al-Nour Mosque'},
            'location': {'latitude': 30.05, 'longitude': 31.25},
            'shortFormattedAddress': '5 Nile St, Cairo',
            'attributions': [
              {'provider': 'Somebody', 'providerUri': 'https://example.test'},
            ],
          },
          // No point: left out.
          {'id': 'ChIJ2'},
        ],
      }),
      language: 'en',
    ).single;
    expect(mosque.id, 'google/ChIJ1');
    expect(mosque.placeId, 'ChIJ1');
    expect((mosque.latitude, mosque.longitude), (30.05, 31.25));
    expect(mosque.nameIn('en'), 'Al-Nour Mosque');
    expect(mosque.address, '5 Nile St, Cairo');
    expect(mosque.attributions, [
      (provider: 'Somebody', uri: Uri.parse('https://example.test')),
    ]);
    // Google answers `{}` where there is none.
    expect(PlacesMosqueSource.parse('{}', language: 'ar'), isEmpty);
  });

  test('a few metres on, takes the answer it has', () async {
    final google = _Google();
    await google.search();
    await google.search(latitude: 30.045); // 111 m.
    await google.search(radius: 500);
    expect(google.requests, hasLength(1));
    await google.search(latitude: 30.047); // 333 m.
    expect(google.requests, hasLength(2));
    await google.search(language: 'en');
    expect(google.requests, hasLength(3));
    google.now = google.now.add(PlacesMosqueSource.keep);
    await google.search();
    expect(google.requests, hasLength(4));
  });

  test('asks again for a wider circle only when there may be more', () async {
    final google = _Google();
    await google.search();
    await google.search(radius: 20000);
    expect(google.requests, hasLength(2));

    final full = _Google()..body = _answer(PlacesMosqueSource.maxResults);
    await full.search();
    await full.search(radius: 20000);
    expect(full.requests, hasLength(1));
  });

  test('two searches at once are one request', () async {
    final google = _Google();
    await Future.wait([google.search(), google.search()]);
    expect(google.requests, hasLength(1));
  });

  test('a refusal says nothing but the kind, and pauses Places, so the next '
      'search sends nothing', () async {
    final google = _Google()
      ..status = 403
      ..body = jsonEncode({
        'error': {
          'status': 'PERMISSION_DENIED',
          'details': [
            {'reason': 'SERVICE_DISABLED'},
          ],
        },
      });
    await expectLater(
      google.search(),
      throwsA(
        isA<GoogleUnavailable>().having(
          (error) => error.reason,
          'reason',
          'HTTP 403 SERVICE_DISABLED',
        ),
      ),
    );
    await expectLater(google.search(), throwsA(isA<GoogleUnavailable>()));
    expect(google.requests, hasLength(1));
    // After the pause, Google is asked again, and a failure is not kept as
    // an answer.
    google
      ..now = google.now.add(GoogleMapsApi.hardPause)
      ..status = 200
      ..body = _answer(1);
    await google.search();
    expect(google.requests, hasLength(2));
  });

  test('is offline, slow or nonsense without breaking', () async {
    for (final google in [
      _Google()..failure = const SocketException('no network'),
      _Google()..failure = const HandshakeException('portal'),
      _Google()..failure = TimeoutException('slow'),
      _Google()..body = '<html>sign in</html>',
    ]) {
      await expectLater(google.search(), throwsA(isA<GoogleUnavailable>()));
    }
  });

  test('a build with no key sends nothing', () async {
    final google = _Google()..access = null;
    await expectLater(google.search(), throwsA(isA<GoogleUnavailable>()));
    expect(google.requests, isEmpty);
  });

  test('reads the key and the app\'s identity from the platform', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('net.mrecode.mre_quran/maps');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    Map<String, String> answer = {
      'key': 'k',
      'package': 'test.package',
      'cert': 'AB12',
    };
    messenger.setMockMethodCallHandler(channel, (call) async => answer);
    final access = await readPlacesAccess();
    expect(access!.key, 'k');
    expect(access.headers, {
      'X-Android-Package': 'test.package',
      'X-Android-Cert': 'AB12',
    });
    answer = {'key': '', 'bundle': 'test.bundle'};
    expect(await readPlacesAccess(), isNull);
  });
}
