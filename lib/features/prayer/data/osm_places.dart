import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';

import '../../../core/config/app_config.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/maps/osm_http.dart';
import '../domain/prayer_times.dart';
import 'place_name_source.dart';
import 'place_search_source.dart';

/// [PlaceSearchSource] over OpenStreetMap's Nominatim, for a phone with no
/// geocoder of its own (no Google Play services: D-113). The typed words go
/// to OpenStreetMap.
class OsmPlaceSearchSource implements PlaceSearchSource {
  /// Creates the source; [http] for tests.
  OsmPlaceSearchSource({OsmHttp? http}) : _http = http ?? OsmHttp();

  final OsmHttp _http;

  /// The most places a search asks for.
  static const int limit = 5;

  /// The search for [query], with names in [locale]'s language.
  static Uri query(String query, Locale locale) =>
      Uri.parse(AppConfig.nominatimSearch).replace(
        queryParameters: {
          'q': query.trim(),
          'format': 'jsonv2',
          'limit': '$limit',
          'accept-language': locale.languageCode,
        },
      );

  @override
  Future<List<PrayerPlace>> search(String query, Locale locale) async {
    if (query.trim().isEmpty) return const [];
    try {
      await OsmHttp.spaceNominatim();
      final (status, text) = await _http.send(
        'GET',
        OsmPlaceSearchSource.query(query, locale),
      );
      if (status != HttpStatus.ok) return const [];
      return parse(text);
    } on Object catch (error) {
      AppLogger.debug('OSM place search failed: ${error.runtimeType}');
      return const [];
    }
  }

  /// The places of a Nominatim answer, each once.
  static List<PrayerPlace> parse(String text) {
    final json = jsonDecode(text);
    if (json is! List) return const [];
    return {
      for (final place in json)
        if (place is Map<String, Object?>)
          if ((
                double.tryParse('${place['lat']}'),
                double.tryParse('${place['lon']}'),
              )
              case (final lat?, final lon?))
            PrayerPlace(lat, lon),
    }.toList(growable: false);
  }
}

/// [PlaceNameSource] over OpenStreetMap's Nominatim, for a phone with no
/// geocoder of its own (D-113). The place, rounded, goes to OpenStreetMap.
class OsmPlaceNameSource implements PlaceNameSource {
  /// Creates the source; [http] for tests.
  OsmPlaceNameSource({OsmHttp? http}) : _http = http ?? OsmHttp();

  final OsmHttp _http;

  /// The question for what [place] is called, at the size of a town, in
  /// [locale]'s language.
  static Uri query(PrayerPlace place, Locale locale) =>
      Uri.parse(AppConfig.nominatimReverse).replace(
        queryParameters: {
          'lat': place.latitude.toStringAsFixed(3),
          'lon': place.longitude.toStringAsFixed(3),
          'format': 'jsonv2',
          'zoom': '10',
          'accept-language': locale.languageCode,
        },
      );

  @override
  Future<String?> nameOf(PrayerPlace place, Locale locale) async {
    try {
      await OsmHttp.spaceNominatim();
      final (status, text) = await _http.send('GET', query(place, locale));
      if (status != HttpStatus.ok) return null;
      return labelOf(text);
    } on Object catch (error) {
      AppLogger.debug('OSM place name failed: ${error.runtimeType}');
      return null;
    }
  }

  /// "City, Country" from a Nominatim answer, as the phone's own geocoder
  /// gives it; null when it names neither.
  static String? labelOf(String text) {
    final json = jsonDecode(text);
    final address = json is Map<String, Object?> ? json['address'] : null;
    if (address is! Map<String, Object?>) return null;
    String? clean(Object? value) =>
        value is String && value.trim().isNotEmpty ? value.trim() : null;
    final area =
        clean(address['city']) ??
        clean(address['town']) ??
        clean(address['village']) ??
        clean(address['county']) ??
        clean(address['state']);
    final country = clean(address['country']);
    final parts = [?area, if (country != area) ?country];
    return parts.isEmpty ? null : parts.join(', ');
  }
}
