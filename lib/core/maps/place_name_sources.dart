import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';

import '../config/app_config.dart';
import '../diagnostics/app_logger.dart';
import '../widgets/app_pin_map.dart';
import 'google_maps_api.dart';
import 'google_storage.dart';
import 'osm_http.dart';
import 'place_label.dart';
import 'place_name.dart';

/// [PlaceNameSource] over Google's Geocoding API (v4), asked first where the
/// app draws Google's map (D-184), at the same time as OpenStreetMap
/// (D-225). The place, rounded to about 100 m, the app's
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
  static Uri query(MapPoint point, Locale locale) => Uri.parse(
    '${AppConfig.googleReverseGeocode}'
    '${point.latitude.toStringAsFixed(3)},'
    '${point.longitude.toStringAsFixed(3)}',
  ).replace(queryParameters: {'languageCode': locale.languageCode});

  @override
  Future<PlaceName?> nameOf(
    MapPoint point,
    Locale locale, {
    Future<void>? cancel,
  }) async {
    try {
      final name = await _api.ask(
        GoogleService.geocoding,
        method: 'GET',
        uri: query(point, locale),
        cancel: cancel,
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

/// [PlaceNameSource] over OpenStreetMap's Nominatim, asked at the same time
/// as Google's Geocoding API, and alone without Google's services (D-128,
/// D-225). The place, rounded to about 100 m, goes to OpenStreetMap, at most
/// once a second, with the app's name and nothing about the person.
class OsmPlaceNameSource implements PlaceNameSource {
  /// Creates the source; [http] for tests.
  OsmPlaceNameSource({OsmHttp? http}) : _http = http ?? OsmHttp();

  final OsmHttp _http;

  /// The names already found, by question, so a place is asked about once.
  final Map<Uri, PlaceName> _known = {};

  /// How long a name is waited for.
  static const Duration _wait = Duration(seconds: 8);

  /// The question for what [point] is called, down to its district (zoom 14:
  /// zoom 10 gave the city, or only the country), in [locale]'s language.
  static Uri query(MapPoint point, Locale locale) =>
      Uri.parse(AppConfig.nominatimReverse).replace(
        queryParameters: {
          'lat': point.latitude.toStringAsFixed(3),
          'lon': point.longitude.toStringAsFixed(3),
          'format': 'jsonv2',
          'zoom': '14',
          'addressdetails': '1',
          'accept-language': locale.languageCode,
        },
      );

  @override
  Future<PlaceName?> nameOf(
    MapPoint point,
    Locale locale, {
    Future<void>? cancel,
  }) async {
    final question = query(point, locale);
    if (_known[question] case final name?) return name;
    var cancelled = false;
    final abort = Completer<void>();
    void stop() {
      if (!abort.isCompleted) abort.complete();
    }

    unawaited(
      cancel?.then((_) {
        cancelled = true;
        stop();
      }),
    );
    try {
      if (!await OsmHttp.spaceNominatim(unwanted: () => cancelled)) return null;
      final (status, text) = await _http
          .send('GET', question, abort: abort.future)
          .timeout(_wait);
      if (status != HttpStatus.ok) return null;
      final label = labelOf(text, locale);
      if (label == null) return null;
      return _known[question] = PlaceName(label, PlaceSource.openStreetMap);
    } on Object catch (error) {
      if (!cancelled) {
        AppLogger.debug('OSM place name failed: ${error.runtimeType}');
        // A request that outlived its wait is dropped, not left to run.
        stop();
      }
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

/// Android and iOS implementation backed by their native geocoding service.
class PlatformPlaceNameSource implements PlaceNameSource {
  /// Creates a platform-backed source.
  const PlatformPlaceNameSource();

  @override
  Future<PlaceName?> nameOf(
    MapPoint point,
    Locale locale, {
    Future<void>? cancel,
  }) async {
    // About 10 m, as a place is saved: the phone's geocoder gets no finer.
    double round(double value) => double.parse(value.toStringAsFixed(4));
    try {
      final marks = await Geocoding()
          .placemarkFromCoordinates(
            round(point.latitude),
            round(point.longitude),
            locale: locale,
          )
          .timeout(const Duration(seconds: 8));
      for (final mark in marks) {
        final label = labelOf(mark, locale);
        if (label != null) return PlaceName(label, PlaceSource.device);
      }
      return null;
    } on Object catch (error) {
      AppLogger.debug('Place name failed: ${error.runtimeType}');
      return null;
    }
  }

  /// "District, City, Country" from [mark], as every screen names a place
  /// ([PlaceLabel]). Null when it names none of them.
  static String? labelOf(Placemark mark, Locale locale) => PlaceLabel.name(
    PlaceParts(
      district: _clean(mark.subLocality),
      city: _clean(mark.locality) ?? _clean(mark.subAdministrativeArea),
      region: _clean(mark.administrativeArea),
      country: _clean(mark.country),
    ),
    locale,
  );

  static String? _clean(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
