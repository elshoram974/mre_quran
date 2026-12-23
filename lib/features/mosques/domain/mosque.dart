import 'dart:math' as math;

import 'package:meta/meta.dart';

/// Who besides Google a Google place's data comes from, to be named beside it.
typedef PlaceAttribution = ({String provider, Uri? uri});

/// A mosque on OpenStreetMap's map, on Google Maps, or on both.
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
    this.googleFacilities = const {},
    this.phone,
    this.website,
    this.openingHours,
    this.capacity,
    this.photos = const [],
    this.wikidata,
    this.placeId,
    this.attributions = const [],
    this.osmEntry,
  });

  /// Its OpenStreetMap id, such as `way/123`, or `google/…` for one whose
  /// place is Google's: the same mosque keeps it from search to search.
  final String id;

  /// Google's id of the place, when its name and place are Google's.
  final String? placeId;

  /// Who else its data from Google is from.
  final List<PlaceAttribution> attributions;

  /// The OpenStreetMap entry merged into a Google one, as OpenStreetMap has
  /// it: nothing of Google's is in it.
  final Mosque? osmEntry;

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

  /// The same as Google Maps says it, kept apart from [facilities]: Google's
  /// terms ask that its content is never mixed with another source's, and
  /// nothing of it may go to OpenStreetMap (D-142).
  final Map<MosqueFacility, bool> googleFacilities;

  /// Its telephone number, as the map writes it.
  final String? phone;

  /// Its website.
  final String? website;

  /// When it is open, in OpenStreetMap's `opening_hours` form.
  final String? openingHours;

  /// How many people it holds.
  final int? capacity;

  /// Its photos the map links to, on Wikimedia Commons or Panoramax.
  final List<MosquePhoto> photos;

  /// Its Wikidata item, such as `Q123`, which may hold a photo too.
  final String? wikidata;

  /// Whether the map says anything of it beyond its name and place.
  bool get hasDetails =>
      facilities.isNotEmpty ||
      phone != null ||
      website != null ||
      openingHours != null ||
      capacity != null;

  /// Whether it may have a photo: one the map links to, or its Wikidata
  /// item's.
  bool get mayHavePhoto => photos.isNotEmpty || wikidata != null;

  /// Whether its name and place are Google's, which are shown only with
  /// Google's name and on Google's map.
  bool get fromGoogle => placeId != null;

  /// Whether OpenStreetMap has it, alone or with Google Maps ([fromGoogle]).
  bool get onOpenStreetMap => mapEntry != null;

  /// Its entry on OpenStreetMap, which is what a report may be about: what
  /// Google says of a mosque is never sent there. Null when only Google has
  /// it.
  Mosque? get mapEntry => fromGoogle ? osmEntry : this;

  /// Its address on OpenStreetMap's website, such as
  /// `https://www.openstreetmap.org/way/123`. For an OpenStreetMap entry
  /// ([mapEntry]) only.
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

/// Where a photo is kept.
enum PhotoSource {
  /// Wikimedia Commons: free photos, each with its author and licence on
  /// its page.
  wikimediaCommons,

  /// Panoramax: street-level photos shared for OpenStreetMap.
  panoramax,
}

/// A photo of a mosque, and the page that says who took it and under what
/// licence.
@immutable
class MosquePhoto {
  /// Creates the photo at [image], described at [page].
  const MosquePhoto({
    required this.image,
    required this.page,
    required this.source,
  });

  /// The picture, at a size for a phone's screen.
  final Uri image;

  /// Its page, with its author and licence.
  final Uri page;

  /// Where it is kept.
  final PhotoSource source;

  /// The width a photo is fetched at, in pixels.
  static const int width = 960;

  /// The photo of a Wikimedia Commons [file] (`File:Name.jpg`, or the bare
  /// name); null for anything but a file, such as a category.
  static MosquePhoto? commons(String file) {
    var name = file.trim();
    if (name.startsWith('File:')) name = name.substring(5);
    if (name.isEmpty || name.contains(':')) return null;
    final title = name.replaceAll(' ', '_');
    return MosquePhoto(
      image: Uri.https(
        'commons.wikimedia.org',
        '/wiki/Special:FilePath/$title',
        {'width': '$width'},
      ),
      page: Uri.https('commons.wikimedia.org', '/wiki/File:$title'),
      source: PhotoSource.wikimediaCommons,
    );
  }

  /// The Panoramax picture [id].
  static MosquePhoto panoramax(String id) => MosquePhoto(
    image: Uri.https('api.panoramax.xyz', '/api/pictures/$id/sd.jpg'),
    page: Uri.https('api.panoramax.xyz', '/', {'focus': 'pic', 'pic': id}),
    source: PhotoSource.panoramax,
  );

  /// The photos a mosque's OpenStreetMap [tags] link to: `wikimedia_commons`,
  /// `image` where it is a Commons file, and `panoramax`. A link elsewhere is
  /// left out: nothing says what licence it has.
  static List<MosquePhoto> fromTags(Map<String, Object?> tags) {
    final found = <MosquePhoto>[];
    void add(MosquePhoto? photo) {
      if (photo != null && !found.any((p) => p.image == photo.image)) {
        found.add(photo);
      }
    }

    final commons = tags['wikimedia_commons'];
    if (commons is String) {
      commons.split(';').map(MosquePhoto.commons).forEach(add);
    }
    final image = tags['image'];
    if (image is String) {
      for (final link in image.split(';')) {
        final uri = Uri.tryParse(link.trim());
        if (uri != null &&
            uri.host == 'commons.wikimedia.org' &&
            uri.pathSegments.length == 2 &&
            uri.pathSegments.first == 'wiki') {
          add(MosquePhoto.commons(uri.pathSegments.last));
        }
      }
    }
    final panoramax = tags['panoramax'];
    if (panoramax is String) {
      for (final id in panoramax.split(';')) {
        if (RegExp(r'^[0-9a-f-]{36}$').hasMatch(id.trim())) {
          add(MosquePhoto.panoramax(id.trim()));
        }
      }
    }
    return found;
  }
}

/// What a mosque may have, as people look for it.
enum MosqueFacility {
  /// A place for wudu.
  wudu,

  /// Toilets.
  toilets,

  /// Water to drink.
  drinkingWater,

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
  /// `toilets` (or an accessible one, `toilets:wheelchair`), `drinking_water`,
  /// `female` (women are served there) and `wheelchair` (`limited` counts as
  /// yes). Any other value says nothing.
  static Map<MosqueFacility, bool> fromTags(Map<String, Object?> tags) {
    bool? yesNo(Object? value) => switch (value) {
      'yes' || 'limited' || 'designated' => true,
      'no' => false,
      _ => null,
    };
    // No accessible toilet is not the same as no toilet.
    final accessible = yesNo(tags['toilets:wheelchair']) ?? false;
    return {
      wudu: ?(yesNo(tags['wudu']) ?? yesNo(tags['ablution'])),
      toilets: ?(yesNo(tags['toilets']) ?? (accessible ? true : null)),
      drinkingWater: ?yesNo(tags['drinking_water']),
      womenArea: ?yesNo(tags['female']),
      wheelchair: ?yesNo(tags['wheelchair']),
    };
  }

  /// How the facility is named in a note to the map's volunteers, with the
  /// tag they would set where there is one.
  String get noteWords => switch (this) {
    wudu => 'ablution (wudu) facilities',
    toilets => 'toilets (toilets=yes)',
    drinkingWater => 'drinking water (drinking_water=yes)',
    womenArea => "women's prayer area (female=yes)",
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
    this.complete = true,
  });

  /// Whether every source has answered; while false, one is still awaited
  /// and the list may grow.
  final bool complete;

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
  static const List<int> radii = [500, 1000, 3000, 10000];

  /// The radii a person can choose, in metres; 0 is [radii] in turn.
  static const List<int> choices = [
    0,
    300,
    500,
    1000,
    2000,
    5000,
    10000,
    20000,
  ];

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
