import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';

import '../../../core/config/app_config.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/maps/osm_http.dart';
import '../domain/prayer_times.dart';
import 'place_name_source.dart';

/// [PlaceNameSource] over OpenStreetMap's Nominatim, asked before the
/// phone's own geocoder (D-128). The place, rounded, goes to OpenStreetMap.
class OsmPlaceNameSource implements PlaceNameSource {
  /// Creates the source; [http] for tests.
  OsmPlaceNameSource({OsmHttp? http}) : _http = http ?? OsmHttp();

  final OsmHttp _http;

  /// The names already found, by question, so a place is asked about once.
  final Map<Uri, String> _known = {};

  /// How long a name is waited for before the phone's own geocoder is asked.
  static const Duration _wait = Duration(seconds: 8);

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
    final question = query(place, locale);
    if (_known[question] case final name?) return name;
    try {
      await OsmHttp.spaceNominatim();
      final (status, text) = await _http.send('GET', question).timeout(_wait);
      if (status != HttpStatus.ok) return null;
      final name = labelOf(text);
      if (name != null) _known[question] = name;
      return name;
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
