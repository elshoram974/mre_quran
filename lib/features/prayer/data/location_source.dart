import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../domain/prayer_times.dart';

/// What stands in the way of reading the location.
enum LocationProblem {
  /// Nothing: it can be read.
  none,

  /// Location is switched off on the phone.
  serviceOff,

  /// The person has not allowed it, and can be asked again.
  denied,

  /// It is blocked for good: only the phone's settings can allow it.
  blocked,

  /// Nothing stood in the way, but the phone found no fix in time (indoors,
  /// say): trying again, elsewhere, may work.
  noFix,
}

/// Finds where the device is, only roughly, to work out prayer times.
abstract interface class LocationSource {
  /// Why [request] cannot find the place now. [LocationProblem.none] when
  /// nothing stands in the way. Never asks for anything.
  Future<LocationProblem> problem();

  /// Opens the phone's settings, where [problem] is put right.
  Future<void> openSettings(LocationProblem problem);

  /// Asks for permission if it is needed, then returns a rounded place. With
  /// location off, Android with Google's services offers to switch it on.
  /// Returns null when the person says no, or location stays off. Call it only
  /// from an action the person took.
  Future<PrayerPlace?> request();

  /// Returns a rounded place only when permission is already given and
  /// location is on. Never asks, and never makes the phone show a dialog.
  Future<PrayerPlace?> quiet();

  /// As [quiet], but a fix taken now rather than one the phone had lately:
  /// near the Kaaba a direction turns with a few hundred metres.
  /// The place is not rounded. With [ask] the permission is asked for; call
  /// it so only from the person's tap.
  Future<PrayerPlace?> current({bool ask = false});
}

/// [LocationSource] over `geolocator`, respecting the person's accuracy choice.
///
/// No background location, no foreground service: one reading, when the app is
/// open. The position is rounded to four decimals. It leaves the device
/// only for the nearest mosques, rounded further (D-112).
class GeolocatorLocationSource implements LocationSource {
  /// Creates the source.
  const GeolocatorLocationSource();

  /// How long a fix may take.
  static const Duration _fixLimit = Duration(seconds: 15);

  /// How long with location off at the tap: the system's question and a GPS
  /// starting cold are inside it.
  static const Duration _switchOnLimit = Duration(seconds: 60);

  @override
  Future<PrayerPlace?> request() => _asking();

  Future<PrayerPlace?> _asking({bool exact = false}) async {
    try {
      final on = await Geolocator.isLocationServiceEnabled();
      // On Android, asking for a fix with location off shows Google's own
      // «turn on location» dialog. Without Google's services (Huawei) the fix
      // fails at once, and the app's notice leads to the settings instead.
      if (!on && defaultTargetPlatform != TargetPlatform.android) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return await _read(
        permission,
        preferFresh: true,
        exact: exact,
        limit: on ? _fixLimit : _switchOnLimit,
      );
    } on Object catch (error) {
      AppLogger.debug('Location request failed: ${error.runtimeType}');
      return null;
    }
  }

  @override
  Future<LocationProblem> problem() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationProblem.serviceOff;
      }
      return switch (await Geolocator.checkPermission()) {
        LocationPermission.denied => LocationProblem.denied,
        LocationPermission.deniedForever => LocationProblem.blocked,
        _ => LocationProblem.none,
      };
    } on Object catch (error) {
      AppLogger.debug('Location check failed: ${error.runtimeType}');
      return LocationProblem.none;
    }
  }

  @override
  Future<void> openSettings(LocationProblem problem) async {
    try {
      if (problem == LocationProblem.serviceOff) {
        await Geolocator.openLocationSettings();
      } else {
        await Geolocator.openAppSettings();
      }
    } on Object catch (error) {
      AppLogger.debug('Settings did not open: ${error.runtimeType}');
    }
  }

  @override
  Future<PrayerPlace?> quiet() => _silently(preferFresh: false);

  @override
  Future<PrayerPlace?> current({bool ask = false}) async {
    final place = ask
        ? await _asking(exact: true)
        : await _silently(preferFresh: true, exact: true);
    return place;
  }

  Future<PrayerPlace?> _silently({
    required bool preferFresh,
    bool exact = false,
  }) async {
    try {
      // Asking for a fix while location is switched off makes Android show
      // its own "turn on location" dialog. This runs each time the app
      // starts, so it must stay silent: with location off there is no read.
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      return await _read(
        await Geolocator.checkPermission(),
        preferFresh: preferFresh,
        exact: exact,
      );
    } on Object catch (error) {
      AppLogger.debug('Location read failed: ${error.runtimeType}');
      return null;
    }
  }

  Future<PrayerPlace?> _read(
    LocationPermission permission, {
    required bool preferFresh,
    bool exact = false,
    Duration limit = _fixLimit,
  }) async {
    PrayerPlace placeOf(Position position) =>
        exact ? _exactPlaceOf(position) : _placeOf(position);
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      return null;
    }
    Position? cached;
    try {
      cached = await Geolocator.getLastKnownPosition();
    } on Object {
      // A missing cache must not prevent a fresh request.
    }
    final cacheAge = cached == null
        ? null
        : DateTime.now().difference(cached.timestamp);
    // Either way round: the phone's clock may differ from the fix's.
    final usableCache =
        cacheAge != null && cacheAge.abs() <= const Duration(minutes: 5)
        ? cached
        : null;
    if (!preferFresh && usableCache != null) return placeOf(usableCache);
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: preferFresh
              ? LocationAccuracy.high
              : LocationAccuracy.medium,
          timeLimit: limit,
        ),
      );
      final age = DateTime.now().difference(position.timestamp);
      // A fix just asked for that reads as from the future is new: the phone's
      // clock is behind.
      if (age <= const Duration(minutes: 5)) {
        return placeOf(position);
      }
      return usableCache == null ? null : placeOf(usableCache);
    } on LocationServiceDisabledException {
      // Location is off and stayed off: an earlier fix is not an answer.
      return null;
    } on Object {
      return usableCache == null ? null : placeOf(usableCache);
    }
  }

  /// The rounded place of [position], with the height the GPS gave. A height
  /// of exactly zero is how a phone says it has none.
  PrayerPlace _placeOf(Position position) => PrayerPlace(
    position.latitude,
    position.longitude,
    altitude: position.altitude == 0 ? null : position.altitude,
    takenAt: position.timestamp,
  );

  PrayerPlace _exactPlaceOf(Position position) => PrayerPlace.exact(
    position.latitude,
    position.longitude,
    altitude: position.altitude == 0 ? null : position.altitude,
    accuracy: position.accuracy > 0 ? position.accuracy : null,
    takenAt: position.timestamp,
  );
}
