import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhan/data/voice_store.dart';
import 'package:path/path.dart' as p;

import '../../helpers/adhan_fixtures.dart';

/// Answers each address with the stream its [answers] entry makes; the
/// rest with [kVoiceBytes]. Notes each stream that was cancelled.
class _ScriptedFetcher implements VoiceFetcher {
  _ScriptedFetcher(this.answers);

  final Map<String, Stream<List<int>> Function()> answers;
  final List<String> cancelled = [];

  @override
  Future<bool> reachable(Uri url) async => true;

  @override
  Stream<List<int>> open(Uri url) {
    final make = answers[url.toString()];
    if (make == null) return Stream.value(kVoiceBytes);
    late final StreamController<List<int>> controller;
    controller = StreamController<List<int>>(
      onListen: () => make().listen(
        controller.add,
        onError: controller.addError,
        onDone: controller.close,
      ),
      onCancel: () => cancelled.add(url.toString()),
    );
    return controller.stream;
  }
}

/// A connection that sends half the file and then nothing.
Stream<List<int>> _stalled() async* {
  yield kVoiceBytes.sublist(0, 4);
  await Completer<void>().future;
}

const _primary = 'https://example.test/global/with_fallback.m4a';

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('voice_store'));
  tearDown(() => folder.deleteSync(recursive: true));

  FileVoiceStore store(VoiceFetcher fetcher) =>
      FileVoiceStore(fetcher: fetcher, directory: () async => folder);

  test('keeps a file whose SHA-256 matches, and says how far it got', () async {
    final progress = <double>[];
    final target = store(FakeVoiceFetcher());
    await target.download(kMadinahVoice, onProgress: progress.add);

    final file = await target.fileOf(kMadinahVoice);
    expect(file, isNotNull);
    expect(await file!.readAsBytes(), kVoiceBytes);
    expect(progress.last, greaterThan(0));
    expect(
      await target.downloaded([kDefaultVoice, kMadinahVoice, kMakkahVoice]),
      {'default', 'madinah'},
    );
    expect(folder.listSync().whereType<File>().map((f) => f.path), [
      p.join(folder.path, 'madinah.ogg'),
    ]);
  });

  test(
    'refuses a file that is not the one described, and keeps nothing',
    () async {
      final target = store(FakeVoiceFetcher(bytes: [9, 9, 9, 9]));
      await expectLater(
        target.download(kMadinahVoice),
        throwsA(
          isA<VoiceDownloadException>().having(
            (e) => e.failure,
            'failure',
            VoiceDownloadFailure.integrity,
          ),
        ),
      );
      expect(await target.fileOf(kMadinahVoice), isNull);
      expect(folder.listSync(), isEmpty);
    },
  );

  test('a superseded cached recording needs the edited download', () async {
    final target = store(FakeVoiceFetcher());
    await target.download(kMadinahVoice);
    final old = (await target.fileOf(kMadinahVoice))!;
    await old.writeAsBytes([1], mode: FileMode.append);
    expect(await target.fileOf(kMadinahVoice), isNull);
    await target.download(kMadinahVoice);
    expect(await target.fileOf(kMadinahVoice), isNotNull);
  });

  test('a failed connection leaves nothing behind', () async {
    final target = store(FakeVoiceFetcher(fail: true));
    await expectLater(
      target.download(kMadinahVoice),
      throwsA(isA<VoiceDownloadException>()),
    );
    expect(folder.listSync(), isEmpty);
  });

  test('cancelling stops the download and keeps nothing', () async {
    final token = VoiceDownloadToken()..cancel();
    final target = store(FakeVoiceFetcher());
    await expectLater(
      target.download(kMadinahVoice, token: token),
      throwsA(
        isA<VoiceDownloadException>().having(
          (e) => e.failure,
          'failure',
          VoiceDownloadFailure.cancelled,
        ),
      ),
    );
    expect(folder.listSync(), isEmpty);
  });

  test('deleting removes the file; the bundled voice has none', () async {
    final target = store(FakeVoiceFetcher());
    await target.download(kMadinahVoice);
    await target.delete(kMadinahVoice);
    expect(await target.fileOf(kMadinahVoice), isNull);
    expect(await target.fileOf(kDefaultVoice), isNull);
    await target.delete(kDefaultVoice); // nothing to remove, and no error
  });

  test('the bundled voice is never fetched', () async {
    final fetcher = FakeVoiceFetcher();
    await store(fetcher).download(kDefaultVoice);
    expect(fetcher.opened, isEmpty);
  });

  test('downloads from the app\'s own copy first', () async {
    final fetcher = FakeVoiceFetcher();
    final target = store(fetcher);
    await target.download(kFallbackVoice);
    expect(fetcher.opened.map((uri) => uri.path), [
      '/global/with_fallback.m4a',
    ]);
    expect((await target.fileOf(kFallbackVoice))!.path, endsWith('.m4a'));
  });

  test('falls back to the original when the copy cannot be had', () async {
    final fetcher = FakeVoiceFetcher(
      missing: {'https://example.test/global/with_fallback.m4a'},
    );
    final target = store(fetcher);
    await target.download(kFallbackVoice);
    expect(fetcher.opened.map((uri) => uri.path), [
      '/global/with_fallback.m4a',
      '/original/with_fallback.mp3',
    ]);
    final file = await target.fileOf(kFallbackVoice);
    expect(file!.path, endsWith('with_fallback.mp3'));
    expect(await target.downloaded([kFallbackVoice]), {'with_fallback'});
    await target.delete(kFallbackVoice);
    expect(await target.fileOf(kFallbackVoice), isNull);
  });

  test('when every file fails, says why the last one did', () async {
    final target = store(FakeVoiceFetcher(fail: true));
    await expectLater(
      target.download(kFallbackVoice),
      throwsA(
        isA<VoiceDownloadException>().having(
          (error) => error.failure,
          'failure',
          VoiceDownloadFailure.network,
        ),
      ),
    );
    expect(folder.listSync(), isEmpty);
  });

  group('a connection that does not end', () {
    FileVoiceStore quick(VoiceFetcher fetcher) => FileVoiceStore(
      fetcher: fetcher,
      directory: () async => folder,
      idleTimeout: const Duration(milliseconds: 50),
    );

    test('a stalled one is given up, and the backup is tried', () async {
      final fetcher = _ScriptedFetcher({_primary: _stalled});
      final target = quick(fetcher);
      await target.download(kFallbackVoice);
      expect(fetcher.cancelled, contains(_primary));
      expect(
        (await target.fileOf(kFallbackVoice))!.path,
        endsWith('with_fallback.mp3'),
      );
    });

    test('a stalled one with no backup says the network failed', () async {
      final target = quick(
        _ScriptedFetcher({'https://example.test/madinah.ogg': _stalled}),
      );
      await expectLater(
        target.download(kMadinahVoice),
        throwsA(
          isA<VoiceDownloadException>().having(
            (error) => error.failure,
            'failure',
            VoiceDownloadFailure.network,
          ),
        ),
      );
      expect(folder.listSync(), isEmpty);
    });

    test('cancel stops it at once and closes the connection', () async {
      final fetcher = _ScriptedFetcher({
        'https://example.test/madinah.ogg': _stalled,
      });
      // Long enough that only the cancel can end it.
      final target = FileVoiceStore(
        fetcher: fetcher,
        directory: () async => folder,
        idleTimeout: const Duration(minutes: 5),
      );
      final token = VoiceDownloadToken();
      final progress = <double>[];
      final download = target.download(
        kMadinahVoice,
        token: token,
        onProgress: progress.add,
      );
      await pumpEventQueue();
      expect(progress, [0.5]);
      token.cancel();
      await expectLater(
        download.timeout(const Duration(seconds: 1)),
        throwsA(
          isA<VoiceDownloadException>().having(
            (error) => error.failure,
            'failure',
            VoiceDownloadFailure.cancelled,
          ),
        ),
      );
      await pumpEventQueue();
      expect(fetcher.cancelled, ['https://example.test/madinah.ogg']);
      expect(folder.listSync(), isEmpty);
    });

    test('a broken TLS handshake counts as the network, and the backup is '
        'tried', () async {
      final fetcher = _ScriptedFetcher({
        _primary: () => Stream.error(const HandshakeException('bad')),
      });
      final target = quick(fetcher);
      await target.download(kFallbackVoice);
      expect(await target.fileOf(kFallbackVoice), isNotNull);
    });
  });

  group('over HTTP', () {
    late HttpServer server;
    final hung = <HttpRequest>[];
    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        switch (request.uri.path) {
          case '/busy':
            request.response
              ..statusCode = HttpStatus.serviceUnavailable
              ..close();
          case '/file':
            request.response
              ..add(kVoiceBytes)
              ..close();
          default:
            // Never answers.
            hung.add(request);
        }
      });
    });
    tearDown(() async {
      hung.clear();
      await server.close(force: true);
    });

    Uri at(String path) => Uri.parse('http://127.0.0.1:${server.port}$path');

    test('a file comes through whole', () async {
      final bytes = await const HttpVoiceFetcher()
          .open(at('/file'))
          .expand((chunk) => chunk)
          .toList();
      expect(bytes, kVoiceBytes);
    });

    test('a busy server says so', () async {
      await expectLater(
        const HttpVoiceFetcher().open(at('/busy')).drain<void>(),
        throwsA(
          isA<VoiceDownloadException>().having(
            (error) => error.failure,
            'failure',
            VoiceDownloadFailure.busy,
          ),
        ),
      );
    });

    test('cancelling while the server has not answered ends at once', () async {
      final subscription = const HttpVoiceFetcher()
          .open(at('/hang'))
          .listen((_) {});
      while (hung.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      // Ends at once: the client is closed, not left waiting for an answer.
      await subscription.cancel().timeout(const Duration(seconds: 2));
    });
  });
}
