import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../../../core/config/app_config.dart';
import '../../../core/maps/google_maps_api.dart';
import '../../../core/maps/google_storage.dart';
import '../../../core/maps/place_label.dart';
import '../domain/prayer_times.dart';
import 'place_name_source.dart';

/// [PlaceNameSource] over Google's Geocoding API (v4), asked first where the
/// app draws Google's map (D-184); when it gives nothing, the next source is
/// asked in the same call. The place, rounded to about 100 m, the app's
/// language, and the app's Maps key and identity go to Google.
///
/// Each request is billed (Geocoding Essentials), so only the address
/// components are asked for.
class GooglePlaceNameSource implements PlaceNameSource {
  /// Creates the source over [api].
  const GooglePlaceNameSource(this._api);

  final GoogleMapsApi _api;

  /// The fields asked for.
  static const String fieldMask = 'results.addressComponents';

  /// The question for what [place] is called, in [locale]'s language.
  static Uri query(PrayerPlace place, Locale locale) => Uri.parse(
    '${AppConfig.googleReverseGeocode}'
    '${place.latitude.toStringAsFixed(3)},'
    '${place.longitude.toStringAsFixed(3)}',
  ).replace(queryParameters: {'languageCode': locale.languageCode});

  @override
  Future<PlaceName?> nameOf(PrayerPlace place, Locale locale) async {
    try {
      final name = await _api.ask(
        GoogleService.geocoding,
        method: 'GET',
        uri: query(place, locale),
        headers: const {'X-Goog-FieldMask': fieldMask},
        parse: (text) => labelOf(text, locale),
      );
      return PlaceName(name, PlaceSource.google);
    } on GoogleUnavailable {
      return null;
    }
  }

  /// "District, City, Country" from a Geocoding answer, as every screen
  /// names a place ([PlaceLabel]). Throws [GoogleUnavailable] when it names
  /// none of them, and [FormatException] when it is not an answer.
  static String labelOf(String text, Locale locale) {
    final json = jsonDecode(text);
    if (json is! Map<String, Object?>) {
      throw const FormatException('Not a Geocoding answer');
    }
    final results = json['results'];
    final components = <Object?>[
      if (results is List)
        for (final result in results)
          if (result case {'addressComponents': final List<Object?> list})
            ...list,
    ];
    final name = PlaceLabel.name(PlaceParts.google(components), locale);
    if (name == null) throw const GoogleUnavailable('no name');
    return name;
  }
}
