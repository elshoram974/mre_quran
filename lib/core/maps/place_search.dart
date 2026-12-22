import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';

import '../config/app_config.dart';
import '../diagnostics/app_logger.dart';
import '../widgets/app_pin_map.dart' show MapPoint;
import 'google_maps_api.dart';
import 'google_place_search.dart';
import 'google_storage.dart';
import 'map_services.dart';
import 'osm_http.dart';
import 'place_label.dart';

/// A place offered for what was typed.
@immutable
class PlaceSuggestion {
  /// Creates a suggestion at [point], which is null for one that still has to
  /// be picked ([PlaceSuggestionSource.pick]) before it has a point, as
  /// Google's have. [label] is [name] and what lies around it, unless given.
  const PlaceSuggestion(
    this.point, {
    this.name,
    this.detail,
    String? label,
    this.source = PlaceSource.openStreetMap,
    this.placeId,
  }) : label = label ?? name;

  /// Where it is; null until it is picked, for Google's.
  final MapPoint? point;

  /// What it is called; null when only its coordinates are known.
  final String? name;

  /// The district, city and country around it.
  final String? detail;

  /// "Name, District, City, Country": what is shown of it once it is picked;
  /// null without a [name].
  final String? label;

  /// Who suggested it.
  final PlaceSource source;

  /// Google's id for it, for [PlaceSuggestionSource.pick].
  final String? placeId;

  /// The [label] a saved place may carry: Google's Places terms do not allow
  /// its text to be kept ([GoogleStorage]), so a Google suggestion has none
  /// and the point is named again when it is saved.
  String? get storableLabel =>
      source == PlaceSource.google && !GoogleStorage.keepPlacesText
      ? null
      : label;

  /// This suggestion called [name].
  PlaceSuggestion named(String name) => PlaceSuggestion(
    point,
    name: name,
    detail: detail,
    source: source,
    placeId: placeId,
  );

  /// This suggestion once it is at [point].
  PlaceSuggestion at(MapPoint point) => PlaceSuggestion(
    point,
    name: name,
    detail: detail,
    label: label,
    source: source,
    placeId: placeId,
  );
}

/// Suggests places for typed words.
abstract interface class PlaceSuggestionSource {
  /// The places matching [query], nearest [near] first where the service can
  /// tell. Empty when nothing matches. Throws when no answer can be had.
  /// Completing [cancel] says the answer is no longer wanted.
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  });

  /// [suggestion] with its point, for it to be chosen. A suggestion that has
  /// one is returned as it is. Throws when the point cannot be had.
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  });
}

/// [PlaceSuggestionSource] over Photon, which allows search as you type
/// under fair use. The typed words go to komoot, with the middle of the map
/// rounded to about 1 km, and the app named; nothing about the person.
class PhotonPlaceSource implements PlaceSuggestionSource {
  /// Creates the source; [http] for tests.
  PhotonPlaceSource({OsmHttp? http}) : _http = http ?? OsmHttp();

  final OsmHttp _http;

  /// Answers kept, so a name typed again is not asked again.
  final Map<Uri, List<PlaceSuggestion>> _cache = {};

  /// The most places asked for.
  static const int limit = 8;

  static const int _cacheSize = 50;
  static const Duration _wait = Duration(seconds: 8);

  /// The question for [query]. Photon has no Arabic: with no `lang` it gives
  /// the local names.
  static Uri address(String query, Locale locale, MapPoint? near) =>
      Uri.parse(AppConfig.photonSearch).replace(
        queryParameters: {
          'q': query.trim(),
          'limit': '$limit',
          if (locale.languageCode == 'en') 'lang': 'en',
          if (near != null) ...{
            'lat': near.latitude.toStringAsFixed(2),
            'lon': near.longitude.toStringAsFixed(2),
          },
        },
      );

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  }) async {
    final question = address(query, locale, near);
    if (_cache[question] case final known?) return known;
    final (status, text) = await _http
        .send('GET', question, abort: cancel?.future)
        .timeout(_wait);
    if (status != HttpStatus.ok) throw HttpException('Photon $status');
    final places = parse(text, locale);
    if (_cache.length >= _cacheSize) _cache.remove(_cache.keys.first);
    return _cache[question] = places;
  }

  @override
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  }) async => suggestion;

  /// The places of a Photon answer (GeoJSON), each once, named as [locale]
  /// reads. Throws [FormatException] when it is not one.
  static List<PlaceSuggestion> parse(String text, Locale locale) {
    final json = jsonDecode(text);
    final features = json is Map<String, Object?> ? json['features'] : null;
    if (features is! List) throw const FormatException('Not a Photon answer');
    final seen = <String>{};
    final places = <PlaceSuggestion>[];
    for (final feature in features) {
      if (feature case {
        'geometry': {'coordinates': [final num lon, final num lat, ...]},
        'properties': final Map<String, Object?> properties,
      }) {
        String? of(String key) {
          final value = properties[key];
          return value is String && value.trim().isNotEmpty
              ? value.trim()
              : null;
        }

        final name = of('name') ?? of('street') ?? of('city');
        if (name == null) continue;
        final parts = PlaceParts.photon(properties);
        final detail = PlaceLabel.name(parts, locale, of: name);
        if (!seen.add('${PlaceLabel.key(name)}|$detail')) continue;
        places.add(
          PlaceSuggestion(
            (latitude: lat.toDouble(), longitude: lon.toDouble()),
            name: name,
            detail: detail,
            label: PlaceLabel.label(name, parts, locale),
          ),
        );
      }
    }
    return places;
  }
}

/// [PlaceSuggestionSource] over the phone's own geocoder, which gives points
/// without names.
class PlatformPlaceSource implements PlaceSuggestionSource {
  /// Creates the source.
  const PlatformPlaceSource();

  static const int _limit = 5;

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  }) async {
    final locations = await Geocoding()
        .locationFromAddress(query.trim(), locale: locale)
        .timeout(const Duration(seconds: 8));
    return [
      for (final point in {
        for (final location in locations)
          (latitude: location.latitude, longitude: location.longitude),
      }.take(_limit))
        PlaceSuggestion(point, source: PlaceSource.device),
    ];
  }

  @override
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  }) async => suggestion;
}

/// Asks [primary], and [fallback] only when it fails.
class FallbackPlaceSource implements PlaceSuggestionSource {
  /// Creates the pair; no [fallback] on a phone without a geocoder.
  const FallbackPlaceSource(this.primary, [this.fallback]);

  /// Asked first.
  final PlaceSuggestionSource primary;

  /// Asked when [primary] throws.
  final PlaceSuggestionSource? fallback;

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  }) async {
    try {
      return await primary.suggest(
        query,
        locale: locale,
        near: near,
        cancel: cancel,
      );
    } on Object catch (error) {
      final other = fallback;
      if (other == null || (cancel?.isCompleted ?? false)) rethrow;
      AppLogger.debug('Place suggestions failed: ${error.runtimeType}');
      return other.suggest(query, locale: locale, near: near, cancel: cancel);
    }
  }

  @override
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  }) => primary.pick(suggestion, locale: locale, near: near);
}

/// Google's place search first where the app draws Google's map, and
/// OpenStreetMap's data (Photon) in the same call when Google gives nothing;
/// the phone's own geocoder last, where it has one (D-128, D-184). Without
/// Google Play services, OpenStreetMap's alone.
final placeSuggestionSourceProvider = Provider<PlaceSuggestionSource>((ref) {
  final google = ref.watch(googleMapsAvailableProvider).value ?? true;
  final openStreetMap = FallbackPlaceSource(
    PhotonPlaceSource(),
    google ? const PlatformPlaceSource() : null,
  );
  return google
      ? GoogleFirstPlaceSource(
          GooglePlaceSource(ref.watch(googleMapsApiProvider)),
          openStreetMap,
        )
      : openStreetMap;
});
