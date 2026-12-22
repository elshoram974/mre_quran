import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';

import '../../../core/config/app_config.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/maps/google_storage.dart';
import '../../../core/maps/osm_http.dart';
import '../../../core/maps/place_label.dart';
import '../domain/prayer_times.dart';
import 'place_name_source.dart';

/// [PlaceNameSource] over OpenStreetMap's Nominatim, asked when Google's
/// Geocoding API gives nothing and before the phone's own geocoder (D-128,
/// D-184). The place, rounded, goes to OpenStreetMap.
class OsmPlaceNameSource implements PlaceNameSource {
  /// Creates the source; [http] for tests.
  OsmPlaceNameSource({OsmHttp? http}) : _http = http ?? OsmHttp();

  final OsmHttp _http;

  /// The names already found, by question, so a place is asked about once.
  final Map<Uri, PlaceName> _known = {};

  /// How long a name is waited for before the phone's own geocoder is asked.
  static const Duration _wait = Duration(seconds: 8);

  /// The question for what [place] is called, down to its district (zoom 14:
  /// zoom 10 gave the city, or only the country), in [locale]'s language.
  static Uri query(PrayerPlace place, Locale locale) =>
      Uri.parse(AppConfig.nominatimReverse).replace(
        queryParameters: {
          'lat': place.latitude.toStringAsFixed(3),
          'lon': place.longitude.toStringAsFixed(3),
          'format': 'jsonv2',
          'zoom': '14',
          'addressdetails': '1',
          'accept-language': locale.languageCode,
        },
      );

  @override
  Future<PlaceName?> nameOf(PrayerPlace place, Locale locale) async {
    final question = query(place, locale);
    if (_known[question] case final name?) return name;
    try {
      await OsmHttp.spaceNominatim();
      final (status, text) = await _http.send('GET', question).timeout(_wait);
      if (status != HttpStatus.ok) return null;
      final label = labelOf(text, locale);
      if (label == null) return null;
      return _known[question] = PlaceName(label, PlaceSource.openStreetMap);
    } on Object catch (error) {
      AppLogger.debug('OSM place name failed: ${error.runtimeType}');
      return null;
    }
  }

  /// "District, City, Country" from a Nominatim answer, as every screen names
  /// a place ([PlaceLabel]); null when it names none of them.
  static String? labelOf(String text, Locale locale) {
    final json = jsonDecode(text);
    final address = json is Map<String, Object?> ? json['address'] : null;
    return PlaceLabel.name(PlaceParts.nominatim(address), locale);
  }
}
