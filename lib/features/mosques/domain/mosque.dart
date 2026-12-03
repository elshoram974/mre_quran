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
    this.facilities = const {},
    this.phone,
    this.website,
    this.openingHours,
    this.capacity,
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

  /// What the map says it has (true) or lacks (false); a facility the map
  /// says nothing of is left out.
  final Map<MosqueFacility, bool> facilities;

  /// Its telephone number, as the map writes it.
  final String? phone;

  /// Its website.
  final String? website;

  /// When it is open, in OpenStreetMap's `opening_hours` form.
  final String? openingHours;

  /// How many people it holds.
  final int? capacity;

  /// Whether the map says anything of it beyond its name and place.
  bool get hasDetails =>
      facilities.isNotEmpty ||
      phone != null ||
      website != null ||
      openingHours != null ||
      capacity != null;

  /// Its address on OpenStreetMap's website, such as
  /// `https://www.openstreetmap.org/way/123`.
  Uri get osmPage => Uri.https('www.openstreetmap.org', '/$id');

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

/// What a mosque may have, as people look for it.
enum MosqueFacility {
  /// A place for wudu.
  wudu,

  /// Toilets.
  toilets,

  /// A place where women pray.
  womenArea,

  /// A way in for a wheelchair.
  wheelchair,

  /// A place to park.
  parking,

  /// The Friday prayer.
  friday;

  /// Reads the facilities from a mosque's OpenStreetMap [tags]. Only the
  /// ones the map has a settled tag for are read: `wudu` or `ablution`,
  /// `toilets`, `wheelchair` (`limited` counts as yes).
  static Map<MosqueFacility, bool> fromTags(Map<String, Object?> tags) {
    bool? yesNo(Object? value) => switch (value) {
      'yes' || 'limited' || 'designated' => true,
      'no' => false,
      _ => null,
    };
    return {
      wudu: ?(yesNo(tags['wudu']) ?? yesNo(tags['ablution'])),
      toilets: ?yesNo(tags['toilets']),
      wheelchair: ?yesNo(tags['wheelchair']),
    };
  }

  /// How the facility is named in a note to the map's volunteers, with the
  /// tag they would set where there is one.
  String get noteWords => switch (this) {
    wudu => 'ablution (wudu) facilities',
    toilets => 'toilets (toilets=yes)',
    womenArea => "women's prayer area",
    wheelchair => 'wheelchair access (wheelchair=yes)',
    parking => 'parking',
    friday => 'Friday prayer (jumu\'ah)',
  };
}

/// What a person tells the map's volunteers: a mosque the map lacks, or what
/// one it has offers.
@immutable
class MosqueReport {
  /// Creates a report of a mosque named [name] at [latitude], [longitude].
  const MosqueReport({
    required this.latitude,
    required this.longitude,
    required this.name,
    this.existing,
    this.facilities = const {},
    this.comment = '',
  });

  /// Where the mosque is.
  final double latitude;

  /// See [latitude].
  final double longitude;

  /// Its name, as typed.
  final String name;

  /// The mosque on the map the report is about, or null for a missing one.
  final Mosque? existing;

  /// What the person says it has.
  final Set<MosqueFacility> facilities;

  /// Anything else the person wrote.
  final String comment;

  /// The note's text: in English, which the map's volunteers everywhere
  /// read, with the name and the comment as they were typed.
  String noteText(String appName) {
    final existing = this.existing;
    final has = [
      for (final facility in MosqueFacility.values)
        if (facilities.contains(facility)) facility.noteWords,
    ];
    return [
      if (existing == null)
        'Missing mosque (amenity=place_of_worship, religion=muslim): '
            '${name.trim()}'
      else
        'Details for the mosque ${name.trim()} (${existing.osmPage})',
      if (has.isNotEmpty) 'It has: ${has.join(', ')}.',
      if (comment.trim().isNotEmpty) 'Comment: ${comment.trim()}',
      'Reported from the $appName app.',
    ].join('\n');
  }
}

/// A public note on OpenStreetMap's map that is still open: something
/// someone reported that the volunteers have not yet put right.
@immutable
class MapNote {
  /// Creates the note [id].
  const MapNote({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.text,
    required this.created,
  });

  /// Its number on OpenStreetMap.
  final int id;

  /// Where it was left.
  final double latitude;

  /// See [latitude].
  final double longitude;

  /// What it says: its first comment.
  final String text;

  /// When it was left.
  final DateTime created;

  /// Its first line, with the words a report from this app opens with
  /// left out: the mosque's name.
  String get headline {
    final first = text.split('\n').first.trim();
    final missing = RegExp(r'^Missing mosque \([^)]*\):\s*(.+)$');
    final details = RegExp(r'^Details for the mosque (.+?) \(https?://');
    return missing.firstMatch(first)?.group(1) ??
        details.firstMatch(first)?.group(1) ??
        first;
  }

  /// Its page on OpenStreetMap's website.
  Uri get page => Uri.https('www.openstreetmap.org', '/note/$id');

  /// The words a note about a mosque carries, folded to lower case.
  static const List<String> _mosqueWords = [
    'mosque',
    'masjid',
    'musalla',
    'مسجد',
    'جامع',
    'مصلى',
    'زاوية',
  ];

  /// Whether the note is about a mosque.
  bool get aboutMosque {
    final lower = text.toLowerCase();
    return _mosqueWords.any(lower.contains);
  }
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

  /// The radii searched in turn, in metres, until enough mosques are found,
  /// when the person has not chosen one.
  static const List<int> radii = [1000, 3000, 10000];

  /// The radii a person can choose, in metres; 0 is [radii] in turn.
  static const List<int> choices = [0, 1000, 2000, 5000, 10000, 20000];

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
