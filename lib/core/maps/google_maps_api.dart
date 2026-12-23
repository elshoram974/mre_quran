import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../diagnostics/app_logger.dart';
import 'map_services.dart';

/// The Google services the app asks. Each is paused on its own: the owner may
/// enable one and not the other, and a refusal of one must not stop the other.
enum GoogleService {
  /// Places API (New): Nearby Search, Autocomplete and a picked place's point.
  places('Places'),

  /// Places API (New) Place Details of an opened mosque: dearer, with a quota
  /// of its own, which must not stop the searches.
  placeDetails('Place Details'),

  /// Geocoding API: a point's name.
  geocoding('Geocoding');

  const GoogleService(this.label);

  /// What the log calls it.
  final String label;
}

/// Google gave no answer worth using, for the reason [reason]: the caller goes
/// to OpenStreetMap in the same call. [reason] holds no key, name or place.
class GoogleUnavailable implements Exception {
  /// Creates the exception.
  const GoogleUnavailable(this.reason);

  /// Why, in a few words, for the log.
  final String reason;

  @override
  String toString() => 'GoogleUnavailable($reason)';
}

/// Sends [method] to [uri] with [headers] and [body]; returns the status and
/// text of the answer. The request is dropped when [abort] completes.
typedef GoogleHttp = Future<(int, String)> Function(
  String method,
  Uri uri,
  Map<String, String> headers,
  String? body,
  Future<void> abort,
);

/// The one door to Google's web services (D-184): the Places API (New) and
/// the Geocoding API. Every caller gets the same rules:
///
/// - never on a phone without Google Play services (the map there is
///   OpenStreetMap's, and Google's terms forbid its content on another map);
/// - never without the app's Maps key;
/// - at most [timeout] of waiting, so OpenStreetMap's answer is not kept long;
/// - a refusal that will repeat (no key, 401, 403, 429 or an invalid key)
///   pauses that service for [hardPause], and [softLimit] failures in a row
///   (a 5xx, a timeout, an answer that is not understood) for [softPause],
///   so a service that is off costs no waiting on each request. One line is
///   logged when a pause starts, and none while it lasts.
///
/// A caller catches [GoogleUnavailable] and asks OpenStreetMap, which is how
/// Google comes first and OpenStreetMap answers in the same call.
class GoogleMapsApi {
  /// Creates the door; every argument is for tests.
  GoogleMapsApi({
    GoogleHttp? http,
    Future<PlacesAccess?> Function()? access,
    Future<bool> Function()? available,
    DateTime Function()? clock,
    this._timeout = GoogleMapsApi.timeout,
  }) : _http = http ?? _send,
       _access = access ?? readPlacesAccess,
       _available = available ?? detectGoogleServices,
       _clock = clock ?? DateTime.now;

  final Duration _timeout;
  final GoogleHttp _http;
  final Future<PlacesAccess?> Function() _access;
  final Future<bool> Function() _available;
  final DateTime Function() _clock;

  final Map<GoogleService, _Pause> _pauses = {
    for (final service in GoogleService.values) service: _Pause(),
  };

  /// How long Google is waited on.
  static const Duration timeout = Duration(seconds: 4);

  /// How long a service is left alone after a refusal that will repeat.
  static const Duration hardPause = Duration(minutes: 30);

  /// How long a service is left alone after [softLimit] failures in a row.
  static const Duration softPause = Duration(minutes: 2);

  /// How many failures in a row, of the kind that may pass, pause a service.
  static const int softLimit = 3;

  /// Whether [service] is paused now. The phone's clock may be set back
  /// (D-159): a pause that would then last longer than the longest is over.
  bool paused(GoogleService service) {
    final until = _pauses[service]!.until;
    if (until == null) return false;
    final left = until.difference(_clock());
    return left > Duration.zero && left <= hardPause;
  }

  /// Asks Google's [service] with [method] at [uri], and returns what [parse]
  /// makes of its answer.
  ///
  /// Throws [GoogleUnavailable] when Google cannot be used or gives nothing
  /// usable; [parse] throws it to say an answer holds nothing (which does not
  /// count against the service). Completing [cancel] drops the request, which
  /// is no failure of Google's.
  Future<T> ask<T>(
    GoogleService service, {
    required String method,
    required Uri uri,
    required T Function(String text) parse,
    Map<String, String> headers = const {},
    String? body,
    Future<void>? cancel,
  }) async {
    if (!await _available()) {
      throw const GoogleUnavailable('no Google services');
    }
    if (paused(service)) throw const GoogleUnavailable('paused');
    final access = await _access();
    if (access == null) {
      _fail(service, 'no Maps key', hard: true);
      throw const GoogleUnavailable('no Maps key');
    }
    var cancelled = false;
    final stop = Completer<void>();
    unawaited(
      cancel?.then((_) {
        cancelled = true;
        if (!stop.isCompleted) stop.complete();
      }),
    );
    final String text;
    try {
      final (status, answer) = await _http(
        method,
        uri,
        {...access.headers, ...headers, 'X-Goog-Api-Key': access.key},
        body,
        stop.future,
      ).timeout(_timeout);
      if (status != HttpStatus.ok) {
        final why = 'HTTP $status ${_reason(answer)}'.trim();
        final hard =
            status == HttpStatus.unauthorized ||
            status == HttpStatus.forbidden ||
            status == HttpStatus.tooManyRequests ||
            (status == HttpStatus.badRequest &&
                _reason(answer).startsWith('API_KEY'));
        _fail(service, why, hard: hard);
        throw GoogleUnavailable(why);
      }
      text = answer;
    } on GoogleUnavailable {
      rethrow;
    } on Object catch (error) {
      if (cancelled) throw const GoogleUnavailable('cancelled');
      final why = error is TimeoutException
          ? 'timeout'
          : '${error.runtimeType}';
      _fail(service, why, hard: false);
      throw GoogleUnavailable(why);
    } finally {
      // A request that outlived its wait is dropped, not left to run.
      if (!stop.isCompleted) stop.complete();
    }
    try {
      final value = parse(text);
      _pauses[service]!.passed();
      return value;
    } on GoogleUnavailable {
      // An answer that holds nothing is still an answer: Google works.
      _pauses[service]!.passed();
      rethrow;
    } on Object {
      _fail(service, 'answer not understood', hard: false);
      throw const GoogleUnavailable('answer not understood');
    }
  }

  void _fail(GoogleService service, String why, {required bool hard}) {
    final pause = _pauses[service]!;
    if (!hard && ++pause.failures < softLimit) return;
    pause
      ..failures = 0
      ..until = _clock().add(hard ? hardPause : softPause);
    AppLogger.debug(
      'Google ${service.label} paused for '
      '${(hard ? hardPause : softPause).inMinutes} min: $why',
    );
  }

  /// Why Google refused, as its error names it (`ACCESS_DENIED`,
  /// `RESOURCE_EXHAUSTED`, `API_KEY_INVALID`, …), for the log; empty when the
  /// answer is not Google's error.
  static String _reason(String text) {
    try {
      if (jsonDecode(text) case {'error': final Map<String, Object?> error}) {
        final details = error['details'];
        if (details is List) {
          for (final detail in details) {
            if (detail case {'reason': final String reason}) return reason;
          }
        }
        return '${error['status'] ?? ''}';
      }
    } on FormatException {
      // Not Google's JSON: the status says enough.
    }
    return '';
  }

  static Future<(int, String)> _send(
    String method,
    Uri uri,
    Map<String, String> headers,
    String? body,
    Future<void> abort,
  ) async {
    final client = HttpClient()..connectionTimeout = timeout;
    var finished = false;
    try {
      final request = await client.openUrl(method, uri);
      unawaited(
        abort.then((_) {
          if (!finished) request.abort();
        }),
      );
      headers.forEach(request.headers.set);
      if (body != null) request.add(utf8.encode(body));
      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      return (response.statusCode, text);
    } finally {
      finished = true;
      client.close(force: true);
    }
  }
}

/// What is known of one service's health.
class _Pause {
  /// When the pause ends; null when there is none.
  DateTime? until;

  /// Failures in a row that may pass.
  int failures = 0;

  void passed() {
    failures = 0;
    until = null;
  }
}

/// The door to Google, shared by the mosques, the place search and the
/// naming of a point, so a pause of a service is felt by all of them. Tests
/// override it.
final googleMapsApiProvider = Provider<GoogleMapsApi>(
  (ref) => GoogleMapsApi(
    available: () => ref.read(googleMapsAvailableProvider.future),
  ),
);
