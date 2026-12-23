import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../config/app_config.dart';

/// Talks to OpenStreetMap's free services (Nominatim, Overpass, the notes
/// API) and to Photon over their data as their rules ask: the app named in every request, and no more
/// than one Nominatim search a second (D-112, D-113).
class OsmHttp {
  /// Creates the client; [client] for tests.
  OsmHttp({HttpClient? client})
    : _client =
          client ??
          (HttpClient()
            ..connectionTimeout = const Duration(seconds: 10)
            ..userAgent = '${AppConfig.name} (${AppConfig.androidPackage})');

  final HttpClient _client;

  /// How long a server is waited on, for each step of an answer.
  static const Duration _wait = Duration(seconds: 30);

  /// Nominatim asks for no more than one search a second from an app.
  static const Duration _spacing = Duration(seconds: 1);

  /// When Nominatim was last asked.
  static DateTime? _lastAsked;

  /// Waits until Nominatim may be asked again. Callers waiting together are
  /// let through one a second. False when [unwanted] says so, which leaves
  /// the turn to the next.
  static Future<bool> spaceNominatim({bool Function()? unwanted}) async {
    while (true) {
      if (unwanted?.call() ?? false) return false;
      final last = _lastAsked;
      if (last == null) break;
      // Either way round: the phone's clock may have been set back.
      final since = DateTime.now().difference(last).abs();
      if (since >= _spacing) break;
      await Future<void>.delayed(_spacing - since);
    }
    _lastAsked = DateTime.now();
    return true;
  }

  /// Sends [method] to [uri], with [body] of [type] when given; returns the
  /// status and the text of the answer. Throws what `dart:io` throws when no
  /// answer comes. The request is dropped when [abort] completes before the
  /// answer starts.
  Future<(int, String)> send(
    String method,
    Uri uri, {
    String? body,
    ContentType? type,
    Future<void>? abort,
  }) async {
    final request = await _client.openUrl(method, uri).timeout(_wait);
    if (abort != null) unawaited(abort.then((_) => request.abort()));
    try {
      if (type != null) request.headers.contentType = type;
      if (body != null) request.write(body);
      final response = await request.close().timeout(_wait);
      final text = await response.transform(utf8.decoder).join().timeout(_wait);
      return (response.statusCode, text);
    } on Object {
      request.abort();
      rethrow;
    }
  }
}
