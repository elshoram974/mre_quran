import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/network/network_status.dart';

void main() {
  test('a server that answers at all is there; a closed port is not', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      request.response.statusCode = HttpStatus.notFound;
      request.response.close();
    });
    final url = Uri.parse('http://127.0.0.1:${server.port}/pages.zip');
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final answers = container.read(serverAnswersProvider);
    expect(await answers(url), isTrue);
    await server.close(force: true);
    expect(await answers(url), isFalse);
  });
}
