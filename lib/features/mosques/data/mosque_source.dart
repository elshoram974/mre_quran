import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import '../../../core/config/app_config.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/maps/osm_http.dart';
import '../../../core/maps/place_label.dart';
import '../domain/mosque.dart';

/// Why mosques could not be found or a mosque could not be told of.
class MosqueSourceException implements Exception {
  /// Creates the exception; [offline] when no server could be reached.
  const MosqueSourceException(this.message, {this.offline = false});

  /// What went wrong, for the log.
  final String message;

  /// Whether no server could be reached at all: the phone may be offline.
  final bool offline;

  @override
  String toString() => 'MosqueSourceException($message)';
}

/// What one search found: [full] when the source gave as many places as it
/// gives at once, so nearer mosques may have been left out.
typedef MosquesFound = ({List<Mosque> mosques, bool full});

/// Finds mosques on OpenStreetMap's map and tells its mappers of missing
/// ones. The app has no server of its own: both go to OpenStreetMap's free
/// public services, which ask for no key.
abstract interface class MosqueSource {
  /// The mosques within [radius] metres of [latitude], [longitude], in no
  /// order. Throws [MosqueSourceException] when no answer comes.
  Future<MosquesFound> around(double latitude, double longitude, int radius);

  /// The open notes on the map within [radius] metres of [latitude],
  /// [longitude], about mosques or not. Throws [MosqueSourceException] when
  /// no answer comes.
  Future<List<MapNote>> notes(double latitude, double longitude, int radius);

  /// The photo of the Wikidata item [id] (`Q123`), or null when it has
  /// none. Throws [MosqueSourceException] when no answer comes.
  Future<MosquePhoto?> wikidataPhoto(String id);

  /// Leaves [report] as a public note on the map, for OpenStreetMap's
  /// volunteers to check and add. Anonymous. Throws [MosqueSourceException]
  /// when it is not sent.
  Future<void> report(MosqueReport report);
}

/// [MosqueSource] over OpenStreetMap: Nominatim, then the Overpass API, to
/// search; the notes API to report.
///
/// Nominatim answers in about a second but knows only named mosques;
/// Overpass knows every mosque but is often busy, so it is asked only when
/// Nominatim cannot answer.
///
/// Nominatim is asked for places of worship, of which Muslims' are kept.
/// Asked for «mosque» it matches names, and gives the streets named after
/// one (D-191); it is asked so only where other faiths' places fill the
/// first answer.
///
/// What is sent: the place searched around, rounded to three decimals
/// (about 100 m), and, for a report, the point chosen on the map and the
/// name typed. Nothing that says who sent it.
class OsmMosqueSource implements MosqueSource {
  /// Creates the source; [http] for tests.
  OsmMosqueSource({OsmHttp? http}) : _http = http ?? OsmHttp();

  final OsmHttp _http;

  /// The most results Nominatim gives for one search.
  static const int nominatimLimit = 40;

  /// The Nominatim search for [amenity] in the square of half-side [radius]
  /// metres around a point.
  static Uri nominatimQuery(
    double latitude,
    double longitude,
    int radius, {
    String amenity = 'place_of_worship',
  }) {
    final (:west, :south, :east, :north) = box(latitude, longitude, radius);
    String fixed(double value) => value.toStringAsFixed(4);
    return Uri.parse(AppConfig.nominatimSearch).replace(
      queryParameters: {
        'amenity': amenity,
        'format': 'jsonv2',
        'viewbox': [
          fixed(west),
          fixed(north),
          fixed(east),
          fixed(south),
        ].join(','),
        'bounded': '1',
        'limit': '$nominatimLimit',
        'addressdetails': '1',
        'namedetails': '1',
        'extratags': '1',
      },
    );
  }

  /// The square of half-side [radius] metres around a point rounded to
  /// about 100 m.
  static ({double west, double south, double east, double north}) box(
    double latitude,
    double longitude,
    int radius,
  ) {
    final lat = round(latitude);
    final lon = round(longitude);
    final dLat = radius / 111320;
    final dLon = radius / (111320 * math.cos(lat * math.pi / 180)).abs();
    return (
      west: lon - dLon,
      south: lat - dLat,
      east: lon + dLon,
      north: lat + dLat,
    );
  }

  /// The search for the open notes in the square of half-side [radius]
  /// metres around a point.
  static Uri notesQuery(double latitude, double longitude, int radius) {
    final (:west, :south, :east, :north) = box(latitude, longitude, radius);
    String fixed(double value) => value.toStringAsFixed(4);
    return Uri.parse(AppConfig.osmNotesApi).replace(
      queryParameters: {
        'bbox': [
          fixed(west),
          fixed(south),
          fixed(east),
          fixed(north),
        ].join(','),
        'closed': '0',
        'limit': '100',
      },
    );
  }

  /// The Overpass query for places of worship of Muslims around a point:
  /// nodes, and the centres of buildings and areas.
  static String overpassQuery(double latitude, double longitude, int radius) =>
      '[out:json][timeout:25];'
      'nwr["amenity"="place_of_worship"]["religion"="muslim"]'
      '(around:$radius,${round(latitude)},${round(longitude)});'
      'out center tags;';

  /// [degrees] rounded to three decimals: the search needs no finer place.
  static double round(double degrees) =>
      (degrees * 1000).roundToDouble() / 1000;

  @override
  Future<MosquesFound> around(
    double latitude,
    double longitude,
    int radius,
  ) async {
    Object? last;
    var reached = false;
    final body = Uri.encodeQueryComponent(
      overpassQuery(latitude, longitude, radius),
    );
    final tries = <(String, Future<MosquesFound> Function())>[
      ('Nominatim', () => _nominatim(latitude, longitude, radius)),
      for (final server in AppConfig.overpassServers)
        (
          server,
          () async => (
            mosques: parseOverpass(
              await _answer(
                'POST',
                Uri.parse(server),
                body: 'data=$body',
                type: ContentType('application', 'x-www-form-urlencoded'),
              ),
            ),
            full: false,
          ),
        ),
    ];
    for (final (name, ask) in tries) {
      try {
        return await ask();
      } on MosqueSourceException catch (error) {
        reached = true;
        last = error.message;
      } on SocketException catch (error) {
        last = error.runtimeType;
      } on TimeoutException catch (error) {
        reached = true;
        last = error.runtimeType;
      } on HttpException catch (error) {
        last = error.runtimeType;
      } on FormatException catch (error) {
        reached = true;
        last = error.runtimeType;
      }
      AppLogger.debug('Mosque search on $name failed: $last');
    }
    throw MosqueSourceException('$last', offline: !reached);
  }

  Future<MosquesFound> _nominatim(
    double latitude,
    double longitude,
    int radius,
  ) async {
    Future<String> ask(String amenity) async {
      await OsmHttp.spaceNominatim();
      return _answer(
        'GET',
        nominatimQuery(latitude, longitude, radius, amenity: amenity),
      );
    }

    final worship = await ask('place_of_worship');
    final mosques = parseNominatim(worship);
    final full =
        (jsonDecode(worship) as List<Object?>).length >= nominatimLimit;
    // Other faiths' places crowd the mosques out of a full answer.
    if (full && mosques.length * 2 < nominatimLimit) {
      try {
        mosques.addAll(parseNominatim(await ask('mosque')));
      } on Exception catch (error) {
        // The first answer stands.
        AppLogger.debug('Mosque name search failed: ${error.runtimeType}');
      }
    }
    return (mosques: mosques.toSet().toList(), full: full);
  }

  /// The text of a successful answer.
  Future<String> _answer(
    String method,
    Uri uri, {
    String? body,
    ContentType? type,
  }) async {
    final (status, text) = await _send(method, uri, body: body, type: type);
    if (status != HttpStatus.ok) throw MosqueSourceException('HTTP $status');
    return text;
  }

  @override
  Future<List<MapNote>> notes(
    double latitude,
    double longitude,
    int radius,
  ) async {
    try {
      final (status, text) = await _send(
        'GET',
        notesQuery(latitude, longitude, radius),
      );
      if (status != HttpStatus.ok) throw MosqueSourceException('HTTP $status');
      return parseNotes(text);
    } on SocketException catch (error) {
      throw MosqueSourceException('${error.runtimeType}', offline: true);
    } on HttpException catch (error) {
      throw MosqueSourceException('${error.runtimeType}', offline: true);
    } on TimeoutException catch (error) {
      throw MosqueSourceException('${error.runtimeType}');
    } on FormatException catch (error) {
      throw MosqueSourceException('${error.runtimeType}');
    }
  }

  @override
  Future<MosquePhoto?> wikidataPhoto(String id) async {
    if (!RegExp(r'^Q[0-9]+$').hasMatch(id)) return null;
    try {
      final (status, text) = await _send(
        'GET',
        Uri.https('www.wikidata.org', '/wiki/Special:EntityData/$id.json'),
      );
      if (status != HttpStatus.ok) throw MosqueSourceException('HTTP $status');
      return parseWikidataPhoto(text);
    } on SocketException catch (error) {
      throw MosqueSourceException('${error.runtimeType}', offline: true);
    } on HttpException catch (error) {
      throw MosqueSourceException('${error.runtimeType}', offline: true);
    } on TimeoutException catch (error) {
      throw MosqueSourceException('${error.runtimeType}');
    } on FormatException catch (error) {
      throw MosqueSourceException('${error.runtimeType}');
    }
  }

  /// The photo (P18, a Commons file) of a Wikidata item's JSON; null when
  /// it has none.
  static MosquePhoto? parseWikidataPhoto(String text) {
    final json = jsonDecode(text);
    final entities = json is Map<String, Object?> ? json['entities'] : null;
    if (entities is! Map<String, Object?> || entities.isEmpty) return null;
    final entity = entities.values.first;
    final claims = entity is Map<String, Object?> ? entity['claims'] : null;
    final images = claims is Map<String, Object?> ? claims['P18'] : null;
    if (images is! List || images.isEmpty) return null;
    final first = images.first;
    final snak = first is Map<String, Object?> ? first['mainsnak'] : null;
    final value = snak is Map<String, Object?> ? snak['datavalue'] : null;
    final file = value is Map<String, Object?> ? value['value'] : null;
    return file is String ? MosquePhoto.commons(file) : null;
  }

  @override
  Future<void> report(MosqueReport report) async {
    final uri = Uri.parse(AppConfig.osmNotesApi).replace(
      queryParameters: {
        'lat': report.latitude.toStringAsFixed(6),
        'lon': report.longitude.toStringAsFixed(6),
        'text': report.noteText(AppConfig.name),
      },
    );
    try {
      final (status, _) = await _send('POST', uri);
      if (status != HttpStatus.ok) {
        throw MosqueSourceException('HTTP $status');
      }
    } on SocketException catch (error) {
      throw MosqueSourceException('${error.runtimeType}', offline: true);
    } on HttpException catch (error) {
      throw MosqueSourceException('${error.runtimeType}', offline: true);
    } on TimeoutException catch (error) {
      throw MosqueSourceException('${error.runtimeType}');
    }
  }

  /// Reads the notes out of the notes API's GeoJSON answer. A note with no
  /// place or no words is left out.
  static List<MapNote> parseNotes(String text) {
    final json = jsonDecode(text);
    final features = json is Map<String, Object?> ? json['features'] : null;
    if (features is! List) throw const FormatException('Not a notes answer');
    return [
      for (final feature in features)
        if (feature is Map<String, Object?>) ?_note(feature),
    ];
  }

  static MapNote? _note(Map<String, Object?> feature) {
    final geometry = feature['geometry'];
    final properties = feature['properties'];
    if (geometry is! Map<String, Object?> ||
        properties is! Map<String, Object?>) {
      return null;
    }
    final at = geometry['coordinates'];
    final id = properties['id'];
    final comments = properties['comments'];
    if (at is! List || at.length < 2 || id is! num || comments is! List) {
      return null;
    }
    final [lon, lat, ...] = at;
    final first = comments.isEmpty ? null : comments.first;
    final words = first is Map<String, Object?> ? first['text'] : null;
    if (lat is! num || lon is! num || words is! String || words.isEmpty) {
      return null;
    }
    // «2024-05-01 12:00:00 UTC»
    final created = DateTime.tryParse(
      '${properties['date_created']}'.replaceFirst(' UTC', 'Z'),
    );
    return MapNote(
      id: id.toInt(),
      latitude: lat.toDouble(),
      longitude: lon.toDouble(),
      text: words.trim(),
      created: created ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  Future<(int, String)> _send(
    String method,
    Uri uri, {
    String? body,
    ContentType? type,
  }) => _http.send(method, uri, body: body, type: type);

  /// Reads the mosques out of a Nominatim answer. Places with no point, and
  /// places that are not a mosque (streets, other faiths' places), are left
  /// out.
  static List<Mosque> parseNominatim(String text) {
    final json = jsonDecode(text);
    if (json is! List) throw const FormatException('Not a Nominatim answer');
    return [
      for (final place in json)
        if (place is Map<String, Object?>) ?_nominatimMosque(place),
    ];
  }

  static final RegExp _mosqueName = RegExp(
    'مسجد|جامع|مصل[ىي]|mosque|masjid|masjed|musalla|mosquée|camii',
    caseSensitive: false,
  );

  /// A building tagged a mosque, or a place of worship that is Muslims', or
  /// says so in its name where no faith is given.
  static bool _isMosque(Map<String, Object?> place) {
    final extra = place['extratags'];
    final religion = extra is Map<String, Object?> ? extra['religion'] : null;
    if (religion != null && religion != 'muslim') return false;
    if (place['type'] == 'mosque') return true;
    if (place['category'] != 'amenity' || place['type'] != 'place_of_worship') {
      return false;
    }
    if (religion == 'muslim') return true;
    final names = place['namedetails'];
    return _mosqueName.hasMatch(
      '${place['name']} ${names is Map<String, Object?> ? names.values.join(' ') : ''}',
    );
  }

  static Mosque? _nominatimMosque(Map<String, Object?> place) {
    final type = place['osm_type'];
    final id = place['osm_id'];
    final lat = double.tryParse('${place['lat']}');
    final lon = double.tryParse('${place['lon']}');
    if (type is! String || id is! num || lat == null || lon == null) {
      return null;
    }
    if (!_isMosque(place)) return null;
    final details = place['namedetails'];
    final address = place['address'];
    final extra = place['extratags'];
    return _mosque(
      tags: extra is Map<String, Object?> ? extra : const {},
      id: '$type/${id.toInt()}',
      latitude: lat,
      longitude: lon,
      names: details is Map<String, Object?> ? details : const {},
      street: address is Map<String, Object?> ? address['road'] : null,
      number: address is Map<String, Object?> ? address['house_number'] : null,
      suburb: PlaceParts.nominatim(address).district,
      city: PlaceParts.nominatim(address).city,
    );
  }

  /// Reads the mosques out of an Overpass answer. Elements with no place
  /// are left out.
  static List<Mosque> parseOverpass(String text) {
    final json = jsonDecode(text);
    if (json is! Map<String, Object?>) {
      throw const FormatException('Not an Overpass answer');
    }
    final elements = json['elements'];
    if (elements is! List) return const [];
    return [
      for (final element in elements)
        if (element is Map<String, Object?>) ?_overpassMosque(element),
    ];
  }

  static Mosque? _overpassMosque(Map<String, Object?> element) {
    final type = element['type'];
    final id = element['id'];
    final center = element['center'];
    final at = center is Map<String, Object?> ? center : element;
    final lat = at['lat'];
    final lon = at['lon'];
    if (type is! String || id is! num || lat is! num || lon is! num) {
      return null;
    }
    final tags = element['tags'];
    final tag = tags is Map<String, Object?> ? tags : const <String, Object?>{};
    return _mosque(
      tags: tag,
      id: '$type/${id.toInt()}',
      latitude: lat.toDouble(),
      longitude: lon.toDouble(),
      names: tag,
      street: tag['addr:street'],
      number: tag['addr:housenumber'],
      suburb: tag['addr:suburb'],
      city: tag['addr:city'] ?? tag['addr:place'],
    );
  }

  /// A mosque from the map's tags: its names from [names] (`name`,
  /// `name:ar`, `name:en`), its address from the rest, its facilities and
  /// contacts from [tags].
  static Mosque _mosque({
    required Map<String, Object?> tags,
    required String id,
    required double latitude,
    required double longitude,
    required Map<String, Object?> names,
    Object? street,
    Object? number,
    Object? suburb,
    Object? city,
  }) {
    String? text(Object? value) =>
        value is String && value.trim().isNotEmpty ? value.trim() : null;
    final address = PlaceLabel.address(
      street: text(street),
      number: text(number),
      district: text(suburb),
      city: text(city),
    );
    return Mosque(
      id: id,
      latitude: latitude,
      longitude: longitude,
      names: {
        'ar': ?text(names['name:ar']),
        'en': ?text(names['name:en']),
        '': ?text(names['name']),
      },
      address: address,
      facilities: MosqueFacility.fromTags(tags),
      phone: text(tags['phone'] ?? tags['contact:phone']),
      website: text(tags['website'] ?? tags['contact:website']),
      openingHours: text(tags['opening_hours']),
      capacity: int.tryParse('${tags['capacity:persons'] ?? tags['capacity']}'),
      photos: MosquePhoto.fromTags(tags),
      wikidata: text(tags['wikidata']),
    );
  }
}
