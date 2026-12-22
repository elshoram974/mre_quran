import 'dart:async';
import 'dart:convert';

import '../../../core/config/app_config.dart';
import '../../../core/maps/google_maps_api.dart';
import '../domain/mosque.dart';

/// Finds mosques on Google Maps. Used only where the app draws Google's map,
/// as Google's terms ask (D-142).
abstract interface class GoogleMosqueSource {
  /// The mosques Google Maps knows within [radius] metres of [latitude],
  /// [longitude], the nearest first and at most
  /// [PlacesMosqueSource.maxResults] of them, named in [language] where
  /// Google has the name in it. Throws [GoogleUnavailable] when they cannot
  /// be had (Google is off, over its quota, slow, or gave nothing usable).
  Future<List<Mosque>> around(
    double latitude,
    double longitude,
    int radius, {
    required String language,
  });
}

/// [GoogleMosqueSource] over the Places API (New) Nearby Search.
///
/// Each request is billed, at the Nearby Search Pro price (the lowest Nearby
/// Search has: [fieldMask] asks for nothing dearer). So an answer is kept, in
/// memory only and for [keep], and serves the searches made within
/// [reuseMetres] of it.
///
/// What is sent: the place searched around (rounded by the caller), the
/// radius, the app's language, and the app's Maps key and identity.
class PlacesMosqueSource implements GoogleMosqueSource {
  /// Creates the source over [api], the one door to Google that every
  /// service shares; [clock] for tests.
  PlacesMosqueSource(this._api, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final GoogleMapsApi _api;
  final DateTime Function() _clock;

  /// The answers kept, the newest last.
  final List<_Answer> _answers = [];

  /// The most places one Nearby Search gives.
  static const int maxResults = 20;

  /// How far a search may be from an earlier one and take its answer.
  static const double reuseMetres = 150;

  /// How long an answer is used.
  static const Duration keep = Duration(hours: 1);

  /// How many answers are held at once.
  static const int _held = 8;

  /// The fields asked for, which set the price of a request.
  static const String fieldMask =
      'places.id,places.displayName,places.location,'
      'places.shortFormattedAddress,places.attributions';

  @override
  Future<List<Mosque>> around(
    double latitude,
    double longitude,
    int radius, {
    required String language,
  }) async {
    final now = _clock();
    _answers.removeWhere((answer) => now.difference(answer.at).abs() >= keep);
    for (final answer in _answers.reversed.toList()) {
      if (answer.language != language ||
          Geo.metresBetween(
                latitude,
                longitude,
                answer.latitude,
                answer.longitude,
              ) >
              reuseMetres) {
        continue;
      }
      final mosques = await answer.mosques;
      // A full answer holds the nearest there are: a wider circle would give
      // the same ones.
      if (radius <= answer.radius || mosques.length >= maxResults) {
        return mosques;
      }
    }
    final answer = _Answer(
      latitude: latitude,
      longitude: longitude,
      radius: radius,
      language: language,
      at: now,
      mosques: _ask(latitude, longitude, radius, language),
    );
    _answers.add(answer);
    if (_answers.length > _held) _answers.removeAt(0);
    try {
      return await answer.mosques;
    } on Object {
      // A failure is not an answer: the next search asks again.
      _answers.remove(answer);
      rethrow;
    }
  }

  Future<List<Mosque>> _ask(
    double latitude,
    double longitude,
    int radius,
    String language,
  ) => _api.ask(
    GoogleService.places,
    method: 'POST',
    uri: Uri.parse(AppConfig.placesNearbySearch),
    headers: const {
      'Content-Type': 'application/json; charset=utf-8',
      'X-Goog-FieldMask': fieldMask,
    },
    body: jsonEncode({
      'includedTypes': ['mosque'],
      'maxResultCount': maxResults,
      'rankPreference': 'DISTANCE',
      'languageCode': language,
      'locationRestriction': {
        'circle': {
          'center': {'latitude': latitude, 'longitude': longitude},
          'radius': radius,
        },
      },
    }),
    parse: (text) => parse(text, language: language),
  );

  /// Reads the mosques out of a Nearby Search answer, which holds no `places`
  /// when there are none. A place with no id or point is left out.
  static List<Mosque> parse(String text, {required String language}) {
    final json = jsonDecode(text);
    if (json is! Map<String, Object?>) {
      throw const FormatException('Not a Places answer');
    }
    final places = json['places'];
    if (places is! List) return const [];
    return [
      for (final place in places)
        if (place is Map<String, Object?>) ?_mosque(place, language),
    ];
  }

  static Mosque? _mosque(Map<String, Object?> place, String language) {
    if (place case {
      'id': final String id,
      'location': {
        'latitude': final num latitude,
        'longitude': final num longitude,
      },
    }) {
      final name = switch (place['displayName']) {
        {'text': final String text} => text.trim(),
        _ => '',
      };
      final address = place['shortFormattedAddress'];
      final attributions = place['attributions'];
      return Mosque(
        id: 'google/$id',
        placeId: id,
        latitude: latitude.toDouble(),
        longitude: longitude.toDouble(),
        names: name.isEmpty ? const {} : {language: name, '': name},
        address: address is String && address.isNotEmpty ? address : null,
        attributions: [
          if (attributions is List)
            for (final source in attributions)
              if (source case {'provider': final String provider})
                (
                  provider: provider,
                  uri: switch (source) {
                    {'providerUri': final String uri} => Uri.tryParse(uri),
                    _ => null,
                  },
                ),
        ],
      );
    }
    return null;
  }
}

/// What Google answered, or will, to one search.
class _Answer {
  _Answer({
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.language,
    required this.at,
    required this.mosques,
  });

  final double latitude;
  final double longitude;
  final int radius;
  final String language;
  final DateTime at;
  final Future<List<Mosque>> mosques;
}
