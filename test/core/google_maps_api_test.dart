import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/crash/crash_reporter.dart';
import 'package:mre_quran/core/diagnostics/app_logger.dart';
import 'package:mre_quran/core/maps/google_maps_api.dart';

import '../helpers/fake_google.dart';

void main() {
  late List<String> logged;

  setUp(() {
    logged = [];
    AppLogger.attach(_Reporter(logged));
  });
  tearDown(AppLogger.detach);

  test('sends the key and the app\'s identity in headers, never in the '
      'address', () async {
    final google = FakeGoogle();
    expect(await google.ask(), '{"ok":true}');
    final request = google.requests.single;
    expect(request.headers['X-Goog-Api-Key'], 'test-key');
    expect(request.headers['X-Android-Package'], 'test.package');
    expect(request.uri.toString(), isNot(contains('test-key')));
  });

  group('each way Google can fail ends in GoogleUnavailable', () {
    final cases = <String, void Function(FakeGoogle)>{
      'the key is refused (403, the API is not enabled)': (g) => g
        ..status = 403
        ..body = googleError(403, 'PERMISSION_DENIED', 'ACCESS_DENIED'),
      'the quota is used up (429)': (g) => g
        ..status = 429
        ..body = googleError(429, 'RESOURCE_EXHAUSTED', 'RATE_LIMIT_EXCEEDED'),
      'the key is invalid (400)': (g) => g
        ..status = 400
        ..body = googleError(400, 'INVALID_ARGUMENT', 'API_KEY_INVALID'),
      'Google is down (500)': (g) => g
        ..status = 500
        ..body = '',
      'Google is down (503)': (g) => g
        ..status = 503
        ..body = '<html>unavailable</html>',
      'the phone is offline': (g) => g.failure = const SocketException('off'),
      'a certificate is refused': (g) =>
          g.failure = const HandshakeException('portal'),
    };
    for (final MapEntry(:key, :value) in cases.entries) {
      test(key, () async {
        final google = FakeGoogle();
        value(google);
        await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
        expect(google.requests, hasLength(1));
      });
    }

    test('Google is slow: it is given up on after the timeout and the '
        'request is dropped', () async {
      final google = FakeGoogle()..hangs = true;
      await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
      await Future<void>.delayed(Duration.zero);
      expect(google.dropped, isTrue);
    });

    test('an answer that is not understood', () async {
      final google = FakeGoogle();
      await expectLater(
        google.api.ask<int>(
          GoogleService.places,
          method: 'GET',
          uri: Uri.parse('https://example.test/x'),
          parse: (text) => (jsonDecode(text) as List).length,
        ),
        throwsA(isA<GoogleUnavailable>()),
      );
    });

    test('no key in the build sends nothing', () async {
      final google = FakeGoogle()..access = null;
      await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
      expect(google.requests, isEmpty);
    });
  });

  group('the pause', () {
    test('a refusal that will repeat pauses the service for half an hour, '
        'with one log line, and nothing is sent meanwhile', () async {
      final google = FakeGoogle()
        ..status = 403
        ..body = googleError(403, 'PERMISSION_DENIED', 'ACCESS_DENIED');
      await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
      expect(google.api.paused(GoogleService.places), isTrue);
      for (var i = 0; i < 5; i++) {
        await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
      }
      expect(google.requests, hasLength(1));
      expect(logged, hasLength(1));
      expect(logged.single, contains('Places paused for 30 min'));
      expect(logged.single, contains('HTTP 403 ACCESS_DENIED'));
      expect(logged.single, isNot(contains('test-key')));
    });

    test('a quota, an invalid key and no key each pause it', () async {
      for (final setup in <void Function(FakeGoogle)>[
        (g) => g
          ..status = 429
          ..body = googleError(
            429,
            'RESOURCE_EXHAUSTED',
            'RATE_LIMIT_EXCEEDED',
          ),
        (g) => g
          ..status = 400
          ..body = googleError(400, 'INVALID_ARGUMENT', 'API_KEY_INVALID'),
        (g) => g.access = null,
      ]) {
        final google = FakeGoogle();
        setup(google);
        await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
        expect(google.api.paused(GoogleService.places), isTrue);
      }
    });

    test(
      'it ends after half an hour, and one answer closes it for good',
      () async {
        final google = FakeGoogle()
          ..status = 429
          ..body = googleError(
            429,
            'RESOURCE_EXHAUSTED',
            'RATE_LIMIT_EXCEEDED',
          );
        await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
        google.now = google.now.add(const Duration(minutes: 29));
        expect(google.api.paused(GoogleService.places), isTrue);
        google
          ..now = google.now.add(const Duration(minutes: 2))
          ..status = 200
          ..body = '"fine"';
        expect(await google.ask(), '"fine"');
        expect(google.api.paused(GoogleService.places), isFalse);
        expect(await google.ask(), '"fine"');
        expect(google.requests, hasLength(3));
      },
    );

    test('it ends at once when the phone\'s clock is set back', () async {
      final google = FakeGoogle()..status = 403;
      await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
      expect(google.api.paused(GoogleService.places), isTrue);
      google.now = google.now.subtract(const Duration(days: 1));
      expect(google.api.paused(GoogleService.places), isFalse);
    });

    test('a pause of one service leaves the other asking', () async {
      final google = FakeGoogle()..status = 403;
      await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
      google
        ..status = 200
        ..body = '"geo"';
      expect(await google.ask(GoogleService.geocoding), '"geo"');
      expect(google.api.paused(GoogleService.places), isTrue);
      expect(google.api.paused(GoogleService.geocoding), isFalse);
    });

    test('three failures that may pass in a row pause it for two minutes; '
        'a good answer between them starts the count again', () async {
      final google = FakeGoogle()..status = 500;
      for (var i = 0; i < 2; i++) {
        await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
      }
      expect(google.api.paused(GoogleService.places), isFalse);
      google
        ..status = 200
        ..body = '1';
      await google.ask();
      google.status = 500;
      for (var i = 0; i < 2; i++) {
        await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
      }
      expect(google.api.paused(GoogleService.places), isFalse);
      await expectLater(google.ask(), throwsA(isA<GoogleUnavailable>()));
      expect(google.api.paused(GoogleService.places), isTrue);
      expect(logged.single, contains('paused for 2 min'));
      google.now = google.now.add(const Duration(minutes: 3));
      expect(google.api.paused(GoogleService.places), isFalse);
    });

    test(
      'an answer with nothing in it does not count against Google',
      () async {
        final google = FakeGoogle();
        for (var i = 0; i < 5; i++) {
          await expectLater(
            google.api.ask<String>(
              GoogleService.places,
              method: 'GET',
              uri: Uri.parse('https://example.test/x'),
              parse: (_) => throw const GoogleUnavailable('nothing'),
            ),
            throwsA(isA<GoogleUnavailable>()),
          );
        }
        expect(google.api.paused(GoogleService.places), isFalse);
        expect(logged, isEmpty);
      },
    );

    test('a request that is dropped is no failure of Google\'s', () async {
      final google = FakeGoogle()..hangs = true;
      final cancel = Completer<void>();
      final asked = google.ask(GoogleService.places, cancel.future);
      await Future<void>.delayed(Duration.zero);
      cancel.complete();
      await expectLater(asked, throwsA(isA<GoogleUnavailable>()));
      expect(google.dropped, isTrue);
      expect(google.api.paused(GoogleService.places), isFalse);
      expect(logged, isEmpty);
    });
  });

  test('a phone without Google Play services never asks Google, and says '
      'nothing', () async {
    final google = FakeGoogle()..gms = false;
    for (final service in GoogleService.values) {
      await expectLater(google.ask(service), throwsA(isA<GoogleUnavailable>()));
    }
    expect(google.requests, isEmpty);
    expect(logged, isEmpty);
  });
}

/// Keeps what is logged, as a crash report would carry it.
class _Reporter implements CrashReporter {
  _Reporter(this.lines);

  final List<String> lines;

  @override
  Future<void> log(String message) async => lines.add(message);

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {}

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) async {}

  @override
  Future<void> setCollectionEnabled(bool enabled) async {}
}
