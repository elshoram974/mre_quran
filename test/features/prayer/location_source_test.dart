import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mre_quran/features/prayer/data/location_source.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';

class _LocationPlatform extends GeolocatorPlatform {
  Position? cached;
  Position? current;
  LocationSettings? requestedSettings;
  bool failCurrent = false;
  bool serviceEnabled = true;

  /// What the person answers Google's «turn on location» dialog; null where
  /// there is none (no Google services), so a fix fails at once.
  bool? switchesOn;
  int currentReads = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;
  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => cached;
  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    requestedSettings = locationSettings;
    currentReads++;
    if (!serviceEnabled) {
      if (switchesOn != true) throw const LocationServiceDisabledException();
      serviceEnabled = true;
    }
    if (failCurrent) throw StateError('location unavailable');
    return current!;
  }
}

Position _position(double latitude, DateTime at, {double altitude = 0}) =>
    Position(
      latitude: latitude,
      longitude: 31.2357,
      timestamp: at,
      accuracy: 100,
      altitude: altitude,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

void main() {
  late GeolocatorPlatform previous;
  late _LocationPlatform platform;
  setUp(() {
    previous = GeolocatorPlatform.instance;
    platform = _LocationPlatform();
    GeolocatorPlatform.instance = platform;
  });
  tearDown(() => GeolocatorPlatform.instance = previous);

  test(
    'an explicit location request prefers a fresh fix to an old village',
    () async {
      platform.cached = _position(
        29.9,
        DateTime.now().subtract(const Duration(days: 1)),
      );
      platform.current = _position(30.0444, DateTime.now());
      final place = await const GeolocatorLocationSource().request();
      expect(place, PrayerPlace(30.0444, 31.2357));
      expect(platform.requestedSettings?.accuracy, LocationAccuracy.high);
    },
  );

  test('a start-up read with location switched off asks the phone for '
      'nothing, so no turn-on-location dialog appears', () async {
    platform
      ..serviceEnabled = false
      ..cached = _position(30.04, DateTime.now())
      ..current = _position(30.0444, DateTime.now());
    expect(await const GeolocatorLocationSource().quiet(), isNull);
    expect(platform.currentReads, 0);
  });

  test('a start-up read with location on uses a recent cached fix', () async {
    platform.cached = _position(
      30.04,
      DateTime.now().subtract(const Duration(minutes: 1)),
    );
    expect(
      await const GeolocatorLocationSource().quiet(),
      PrayerPlace(30.04, 31.2357),
    );
    expect(platform.currentReads, 0);
  });

  test('with location off, a tap lets Android ask to switch it on, and '
      'gives it the time to be answered', () async {
    platform
      ..serviceEnabled = false
      ..switchesOn = true
      ..current = _position(30.0444, DateTime.now());
    expect(
      await const GeolocatorLocationSource().request(),
      PrayerPlace(30.0444, 31.2357),
    );
    expect(platform.requestedSettings?.timeLimit, const Duration(seconds: 60));
  });

  for (final (name, answer) in [
    ('the person says no', false),
    ('there is no Google to ask', null),
  ]) {
    test(
      'location stays off when $name, and an earlier fix is not used',
      () async {
        platform
          ..serviceEnabled = false
          ..switchesOn = answer
          ..cached = _position(30.04, DateTime.now());
        const source = GeolocatorLocationSource();
        expect(await source.request(), isNull);
        expect(await source.problem(), LocationProblem.serviceOff);
      },
    );
  }

  test('off Android, location off asks the phone for nothing', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    platform.serviceEnabled = false;
    expect(await const GeolocatorLocationSource().request(), isNull);
    expect(platform.currentReads, 0);
  });

  test('the height the GPS gives goes with the place; none is none', () async {
    platform.current = _position(30.0444, DateTime.now(), altitude: 23.4);
    final high = await const GeolocatorLocationSource().request();
    expect(high!.altitude, 23);
    platform.current = _position(30.0444, DateTime.now());
    final none = await const GeolocatorLocationSource().request();
    expect(none!.altitude, isNull);
  });

  test('does not fall back to a stale cached location on failure', () async {
    platform.cached = _position(
      29.9,
      DateTime.now().subtract(const Duration(days: 1)),
    );
    platform.failCurrent = true;
    expect(await const GeolocatorLocationSource().request(), isNull);
  });

  test('rejects an old fix even when returned as current', () async {
    platform.current = _position(
      29.9,
      DateTime.now().subtract(const Duration(hours: 1)),
    );
    expect(await const GeolocatorLocationSource().request(), isNull);
  });

  test('uses a recent cached fix if a fresh fix fails', () async {
    platform.cached = _position(
      30.04,
      DateTime.now().subtract(const Duration(minutes: 1)),
    );
    platform.failCurrent = true;
    expect(
      await const GeolocatorLocationSource().request(),
      PrayerPlace(30.04, 31.2357),
    );
  });
}
