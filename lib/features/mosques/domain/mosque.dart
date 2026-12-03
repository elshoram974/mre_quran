import 'dart:math' as math;

import 'package:meta/meta.dart';

/// A mosque on OpenStreetMap's map.
@immutable
class Mosque {
  /// Creates a mosque at [latitude], [longitude].
  const Mosque({
    required this.id,
    required this.latitude,
    required this.longitude,
    this.names = const {},
    this.address,
  });

  /// Its OpenStreetMap id, such as `way/123`: the same mosque keeps it from
  /// search to search.
  final String id;

  /// Where it is, in degrees.
  final double latitude;

  /// See [latitude].
  final double longitude;

  /// Its name by language (`ar`, `en`), with the map's own name under `''`.
  /// Empty when the map gives none.
  final Map<String, String> names;

  /// Its street and number, or its place, as the map gives them; null when it
  /// gives none.
  final String? address;

  /// Its name in [language], else the map's own, else in another language;
  /// null when the map gives none.
  String? nameIn(String language) =>
      names[language] ??
      names[''] ??
      (names.isEmpty ? null : names.values.first);

  /// How far it is from [latitude], [longitude], in metres, along the
  /// earth's surface.
  double metresFrom(double latitude, double longitude) =>
      Geo.metresBetween(latitude, longitude, this.latitude, this.longitude);

  @override
  bool operator ==(Object other) => other is Mosque && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Distances on the earth's surface.
abstract final class Geo {
  /// The earth's mean radius, in metres.
  static const double earthRadius = 6371000;

  /// The distance between two points, in metres (the haversine formula).
  static double metresBetween(
    double latitude1,
    double longitude1,
    double latitude2,
    double longitude2,
  ) {
    double radians(double degrees) => degrees * math.pi / 180;
    final dLatitude = radians(latitude2 - latitude1);
    final dLongitude = radians(longitude2 - longitude1);
    final a =
        math.pow(math.sin(dLatitude / 2), 2) +
        math.cos(radians(latitude1)) *
            math.cos(radians(latitude2)) *
            math.pow(math.sin(dLongitude / 2), 2);
    return 2 * earthRadius * math.asin(math.min(1, math.sqrt(a)));
  }
}

/// Mosques near a point, nearest first.
@immutable
class NearbyMosques {
  /// Creates the list found around [latitude], [longitude] within [radius]
  /// metres.
  const NearbyMosques({
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.mosques,
  });

  /// Where they were looked for around: the person's place, rounded.
  final double latitude;

  /// See [latitude].
  final double longitude;

  /// How far around, in metres.
  final int radius;

  /// The mosques, nearest first.
  final List<Mosque> mosques;

  /// How far [mosque] is from where they were looked for, in metres.
  double metresTo(Mosque mosque) => mosque.metresFrom(latitude, longitude);

  /// The radii searched in turn, in metres, until enough mosques are found.
  static const List<int> radii = [1000, 3000, 10000];

  /// How many mosques are enough to stop widening the search.
  static const int enough = 3;

  /// [found] sorted by their distance from [latitude], [longitude].
  static List<Mosque> sorted(
    Iterable<Mosque> found,
    double latitude,
    double longitude,
  ) => found.toSet().toList()
    ..sort(
      (a, b) => a
          .metresFrom(latitude, longitude)
          .compareTo(b.metresFrom(latitude, longitude)),
    );
}
