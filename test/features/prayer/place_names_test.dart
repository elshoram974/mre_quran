import 'dart:async';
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

import '../../helpers/fake_google.dart';

import 'package:mre_quran/core/maps/place_name_provider.dart';
import 'package:mre_quran/core/maps/place_name.dart';
import 'package:mre_quran/core/maps/place_name_sources.dart';
import 'package:mre_quran/core/widgets/app_pin_map.dart';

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
  Future<PlaceName?> nameOf(
    MapPoint place,
    Locale locale, {
    Future<void>? cancel,
  }) async {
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

/// A source that answers only when the test says so.
class _Held implements PlaceNameSource {
  final List<Completer<PlaceName?>> asked = [];
  int dropped = 0;

  @override
  Future<PlaceName?> nameOf(
    MapPoint point,
    Locale locale, {
    Future<void>? cancel,
  }) {
    unawaited(cancel?.then((_) => dropped++));
    final answer = Completer<PlaceName?>();
    asked.add(answer);
    return answer.future;
  }
}

const _fromGoogle = PlaceName('g', PlaceSource.google);
const _fromOsm = PlaceName('o', PlaceSource.openStreetMap);
const _fromPhone = PlaceName('p', PlaceSource.device);
const MapPoint _point = (latitude: 30.0561, longitude: 31.3301);

void _race() {
  const english = Locale('en');
  const patience = Duration(milliseconds: 300);
  late _Held google;
  late _Held osm;
  late _Held phone;
  late Completer<void> moved;
  late Future<PlaceName?> answer;
  PlaceName? got;
  var done = false;

  Future<void> wait([Duration time = Duration.zero]) =>
      Future<void>.delayed(time);

  setUp(() {
    google = _Held();
    osm = _Held();
    phone = _Held();
    moved = Completer<void>();
    got = null;
    done = false;
    answer = ParallelPlaceNameSource(
      google,
      osm,
      last: phone,
      patience: patience,
    ).nameOf(_point, english, cancel: moved.future);
    unawaited(
      answer.then((name) {
        got = name;
        done = true;
      }),
    );
  });

  test('both are asked at once', () {
    expect(google.asked, hasLength(1));
    expect(osm.asked, hasLength(1));
  });

  test('Google in time wins, though OpenStreetMap answered first', () async {
    osm.asked.single.complete(_fromOsm);
    await wait();
    expect(done, isFalse);
    google.asked.single.complete(_fromGoogle);
    expect(await answer, _fromGoogle);
    await wait();
    expect(osm.dropped, 1);
  });

  test('a slow Google is not waited on past its time', () async {
    osm.asked.single.complete(_fromOsm);
    await wait(patience * 3);
    expect(got, _fromOsm);
    // Not dropped: a slow answer must still count against Google.
    expect(google.dropped, 0);
  });

  test('a Google that gives nothing costs no waiting', () async {
    google.asked.single.complete(null);
    osm.asked.single.complete(_fromOsm);
    await wait();
    expect(got, _fromOsm);
  });

  test('a late Google still names a place OpenStreetMap cannot', () async {
    osm.asked.single.complete(null);
    await wait(patience * 2);
    expect(done, isFalse);
    google.asked.single.complete(_fromGoogle);
    expect(await answer, _fromGoogle);
  });

  test('the phone is asked only when neither has a name', () async {
    google.asked.single.complete(null);
    await wait();
    expect(phone.asked, isEmpty);
    osm.asked.single.completeError(const SocketException('offline'));
    await wait();
    phone.asked.single.complete(_fromPhone);
    expect(await answer, _fromPhone);
  });

  test('a question no longer wanted asks nothing more', () async {
    moved.complete();
    await wait();
    expect(google.dropped, 1);
    expect(osm.dropped, 1);
    google.asked.single.complete(null);
    osm.asked.single.complete(null);
    expect(await answer, isNull);
    expect(phone.asked, isEmpty);
  });

  group('the pin\'s namer', () {
    test('asks once for a pin that keeps moving, and drops the old '
        'answer', () async {
      final source = _Held();
      final namer = PlaceNamer(delay: const Duration(milliseconds: 20));
      final names = <PlaceName?>[];
      for (var i = 0; i < 3; i++) {
        namer.ask(source, _point, english, names.add);
      }
      await wait(const Duration(milliseconds: 60));
      expect(source.asked, hasLength(1));
      namer.ask(source, _point, english, names.add);
      await wait(const Duration(milliseconds: 60));
      expect(source.dropped, 1);
      source.asked.first.complete(_fromGoogle);
      await wait();
      expect(names, isEmpty);
      source.asked.last.complete(null);
      await wait();
      expect(names, [null]);
      // Answered: a later move drops nothing of that question.
      namer.cancel();
      expect(source.dropped, 1);
    });
  });

  test('Nominatim is asked at most once a second, however many ask at '
      'once', () async {
    final turns = <DateTime>[];
    await Future.wait([
      for (var i = 0; i < 3; i++)
        OsmHttp.spaceNominatim().then((_) => turns.add(DateTime.now())),
    ]);
    for (var i = 1; i < turns.length; i++) {
      expect(
        turns[i].difference(turns[i - 1]),
        greaterThanOrEqualTo(const Duration(milliseconds: 950)),
      );
    }
    expect(await OsmHttp.spaceNominatim(unwanted: () => true), isFalse);
  });
}

void main() {
  group('Google and OpenStreetMap asked together', _race);

  const arabic = Locale('ar');
  const english = Locale('en');
  const MapPoint nasrCity = (latitude: 30.0561, longitude: 31.3301);

  late FakeGoogle google;
  late _Osm osm;
  late PlaceNameSource chain;
  late List<String> logged;

  setUp(() {
    google = FakeGoogle()..body = _geocode();
    osm = _Osm();
    chain = ParallelPlaceNameSource(GooglePlaceNameSource(google.api), osm);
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
      // Asked at the same time, so its answer would be there if needed.
      expect(osm.asked, 1);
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

  group('when Google gives nothing, OpenStreetMap\'s name, asked at the '
      'same time, is used', () {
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
      expect(source, isA<OsmPlaceNameSource>());
      expect(fake.requests, isEmpty);
    });

    test(
      'with them, Google and OpenStreetMap together, then the phone',
      () async {
        final container = ProviderContainer(
          overrides: [
            googleMapsAvailableProvider.overrideWith((ref) => true),
            googleMapsApiProvider.overrideWithValue(google.api),
          ],
        );
        addTearDown(container.dispose);
        await container.read(googleMapsAvailableProvider.future);
        final race =
            container.read(placeNameSourceProvider) as ParallelPlaceNameSource;
        expect(race.preferred, isA<GooglePlaceNameSource>());
        expect(race.other, isA<OsmPlaceNameSource>());
        expect(race.last, isA<PlatformPlaceNameSource>());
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
