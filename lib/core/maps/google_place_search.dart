import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../config/app_config.dart';
import '../widgets/app_pin_map.dart' show MapPoint;
import 'google_maps_api.dart';
import 'google_storage.dart';
import 'place_label.dart';
import 'place_search.dart';

/// [PlaceSuggestionSource] over Google's Places API (New): Autocomplete for
/// the suggestions and Place Details for the point of the one picked, in one
/// billing session (D-184).
///
/// What costs money is kept to the least: the fields asked for ([suggestMask]
/// and [pointMask]) are the cheapest that serve (Autocomplete's own, and
/// Place Details Essentials), the session token ties the typed requests to
/// the pick so they are not charged one by one, and the pick asks for the
/// point only: the name is Google's Geocoding API's, asked when the place is
/// saved, because the Places terms do not let its text be kept.
///
/// What is sent: the typed words, the app's language, the middle of the map
/// rounded to about 1 km, the session's random token, and the app's Maps key
/// and identity. Nothing about the person.
class GooglePlaceSource implements PlaceSuggestionSource {
  /// Creates the source over [api]; [clock] and [newToken] for tests.
  GooglePlaceSource(
    this._api, {
    DateTime Function()? clock,
    String Function()? newToken,
  }) : _clock = clock ?? DateTime.now,
       _newToken = newToken ?? _randomToken;

  final GoogleMapsApi _api;
  final DateTime Function() _clock;
  final String Function() _newToken;

  String? _token;
  DateTime? _tokenAt;

  /// The fields of a suggestion asked for.
  static const String suggestMask =
      'suggestions.placePrediction.placeId,'
      'suggestions.placePrediction.structuredFormat';

  /// The field of a pick asked for: the point, a Place Details Essentials
  /// field (`displayName` would make it Pro, dearer).
  static const String pointMask = 'location';

  /// How long a token is used before another is made: a session Google
  /// bills as one lasts only a few minutes.
  static const Duration sessionLength = Duration(minutes: 3);

  /// How far from the map's middle places are preferred, in metres (the most
  /// Google takes).
  static const double biasRadius = 50000;

  /// The token of the typing session now, made when there is none or it is
  /// old. The clock may be set back (D-159), which counts as old.
  String get token {
    final now = _clock();
    final at = _tokenAt;
    if (_token == null ||
        at == null ||
        now.difference(at).abs() >= sessionLength) {
      _token = _newToken();
      _tokenAt = now;
    }
    return _token!;
  }

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  }) => _api.ask(
    GoogleService.places,
    method: 'POST',
    uri: Uri.parse(AppConfig.placesAutocomplete),
    headers: const {
      'Content-Type': 'application/json; charset=utf-8',
      'X-Goog-FieldMask': suggestMask,
    },
    body: jsonEncode({
      'input': query.trim(),
      'languageCode': locale.languageCode,
      'sessionToken': token,
      if (near != null)
        'locationBias': {
          'circle': {
            'center': {
              'latitude': double.parse(near.latitude.toStringAsFixed(2)),
              'longitude': double.parse(near.longitude.toStringAsFixed(2)),
            },
            'radius': biasRadius,
          },
        },
    }),
    cancel: cancel?.future,
    parse: (text) => parse(text, locale),
  );

  @override
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  }) async {
    if (suggestion.point != null) return suggestion;
    final id = suggestion.placeId;
    if (id == null) throw const GoogleUnavailable('no place id');
    final point = await _api.ask(
      GoogleService.places,
      method: 'GET',
      uri: Uri.parse('${AppConfig.placesDetails}${Uri.encodeComponent(id)}')
          .replace(queryParameters: {'sessionToken': token}),
      headers: const {'X-Goog-FieldMask': pointMask},
      parse: parsePoint,
    );
    // The pick ends the session: the next words start another.
    _token = null;
    return suggestion.at(point);
  }

  /// The places of an Autocomplete answer, which has no `suggestions` when
  /// nothing matches (then [GoogleUnavailable]: OpenStreetMap is asked).
  static List<PlaceSuggestion> parse(String text, Locale locale) {
    final json = jsonDecode(text);
    if (json is! Map<String, Object?>) {
      throw const FormatException('Not a Places answer');
    }
    final suggestions = json['suggestions'];
    final places = <PlaceSuggestion>[
      if (suggestions is List)
        for (final suggestion in suggestions) ?_suggestion(suggestion, locale),
    ];
    if (places.isEmpty) throw const GoogleUnavailable('no suggestions');
    return places;
  }

  static PlaceSuggestion? _suggestion(Object? suggestion, Locale locale) {
    String? text(Object? node) => switch (node) {
      {'text': final String text} when text.trim().isNotEmpty => text.trim(),
      _ => null,
    };
    if (suggestion case {
      'placePrediction': {
        'placeId': final String id,
        'structuredFormat': {'mainText': final Object? main} && final format,
      },
    }) {
      final name = text(main);
      if (name == null) return null;
      final detail = text((format as Map<String, Object?>)['secondaryText']);
      return PlaceSuggestion(
        null,
        name: name,
        detail: detail,
        label: detail == null
            ? name
            : '$name${PlaceLabel.separator(locale)}$detail',
        source: PlaceSource.google,
        placeId: id,
      );
    }
    return null;
  }

  /// The point of a Place Details answer; [FormatException] when it has none.
  static MapPoint parsePoint(String text) {
    if (jsonDecode(text) case {
      'location': {
        'latitude': final num latitude,
        'longitude': final num longitude,
      },
    }) {
      return (latitude: latitude.toDouble(), longitude: longitude.toDouble());
    }
    throw const FormatException('No location');
  }

  static String _randomToken() {
    final random = Random.secure();
    return List.generate(
      32,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }
}

/// Google's place search first, and [other] (OpenStreetMap's) in the same
/// call when Google gives nothing: it is off, over its quota, slow, or has
/// nothing for the words (D-184). The person never sees which answered.
class GoogleFirstPlaceSource implements PlaceSuggestionSource {
  /// Creates the pair.
  const GoogleFirstPlaceSource(this.google, this.other);

  /// Asked first.
  final PlaceSuggestionSource google;

  /// Asked when [google] gives nothing.
  final PlaceSuggestionSource other;

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  }) async {
    try {
      return await google.suggest(
        query,
        locale: locale,
        near: near,
        cancel: cancel,
      );
    } on GoogleUnavailable {
      if (cancel?.isCompleted ?? false) rethrow;
      return other.suggest(query, locale: locale, near: near, cancel: cancel);
    }
  }

  @override
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  }) async {
    if (suggestion.source != PlaceSource.google) {
      return other.pick(suggestion, locale: locale, near: near);
    }
    try {
      return await google.pick(suggestion, locale: locale, near: near);
    } on GoogleUnavailable {
      // Google gave the words but not the point: look for them in
      // OpenStreetMap's data, and take the first it finds.
      final found = await other.suggest(
        suggestion.name ?? '',
        locale: locale,
        near: near,
      );
      for (final place in found) {
        if (place.point != null) return place;
      }
      rethrow;
    }
  }
}
