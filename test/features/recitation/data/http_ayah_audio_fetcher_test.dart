import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';

Matcher _failure(AyahAudioFailure failure) => throwsA(
  isA<AyahAudioException>().having((e) => e.failure, 'failure', failure),
);

void main() {
  late HttpServer server;
  late Uri base;
  late Completer<void> disconnected;

  setUp(() async {
    disconnected = Completer<void>();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = Uri.parse('http://127.0.0.1:${server.port}');
    server.listen((request) async {
      final response = request.response;
      switch (request.uri.path) {
        case '/ok':
          response
            ..contentLength = 4
            ..add([1, 2, 3, 4]);
          await response.close();
        case '/missing':
          response.statusCode = HttpStatus.notFound;
          await response.close();
        case '/busy':
          response.statusCode = HttpStatus.serviceUnavailable;
          await response.close();
        case '/slow':
          response.contentLength = 100000;
          // Raw socket: its end is the client hanging up.
          final socket = await response.detachSocket();
          socket.add([1, 2]);
          socket.listen(
            (_) {},
            onError: (Object _) {},
            onDone: () {
              if (!disconnected.isCompleted) disconnected.complete();
            },
          );
      }
    });
  });
  tearDown(() => server.close(force: true));

  Future<List<int>> read(AyahAudioResponse response) async => [
    for (final chunk in await response.body.toList()) ...chunk,
  ];

  test('serves the body and exposes the content length', () async {
    final response = await const HttpAyahAudioFetcher().open(
      base.resolve('/ok'),
    );
    expect(response.contentLength, 4);
    expect(await read(response), [1, 2, 3, 4]);
  });

  test('404 is notFound', () async {
    await expectLater(
      const HttpAyahAudioFetcher().open(base.resolve('/missing')),
      _failure(AyahAudioFailure.notFound),
    );
  });

  test('503 is busy', () async {
    await expectLater(
      const HttpAyahAudioFetcher().open(base.resolve('/busy')),
      _failure(AyahAudioFailure.busy),
    );
  });

  test('an unreachable host is network', () async {
    await server.close(force: true);
    await expectLater(
      const HttpAyahAudioFetcher().open(base.resolve('/ok')),
      _failure(AyahAudioFailure.network),
    );
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  });

  test('cancelling the body closes the connection', () async {
    final response = await const HttpAyahAudioFetcher().open(
      base.resolve('/slow'),
    );
    final subscription = response.body.listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await subscription.cancel().timeout(const Duration(seconds: 2));
    await disconnected.future.timeout(const Duration(seconds: 5));
  });

  test('cancelling the token closes the connection', () async {
    final token = AyahAudioToken();
    final response = await const HttpAyahAudioFetcher().open(
      base.resolve('/slow'),
      token: token,
    );
    final errored = Completer<Object>();
    response.body.listen((_) {}, onError: errored.complete);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    token.cancel();
    await errored.future.timeout(const Duration(seconds: 5));
  });
}
