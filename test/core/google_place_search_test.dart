import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/config/app_config.dart';
import 'package:mre_quran/core/maps/google_maps_api.dart';
import 'package:mre_quran/core/maps/google_place_search.dart';
import 'package:mre_quran/core/maps/google_storage.dart';
import 'package:mre_quran/core/maps/map_services.dart';
import 'package:mre_quran/core/maps/place_search.dart';
import 'package:mre_quran/core/widgets/app_pin_map.dart';

import '../helpers/fake_google.dart';

/// An Autocomplete (New) answer, shaped after Google's documented one (the
/// project's key is refused until the Places API is enabled, so no real one
/// could be recorded).
const _autocomplete =
    '{"suggestions":['
    '{"placePrediction":{"place":"places/ChIJ1","placeId":"ChIJ1",'
    '"text":{"text":"Al-Azhar Park, Salah Salem Street, Cairo, Egypt"},'
    '"structuredFormat":{"mainText":{"text":"Al-Azhar Park"},'
    '"secondaryText":{"text":"Salah Salem Street, Cairo, Egypt"}}}},'
    '{"queryPrediction":{"text":{"text":"azhar"}}},'
    '{"placePrediction":{"placeId":"ChIJ2",'
    '"structuredFormat":{"mainText":{"text":"Al-Azhar University"}}}},'
    '{"placePrediction":{"placeId":"ChIJ3"}}]}';

const _details = '{"location":{"latitude":30.0405,"longitude":31.2635}}';

class _Osm implements PlaceSuggestionSource {
  int asked = 0;
  bool fails = false;
  List<PlaceSuggestion> places = const [
    PlaceSuggestion(
      (latitude: 30.05, longitude: 31.25),
      name: 'الأزهر',
      label: 'الأزهر، القاهرة، مصر',
    ),
  ];

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  }) async {
    asked++;
    if (fails) throw const SocketException('offline');
    return places;
  }

  @override
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  }) async => suggestion;
}

/// The session token a request body carries.
String? _token(String body) =>
    (jsonDecode(body) as Map<String, Object?>)['sessionToken'] as String?;

void main() {
  const arabic = Locale('ar');
  const english = Locale('en');

  late FakeGoogle google;
  late int tokens;
  late GooglePlaceSource source;
  late _Osm osm;
  late GoogleFirstPlaceSource first;

  setUp(() {
    google = FakeGoogle()..body = _autocomplete;
    tokens = 0;
    source = GooglePlaceSource(
      google.api,
      newToken: () => 'token${++tokens}',
      clock: () => google.now,
    );
    osm = _Osm();
    first = GoogleFirstPlaceSource(source, osm);
  });

  group('Autocomplete', () {
    test('asks for the least: the typed words, the language, the map\'s '
        'middle rounded, a session token, only the fields shown', () async {
      await source.suggest(
        ' azhar ',
        locale: english,
        near: (latitude: 30.12345, longitude: 31.98765),
      );
      final request = google.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.toString(), AppConfig.placesAutocomplete);
      expect(request.headers['X-Goog-Api-Key'], 'test-key');
      expect(
        request.headers['X-Goog-FieldMask'],
        'suggestions.placePrediction.placeId,'
        'suggestions.placePrediction.structuredFormat',
      );
      final body = jsonDecode(google.bodies.single) as Map<String, Object?>;
      expect(body, {
        'input': 'azhar',
        'languageCode': 'en',
        'sessionToken': 'token1',
        'locationBias': {
          'circle': {
            'center': {'latitude': 30.12, 'longitude': 31.99},
            'radius': 50000.0,
          },
        },
      });
    });

    test('names each place, once, with what lies around it', () async {
      final places = await source.suggest('azhar', locale: arabic);
      expect(places.map((p) => p.name), [
        'Al-Azhar Park',
        'Al-Azhar University',
      ]);
      expect(places.first.detail, 'Salah Salem Street, Cairo, Egypt');
      expect(
        places.first.label,
        'Al-Azhar Park، Salah Salem Street, Cairo, Egypt',
      );
      expect(places.last.label, 'Al-Azhar University');
      expect(places.every((p) => p.source == PlaceSource.google), isTrue);
      expect(places.map((p) => p.placeId), ['ChIJ1', 'ChIJ2']);
      // The point comes with the pick.
      expect(places.every((p) => p.point == null), isTrue);
    });

    test(
      'the words typed in one sitting share a token, a pick ends it',
      () async {
        await source.suggest('azh', locale: english);
        await source.suggest('azha', locale: english);
        expect(google.bodies.map((b) => _token(b)), ['token1', 'token1']);
        google.body = _details;
        final places = [
          const PlaceSuggestion(
            null,
            name: 'x',
            placeId: 'ChIJ1',
            source: PlaceSource.google,
          ),
        ];
        await source.pick(places.single, locale: english);
        expect(
          google.requests.last.uri.queryParameters['sessionToken'],
          'token1',
        );
        google.body = _autocomplete;
        await source.suggest('azhar', locale: english);
        expect(_token(google.bodies.last), 'token2');
      },
    );

    test('a token is renewed after three minutes, even if the clock was set '
        'back', () async {
      await source.suggest('azh', locale: english);
      google.now = google.now.add(const Duration(minutes: 4));
      await source.suggest('azha', locale: english);
      google.now = google.now.subtract(const Duration(days: 1));
      await source.suggest('azhar', locale: english);
      expect(google.bodies.map((b) => _token(b)), [
        'token1',
        'token2',
        'token3',
      ]);
    });
  });

  group('Place Details', () {
    test('asks for the point only, with the session token', () async {
      google.body = _details;
      final picked = await source.pick(
        const PlaceSuggestion(
          null,
          name: 'Al-Azhar Park',
          placeId: 'ChIJ/1 x',
          source: PlaceSource.google,
        ),
        locale: english,
      );
      final request = google.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path, '/v1/places/ChIJ%2F1%20x');
      expect(request.uri.host, 'places.googleapis.com');
      expect(request.headers['X-Goog-FieldMask'], 'location');
      expect(request.uri.queryParameters, {'sessionToken': 'token1'});
      expect(picked.point, (latitude: 30.0405, longitude: 31.2635));
      expect(picked.name, 'Al-Azhar Park');
    });

    test('a suggestion with a point needs no request', () async {
      const place = PlaceSuggestion((latitude: 1, longitude: 2), name: 'x');
      expect(await source.pick(place, locale: english), same(place));
      expect(google.requests, isEmpty);
    });
  });

  group('Google first, OpenStreetMap in the same call', () {
    test('Google\'s success is used, and OpenStreetMap is not asked', () async {
      final places = await first.suggest('azhar', locale: english);
      expect(places.first.source, PlaceSource.google);
      expect(osm.asked, 0);
    });

    final failures = <String, void Function(FakeGoogle)>{
      'no key': (g) => g.access = null,
      'the API is not enabled (403)': (g) => g
        ..status = 403
        ..body = googleError(403, 'PERMISSION_DENIED', 'ACCESS_DENIED'),
      'the quota is used up (429)': (g) => g
        ..status = 429
        ..body = googleError(429, 'RESOURCE_EXHAUSTED', 'RATE_LIMIT_EXCEEDED'),
      'Google is down (500)': (g) => g
        ..status = 500
        ..body = '',
      'Google is slow': (g) => g.hangs = true,
      'garbage': (g) => g.body = '<html>sign in</html>',
      'an answer that is not Google\'s': (g) => g.body = '[1,2]',
      'nothing found': (g) => g.body = '{}',
      'only entries with no usable words': (g) =>
          g.body = '{"suggestions":[{"placePrediction":{"placeId":"a"}}]}',
    };
    for (final MapEntry(:key, :value) in failures.entries) {
      test(
        '$key: OpenStreetMap\'s places come back from the same call',
        () async {
          value(google);
          final places = await first.suggest('azhar', locale: english);
          expect(places, osm.places);
          expect(osm.asked, 1);
        },
      );
    }

    test(
      'after a 403 Google is skipped, not waited on, until the pause ends',
      () async {
        google
          ..status = 403
          ..body = googleError(403, 'PERMISSION_DENIED', 'ACCESS_DENIED');
        await first.suggest('azhar', locale: english);
        await first.suggest('azhar2', locale: english);
        await first.suggest('azhar3', locale: english);
        expect(google.requests, hasLength(1));
        expect(osm.asked, 3);
        google
          ..now = google.now.add(GoogleMapsApi.hardPause)
          ..status = 200
          ..body = _autocomplete;
        expect(
          (await first.suggest('azhar', locale: english)).first.source,
          PlaceSource.google,
        );
        expect(osm.asked, 3);
      },
    );

    test(
      'a question that is no longer wanted is not answered by OpenStreetMap',
      () async {
        google.hangs = true;
        final cancel = Completer<void>();
        final asked = first.suggest('azhar', locale: english, cancel: cancel);
        await Future<void>.delayed(Duration.zero);
        cancel.complete();
        await expectLater(asked, throwsA(isA<GoogleUnavailable>()));
        expect(osm.asked, 0);
      },
    );

    test('OpenStreetMap failing too is the caller\'s failure', () async {
      google.status = 500;
      osm.fails = true;
      await expectLater(
        first.suggest('azhar', locale: english),
        throwsA(isA<SocketException>()),
      );
    });

    test('a pick whose Google call fails is found in OpenStreetMap by its '
        'words', () async {
      final suggestion = (await source.suggest('azhar', locale: english)).first;
      google
        ..status = 429
        ..body = googleError(429, 'RESOURCE_EXHAUSTED', 'RATE_LIMIT_EXCEEDED');
      final picked = await first.pick(suggestion, locale: english);
      expect(picked.point, (latitude: 30.05, longitude: 31.25));
      expect(osm.asked, 1);
    });

    test('a pick nobody can find is a failure', () async {
      final suggestion = (await source.suggest('azhar', locale: english)).first;
      google.status = 500;
      osm.places = const [];
      await expectLater(
        first.pick(suggestion, locale: english),
        throwsA(isA<GoogleUnavailable>()),
      );
    });

    test('a suggestion from OpenStreetMap is picked there', () async {
      const place = PlaceSuggestion((latitude: 1, longitude: 2), name: 'x');
      expect(await first.pick(place, locale: english), same(place));
      expect(google.requests, isEmpty);
    });
  });

  group('the saving rule', () {
    test('the text of a Google suggestion is shown but not kept', () {
      expect(GoogleStorage.keepPlacesText, isFalse);
      const google = PlaceSuggestion(
        (latitude: 1, longitude: 2),
        name: 'Al-Azhar Park',
        label: 'Al-Azhar Park, Cairo, Egypt',
        source: PlaceSource.google,
        placeId: 'ChIJ1',
      );
      expect(google.label, 'Al-Azhar Park, Cairo, Egypt');
      expect(google.storableLabel, isNull);
      // What OpenStreetMap and the phone say is free to keep.
      for (final source in [PlaceSource.openStreetMap, PlaceSource.device]) {
        final other = PlaceSuggestion(
          (latitude: 1, longitude: 2),
          name: 'Al-Azhar Park',
          label: 'Al-Azhar Park, Cairo, Egypt',
          source: source,
        );
        expect(other.storableLabel, 'Al-Azhar Park, Cairo, Egypt');
      }
    });
  });

  group('which source the app asks', () {
    Future<(PlaceSuggestionSource, FakeGoogle)> provide({
      required bool gms,
    }) async {
      final fake = FakeGoogle()..body = _autocomplete;
      final container = ProviderContainer(
        overrides: [
          googleMapsAvailableProvider.overrideWith((ref) => gms),
          googleMapsApiProvider.overrideWithValue(fake.api),
        ],
      );
      addTearDown(container.dispose);
      await container.read(googleMapsAvailableProvider.future);
      return (container.read(placeSuggestionSourceProvider), fake);
    }

    test('with Google Play services, Google comes first', () async {
      final (source, fake) = await provide(gms: true);
      expect(source, isA<GoogleFirstPlaceSource>());
      final places = await source.suggest('azhar', locale: english);
      expect(places.first.source, PlaceSource.google);
      expect(fake.requests, hasLength(1));
    });

    test('without them, OpenStreetMap alone is asked: Google is not even '
        'part of the chain', () async {
      final (source, fake) = await provide(gms: false);
      expect(source, isA<FallbackPlaceSource>());
      final chain = source as FallbackPlaceSource;
      expect(chain.primary, isA<PhotonPlaceSource>());
      // A phone without Google Play services has no geocoder to fall back on.
      expect(chain.fallback, isNull);
      expect(fake.requests, isEmpty);
    });
  });
}
