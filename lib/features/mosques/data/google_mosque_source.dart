import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../core/config/app_config.dart';
import '../../../core/maps/map_services.dart';
import '../domain/mosque.dart';
import 'mosque_source.dart' show MosqueSourceException;

/// Finds mosques on Google Maps. Used only where the app draws Google's map,
/// as Google's terms ask (D-142).
abstract interface class GoogleMosqueSource {
  /// The mosques Google Maps knows within [radius] metres of [latitude],
  /// [longitude], the nearest first and at most
  /// [PlacesMosqueSource.maxResults] of them, named in [language] where
  /// Google has the name in it. Throws [MosqueSourceException] when they
  /// cannot be had.
  Future<List<Mosque>> around(
    double latitude,
    double longitude,
    int radius, {
    required String language,
  });
}

/// Sends a POST of [body] to [uri] with [headers]; returns the status and
/// text of the answer.
typedef PlacesPost = Future<(int, String)> Function(
  Uri uri,
  Map<String, String> headers,
  String body,
);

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
  /// Creates the source; [post], [access] and [clock] for tests.
  PlacesMosqueSource({
    PlacesPost? post,
    this._access = readPlacesAccess,
    this._clock = DateTime.now,
  }) : _post = post ?? _send;

  final PlacesPost _post;
  final Future<PlacesAccess?> Function() _access;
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

  /// How long Google is waited on: the list from OpenStreetMap waits with it.
  static const Duration _wait = Duration(seconds: 10);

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
  ) async {
    final access = await _access();
    if (access == null) throw const MosqueSourceException('no Maps key');
    try {
      final (status, text) = await _post(
        Uri.parse(AppConfig.placesNearbySearch),
        {
          ...access.headers,
          'Content-Type': 'application/json; charset=utf-8',
          'X-Goog-Api-Key': access.key,
          'X-Goog-FieldMask': fieldMask,
        },
        jsonEncode({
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
      ).timeout(_wait);
      if (status != HttpStatus.ok) {
        throw MosqueSourceException('HTTP $status ${_reason(text)}');
      }
      return parse(text, language: language);
    } on IOException catch (error) {
      throw MosqueSourceException('${error.runtimeType}', offline: true);
    } on TimeoutException catch (error) {
      throw MosqueSourceException('${error.runtimeType}');
    } on FormatException catch (error) {
      throw MosqueSourceException('${error.runtimeType}');
    }
  }

  /// Why Google refused, as its error names it (`SERVICE_DISABLED`,
  /// `BILLING_DISABLED`, …), for the log.
  static String _reason(String text) {
    try {
      if (jsonDecode(text) case {'error': final Map<String, Object?> error}) {
        final details = error['details'];
        if (details is List) {
          for (final detail in details) {
            if (detail case {'reason': final String reason}) return reason;
          }
        }
        return '${error['status']}';
      }
    } on FormatException {
      // Not Google's JSON: the status says enough.
    }
    return '';
  }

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

  static Future<(int, String)> _send(
    Uri uri,
    Map<String, String> headers,
    String body,
  ) async {
    final client = HttpClient()..connectionTimeout = _wait;
    try {
      final request = await client.postUrl(uri);
      headers.forEach(request.headers.set);
      request.add(utf8.encode(body));
      final response = await request.close().timeout(_wait);
      final text = await response.transform(utf8.decoder).join().timeout(_wait);
      return (response.statusCode, text);
    } finally {
      client.close(force: true);
    }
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
