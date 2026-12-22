import 'dart:async';
import 'dart:convert';

import 'package:mre_quran/core/maps/google_maps_api.dart';
import 'package:mre_quran/core/maps/map_services.dart';

/// Google's web services as a test sees them.
class FakeGoogle {
  final requests = <({String method, Uri uri, Map<String, String> headers})>[];

  /// The body of each request, in order ('' for a GET).
  final bodies = <String>[];
  int status = 200;
  String body = '{"ok":true}';
  Object? failure;

  /// When set, the request hangs until it is dropped.
  bool hangs = false;
  bool dropped = false;
  bool gms = true;
  DateTime now = DateTime(2026, 12, 21, 9);
  PlacesAccess? access = (
    key: 'test-key',
    headers: {'X-Android-Package': 'test.package'},
  );

  late final GoogleMapsApi api = GoogleMapsApi(
    http: (method, uri, headers, sent, abort) async {
      requests.add((method: method, uri: uri, headers: headers));
      bodies.add(sent ?? '');
      if (hangs) {
        unawaited(abort.then((_) => dropped = true));
        await Completer<void>().future;
      }
      if (failure case final failure?) throw failure;
      return (status, body);
    },
    access: () async => access,
    available: () async => gms,
    clock: () => now,
    timeout: const Duration(milliseconds: 40),
  );

  /// One request to [service], returning its text.
  Future<String> ask([
    GoogleService service = GoogleService.places,
    Future<void>? cancel,
  ]) => api.ask(
    service,
    method: 'GET',
    uri: Uri.parse('https://example.test/x'),
    parse: (text) => text,
    cancel: cancel,
  );
}

String googleError(int code, String status, String reason) => jsonEncode({
  'error': {
    'code': code,
    'status': status,
    'details': [
      {'reason': reason},
    ],
  },
});
