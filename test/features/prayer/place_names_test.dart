import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/config/app_config.dart';
import 'package:mre_quran/core/crash/crash_reporter.dart';
import 'package:mre_quran/core/diagnostics/app_logger.dart';
import 'package:mre_quran/core/maps/google_maps_api.dart';
import 'package:mre_quran/core/maps/google_storage.dart';
import 'package:mre_quran/core/maps/map_services.dart';
import 'package:mre_quran/core/maps/osm_http.dart';
import 'package:mre_quran/features/prayer/application/place_search_provider.dart';
import 'package:mre_quran/features/prayer/data/google_places.dart';
import 'package:mre_quran/features/prayer/data/osm_places.dart';
import 'package:mre_quran/features/prayer/data/place_name_source.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';

import '../../helpers/fake_google.dart';

/// A Geocoding (v4) answer, shaped after Google's documented one (the
/// project's key is refused until the Geocoding API is enabled, so no real
/// one could be recorded): the nearest result has the street and the postal
/// code, the next ones only the area.
String _geocode({
  String district = 'Nasr City',
  String? city = 'Cairo',
  String region = 'Cairo Governorate',
  String country = 'Egypt',
}) => jsonEncode({
  'results': [
    {
      'placeId': 'ChIJ_street',
      'formattedAddress': '12 Abbas El Akkad, Nasr City, Cairo 11371, Egypt',
      'addressComponents': [
        {
          'longText': '12',
          'types': ['street_number'],
        },
        {
          'longText': 'Abbas El Akkad',
          'types': ['route'],
        },
        {
          'longText': district,
          'types': ['sublocality_level_1', 'sublocality', 'political'],
        },
        if (city != null)
          {
            'longText': city,
            'types': ['locality', 'political'],
          },
        {
          'longText': region,
          'types': ['administrative_area_level_1', 'political'],
        },
        {
          'longText': country,
          'shortText': 'EG',
          'types': ['country', 'political'],
        },
        {
          'longText': '11371',
          'types': ['postal_code'],
        },
      ],
    },
    {
      'placeId': 'ChIJ_area',
      'addressComponents': [
        {
          'longText': district,
          'types': ['sublocality', 'political'],
        },
      ],
    },
  ],
});

class _Osm implements PlaceNameSource {
  int asked = 0;
  String? name = 'القاهرة، مصر';

  @override
  Future<PlaceName?> nameOf(PrayerPlace place, Locale locale) async {
    asked++;
    final text = name;
    return text == null ? null : PlaceName(text, PlaceSource.openStreetMap);
  }
}

class _Http extends OsmHttp {
  _Http(this.answer);

  final String answer;
  final List<Uri> asked = [];

  @override
  Future<(int, String)> send(
    String method,
    Uri uri, {
    String? body,
    ContentType? type,
    Future<void>? abort,
  }) async {
    asked.add(uri);
    return (HttpStatus.ok, answer);
  }
}

class _Reporter implements CrashReporter {
  _Reporter(this.lines);

  final List<String> lines;

  @override
  Future<void> log(String message) async => lines.add(message);

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {}

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) async {}

  @override
  Future<void> setCollectionEnabled(bool enabled) async {}
}

void main() {
  const arabic = Locale('ar');
  const english = Locale('en');
  final nasrCity = PrayerPlace(30.0561, 31.3301);

  late FakeGoogle google;
  late _Osm osm;
  late PlaceNameSource chain;
  late List<String> logged;

  setUp(() {
    google = FakeGoogle()..body = _geocode();
    osm = _Osm();
    chain = FallbackPlaceNameSource(GooglePlaceNameSource(google.api), osm);
    logged = [];
    AppLogger.attach(_Reporter(logged));
  });
  tearDown(AppLogger.detach);

  group('Google\'s Geocoding API', () {
    test('asks for the address components only, at the size of a town, in '
        'the app\'s language, with the key in a header', () async {
      await GooglePlaceNameSource(google.api).nameOf(nasrCity, english);
      final request = google.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.host, 'geocode.googleapis.com');
      expect(
        request.uri.toString(),
        '${AppConfig.googleReverseGeocode}30.056,31.330?languageCode=en',
      );
      expect(request.headers['X-Goog-FieldMask'], 'results.addressComponents');
      expect(request.headers['X-Goog-Api-Key'], 'test-key');
    });

    test('names the district, the city and the country: no street, no postal '
        'code, no governorate beside its city', () async {
      final name = await chain.nameOf(nasrCity, english);
      expect(name?.text, 'Nasr City, Cairo, Egypt');
      expect(name?.source, PlaceSource.google);
      expect(osm.asked, 0);
    });

    test('in Arabic, with the Arabic comma', () async {
      google.body = _geocode(
        district: 'مدينة نصر',
        city: 'القاهرة',
        region: 'محافظة القاهرة',
        country: 'مصر',
      );
      expect(
        (await chain.nameOf(nasrCity, arabic))?.text,
        'مدينة نصر، القاهرة، مصر',
      );
    });

    test('the neighbourhood people say comes before the sublocality over '
        'it', () async {
      google.body = jsonEncode({
        'results': [
          {
            'addressComponents': [
              {
                'longText': 'غرب القاهرة',
                'types': ['sublocality_level_1', 'sublocality', 'political'],
              },
              {
                'longText': 'وسط البلد',
                'types': ['neighborhood', 'political'],
              },
              {
                'longText': 'القاهرة',
                'types': ['locality', 'political'],
              },
            ],
          },
        ],
      });

      expect(
        (await chain.nameOf(nasrCity, arabic))!.text,
        'وسط البلد، القاهرة',
      );
    });

    test('with no city, the governorate stands in', () async {
      google.body = _geocode(city: null);
      expect(
        (await chain.nameOf(nasrCity, english))?.text,
        'Nasr City, Cairo Governorate, Egypt',
      );
    });
  });

  group('when Google gives nothing, OpenStreetMap\'s name comes from the '
      'same call', () {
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
      'an answer with no results': (g) => g.body = '{}',
      'a result with nothing to name': (g) => g.body = '{"results":[{"addressComponents":[{"longText":"11371","types":["postal_code"]}]}]}',
    };
    for (final MapEntry(:key, :value) in failures.entries) {
      test(key, () async {
        value(google);
        final name = await chain.nameOf(nasrCity, arabic);
        expect(name?.text, 'القاهرة، مصر');
        expect(name?.source, PlaceSource.openStreetMap);
        expect(osm.asked, 1);
      });
    }

    test('a refusal pauses Google, logs one line, and the next names do not '
        'wait for it', () async {
      google
        ..status = 403
        ..body = googleError(403, 'PERMISSION_DENIED', 'ACCESS_DENIED');
      for (var i = 0; i < 4; i++) {
        await chain.nameOf(nasrCity, arabic);
      }
      expect(google.requests, hasLength(1));
      expect(osm.asked, 4);
      expect(logged, [
        'Google Geocoding paused for 30 min: HTTP 403 ACCESS_DENIED',
      ]);
    });
  });

  group('without Google Play services', () {
    test('only OpenStreetMap names a place, and the phone has no geocoder '
        'to fall back on', () async {
      final fake = FakeGoogle();
      final container = ProviderContainer(
        overrides: [
          googleMapsAvailableProvider.overrideWith((ref) => false),
          googleMapsApiProvider.overrideWithValue(fake.api),
        ],
      );
      addTearDown(container.dispose);
      await container.read(googleMapsAvailableProvider.future);
      final source = container.read(placeNameSourceProvider);
      expect(source, isA<FallbackPlaceNameSource>());
      final chain = source as FallbackPlaceNameSource;
      expect(chain.primary, isA<OsmPlaceNameSource>());
      expect(chain.fallback, isNull);
      expect(fake.requests, isEmpty);
    });

    test(
      'with them, Google is first, then OpenStreetMap, then the phone',
      () async {
        final container = ProviderContainer(
          overrides: [
            googleMapsAvailableProvider.overrideWith((ref) => true),
            googleMapsApiProvider.overrideWithValue(google.api),
          ],
        );
        addTearDown(container.dispose);
        await container.read(googleMapsAvailableProvider.future);
        final first =
            container.read(placeNameSourceProvider) as FallbackPlaceNameSource;
        expect(first.primary, isA<GooglePlaceNameSource>());
        final second = first.fallback! as FallbackPlaceNameSource;
        expect(second.primary, isA<OsmPlaceNameSource>());
        expect(second.fallback, isA<PlatformPlaceNameSource>());
      },
    );
  });

  group('OpenStreetMap\'s Nominatim', () {
    test('is asked down to the district, in the app\'s language, and the '
        'name says who gave it', () async {
      final answers = jsonDecode(
        File('test/fixtures/places/nominatim.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final http = _Http(jsonEncode((answers['nasr_city']! as Map)['ar']));
      final name = await OsmPlaceNameSource(http: http)
          .nameOf(nasrCity, arabic);
      expect(http.asked.single.queryParameters, {
        'lat': '30.056',
        'lon': '31.330',
        'format': 'jsonv2',
        'zoom': '14',
        'addressdetails': '1',
        'accept-language': 'ar',
      });
      expect(name?.text, 'مدينة نصر، القاهرة، مصر');
      expect(name?.source, PlaceSource.openStreetMap);
    });
  });
}
