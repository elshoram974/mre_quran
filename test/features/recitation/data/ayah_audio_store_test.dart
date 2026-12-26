import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_store.dart';
import 'package:mre_quran/features/recitation/domain/ayah_clip.dart';

/// Answers each address with the stream its [answers] entry makes, or with
/// [bytes]. Counts the requests and notes each stream that was cancelled.
class _FakeFetcher implements AyahAudioFetcher {
  _FakeFetcher({this.answers = const {}});

  static const List<int> bytes = [1, 2, 3, 4];
  final Map<String, AyahAudioResponse Function()> answers;
  final List<String> opened = [];
  final List<String> cancelled = [];
  final List<AyahAudioToken?> tokens = [];

  /// Holds the answer back until completed, when set.
  Completer<void>? gate;

  @override
  Future<AyahAudioResponse> open(Uri url, {AyahAudioToken? token}) async {
    opened.add(url.toString());
    tokens.add(token);
    await gate?.future;
    final make = answers[url.toString()];
    if (make == null) {
      return AyahAudioResponse(
        contentLength: bytes.length,
        body: Stream.value(bytes),
      );
    }
    final response = make();
    late final StreamController<List<int>> controller;
    controller = StreamController<List<int>>(
      onListen: () => response.body.listen(
        controller.add,
        onError: controller.addError,
        onDone: controller.close,
      ),
      onCancel: () => cancelled.add(url.toString()),
    );
    return AyahAudioResponse(
      contentLength: response.contentLength,
      body: controller.stream,
    );
  }
}

/// A connection that sends two bytes and then nothing.
AyahAudioResponse _stalled() => AyahAudioResponse(
  contentLength: 4,
  body: () async* {
    yield [1, 2];
    await Completer<void>().future;
  }(),
);

final Uri _url = Uri.parse('https://example.test/001001.mp3');

Matcher _failure(AyahAudioFailure failure) => throwsA(
  isA<AyahAudioException>().having((e) => e.failure, 'failure', failure),
);

/// The ayah numbers (0 to 9) of [surah] saved for [reciter], by file.
Future<Set<int>> _saved(
  AyahAudioStore store,
  String reciter,
  int surah,
) async => {
  for (var a = 0; a < 10; a++)
    if (await store.fileOf(reciter, surah, a) != null) a,
};

void main() {
  late Directory folder;
  late DateTime now;
  setUp(() {
    folder = Directory.systemTemp.createTempSync('ayah_audio_store');
    now = DateTime(2026, 1, 1, 12);
  });
  tearDown(() {
    if (folder.existsSync()) folder.deleteSync(recursive: true);
  });

  FileAyahAudioStore store(
    AyahAudioFetcher fetcher, {
    Duration idle = const Duration(seconds: 20),
  }) => FileAyahAudioStore(
    fetcher: fetcher,
    directory: () async => folder,
    clock: () => now,
    idleTimeout: idle,
  );

  /// Waits until [fetcher] has been asked. The folder and the partial file
  /// are made on the disk first, which a busy machine takes longer over than
  /// turns of the event queue do.
  Future<void> asked(_FakeFetcher fetcher) async {
    for (var waited = 0; waited < 2000 && fetcher.opened.isEmpty; waited++) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    await pumpEventQueue();
  }

  /// Saves one ayah of [bytes] bytes and stamps it as used [age] ago.
  Future<void> put(
    FileAyahAudioStore target,
    String reciter,
    int surah,
    int ayah, {
    int bytes = 4,
    Duration age = Duration.zero,
  }) async {
    await target.save(reciter, surah, ayah, _url);
    final file = File(
      '${folder.path}/$reciter/'
      '${'$surah'.padLeft(3, '0')}${'$ayah'.padLeft(3, '0')}.mp3',
    );
    await file.writeAsBytes(List.filled(bytes, 7));
    await file.setLastModified(now.subtract(age));
  }

  test('tidying while the first download waits leaves its folder', () async {
    final fetcher = _FakeFetcher()..gate = Completer<void>();
    final target = store(fetcher);
    // The first ayah of a reciter: the folder holds nothing else yet.
    final saving = target.save('husary', 1, 1, _url);
    await asked(fetcher);
    // What the storage cap does when a recitation starts.
    await target.trim(1 << 30);
    fetcher.gate!.complete();
    expect((await saving).existsSync(), isTrue);
  });

  test('saves under reciter/SSSAAA.mp3 and finds it again', () async {
    final progress = <double>[];
    final target = store(_FakeFetcher());
    expect(await target.fileOf('r1', 2, 255), isNull);
    final file = await target.save(
      'r1',
      2,
      255,
      _url,
      onProgress: progress.add,
    );
    expect(file.path, '${folder.path}/r1/002255.mp3');
    expect(await file.readAsBytes(), [1, 2, 3, 4]);
    expect(progress.last, 1);
    expect((await target.fileOf('r1', 2, 255))!.path, file.path);
    expect(Directory('${folder.path}/r1').listSync(), hasLength(1));
  });

  test('a saved ayah is not fetched again', () async {
    final fetcher = _FakeFetcher();
    final target = store(fetcher);
    await target.save('r1', 1, 1, _url);
    await target.save('r1', 1, 1, _url);
    expect(fetcher.opened, hasLength(1));
  });

  test('a short file fails as integrity and leaves nothing', () async {
    final target = store(
      _FakeFetcher(
        answers: {
          _url.toString(): () =>
              AyahAudioResponse(contentLength: 9, body: Stream.value([1, 2])),
        },
      ),
    );
    await expectLater(
      target.save('r1', 1, 1, _url),
      _failure(AyahAudioFailure.integrity),
    );
    expect(await target.fileOf('r1', 1, 1), isNull);
    expect(Directory('${folder.path}/r1').listSync(), isEmpty);
  });

  test('an unknown length is accepted', () async {
    final target = store(
      _FakeFetcher(
        answers: {
          _url.toString(): () => AyahAudioResponse(body: Stream.value([1, 2])),
        },
      ),
    );
    expect(await target.save('r1', 1, 1, _url), isA<File>());
  });

  test('a failing connection leaves nothing', () async {
    final target = store(
      _FakeFetcher(
        answers: {
          _url.toString(): () => AyahAudioResponse(
            body: Stream.error(const AyahAudioException(AyahAudioFailure.busy)),
          ),
        },
      ),
    );
    await expectLater(
      target.save('r1', 1, 1, _url),
      _failure(AyahAudioFailure.busy),
    );
    expect(Directory('${folder.path}/r1').listSync(), isEmpty);
  });

  test('cancelling before the answer leaves nothing', () async {
    final token = AyahAudioToken()..cancel();
    final target = store(_FakeFetcher());
    await expectLater(
      target.save('r1', 1, 1, _url, token: token),
      _failure(AyahAudioFailure.cancelled),
    );
    expect(Directory('${folder.path}/r1').existsSync(), isFalse);
  });

  test('cancelling mid-way stops at once and closes the connection', () async {
    final fetcher = _FakeFetcher(answers: {_url.toString(): _stalled});
    final target = store(fetcher, idle: const Duration(minutes: 5));
    final token = AyahAudioToken();
    final save = target.save('r1', 1, 1, _url, token: token);
    await asked(fetcher);
    token.cancel();
    await expectLater(
      save.timeout(const Duration(seconds: 1)),
      _failure(AyahAudioFailure.cancelled),
    );
    await pumpEventQueue();
    expect(fetcher.cancelled, [_url.toString()]);
    expect(Directory('${folder.path}/r1').listSync(), isEmpty);
  });

  test('two saves of the same ayah share one download', () async {
    final fetcher = _FakeFetcher()..gate = Completer<void>();
    final target = store(fetcher);
    final first = target.save('r1', 1, 1, _url);
    final second = target.save('r1', 1, 1, _url);
    await pumpEventQueue();
    fetcher.gate!.complete();
    final files = await Future.wait([first, second]);
    expect(files[0].path, files[1].path);
    expect(fetcher.opened, hasLength(1));
  });

  test('a stalled connection fails as network and leaves nothing', () async {
    final fetcher = _FakeFetcher(answers: {_url.toString(): _stalled});
    final target = store(fetcher, idle: const Duration(milliseconds: 50));
    await expectLater(
      target.save('r1', 1, 1, _url),
      _failure(AyahAudioFailure.network),
    );
    expect(fetcher.cancelled, [_url.toString()]);
    expect(Directory('${folder.path}/r1').listSync(), isEmpty);
  });

  test('an abandoned opening has its late body cancelled', () async {
    final fetcher = _FakeFetcher(
      answers: {
        _url.toString(): () =>
            AyahAudioResponse(contentLength: 4, body: Stream.value([1])),
      },
    )..gate = Completer<void>();
    final target = store(fetcher);
    final token = AyahAudioToken();
    final save = target.save('r1', 1, 1, _url, token: token);
    // The request is out, waiting for its answer.
    await asked(fetcher);
    token.cancel();
    await expectLater(save, _failure(AyahAudioFailure.cancelled));
    fetcher.gate!.complete();
    await pumpEventQueue();
    expect(fetcher.cancelled, [_url.toString()]);
    expect(fetcher.tokens.single, isNotNull);
  });

  test('a reciter id that is not a plain name is refused', () async {
    final target = store(_FakeFetcher());
    for (final bad in ['..', 'a/b', '', r'a\b']) {
      await expectLater(target.fileOf(bad, 1, 1), throwsArgumentError);
      await expectLater(target.save(bad, 1, 1, _url), throwsArgumentError);
      await expectLater(target.markUsed(bad, 1, 1), throwsArgumentError);
      await expectLater(target.savedCounts(bad), throwsArgumentError);
      await expectLater(target.surahs(bad), throwsArgumentError);
      await expectLater(target.deleteSurah(bad, 1), throwsArgumentError);
      await expectLater(target.deleteReciter(bad), throwsArgumentError);
    }
    expect(folder.existsSync(), isTrue);
  });

  test('an empty body is never saved, with or without a length', () async {
    for (final length in [null, 0]) {
      final target = store(
        _FakeFetcher(
          answers: {
            _url.toString(): () => AyahAudioResponse(
              contentLength: length,
              body: const Stream<List<int>>.empty(),
            ),
          },
        ),
      );
      await expectLater(
        target.save('r1', 1, 1, _url),
        _failure(AyahAudioFailure.integrity),
      );
      expect(await target.fileOf('r1', 1, 1), isNull);
      expect(Directory('${folder.path}/r1').listSync(), isEmpty);
    }
  });

  test('a folder deleted mid-download fails as network', () async {
    final body = StreamController<List<int>>();
    final fetcher = _FakeFetcher(
      answers: {
        _url.toString(): () =>
            AyahAudioResponse(contentLength: 4, body: body.stream),
      },
    );
    final target = store(fetcher);
    final failed = expectLater(
      target.save('r1', 1, 1, _url),
      _failure(AyahAudioFailure.network),
    );
    await asked(fetcher);
    body.add([1, 2]);
    await pumpEventQueue();
    Directory('${folder.path}/r1').deleteSync(recursive: true);
    body.add([3, 4]);
    await body.close();
    await failed;
  });

  test('entries that cannot be stat-ed are skipped', () async {
    final target = store(_FakeFetcher());
    await target.save('r1', 1, 1, _url);
    Link('${folder.path}/r1/001002.mp3').createSync('${folder.path}/nowhere');
    expect(await _saved(target, 'r1', 1), {1});
    expect(await target.totalBytes(), 4);
  });

  test('a shared download stops only when every asker cancelled', () async {
    final fetcher = _FakeFetcher(answers: {_url.toString(): _stalled});
    final target = store(fetcher, idle: const Duration(minutes: 5));
    final a = AyahAudioToken();
    final b = AyahAudioToken();
    final first = target.save('r1', 1, 1, _url, token: a);
    final second = target.save('r1', 1, 1, _url, token: b);
    final firstFailed = expectLater(
      first,
      _failure(AyahAudioFailure.cancelled),
    );
    await asked(fetcher);
    a.cancel();
    await firstFailed;
    await pumpEventQueue();
    expect(fetcher.cancelled, isEmpty);
    expect(fetcher.tokens.single!.isCancelled, isFalse);
    final secondFailed = expectLater(
      second,
      _failure(AyahAudioFailure.cancelled),
    );
    b.cancel();
    await secondFailed;
    await pumpEventQueue();
    expect(fetcher.cancelled, [_url.toString()]);
    expect(fetcher.opened, hasLength(1));
    // The part file goes just after the askers are told: waited for, as a
    // busy machine takes longer than the event queue to delete it.
    final left = Directory('${folder.path}/r1');
    for (var i = 0; i < 100 && left.listSync().isNotEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(left.listSync(), isEmpty);
  });

  test('lists the saved ayahs of a surah, ignoring other files', () async {
    final target = store(_FakeFetcher());
    await target.save('r1', 2, 5, _url);
    await target.save('r1', 2, 1, _url);
    await target.save('r1', 3, 9, _url);
    await target.save('r2', 2, 7, _url);
    File('${folder.path}/r1/002099.mp3.part').writeAsBytesSync([1]);
    File('${folder.path}/r1/notes.txt').writeAsBytesSync([1]);
    expect(await _saved(target, 'r1', 2), {1, 5});
    expect(await _saved(target, 'r1', 4), isEmpty);
    expect(await _saved(target, 'nobody', 2), isEmpty);
  });

  test('says what each reciter and surah uses', () async {
    final target = store(_FakeFetcher());
    await put(target, 'b', 1, 1, bytes: 10, age: const Duration(days: 2));
    await put(target, 'a', 3, 1, bytes: 5, age: const Duration(days: 1));
    await put(target, 'a', 2, 1, bytes: 7, age: const Duration(days: 3));
    await put(target, 'a', 2, 2, bytes: 3, age: const Duration(days: 4));

    final reciters = await target.reciters();
    expect(reciters.map((r) => r.reciterId), ['a', 'b']);
    expect(reciters[0].files, 3);
    expect(reciters[0].bytes, 15);
    expect(reciters[0].lastUsed, now.subtract(const Duration(days: 1)));
    expect(reciters[1].bytes, 10);

    final surahs = await target.surahs('a');
    expect(surahs.map((s) => s.surah), [2, 3]);
    expect(surahs[0].files, 2);
    expect(surahs[0].bytes, 10);
    expect(surahs[0].lastUsed, now.subtract(const Duration(days: 3)));
    expect(await target.totalBytes(), 25);
  });

  test(
    'the basmala has its own entry and never mixes with real ayahs',
    () async {
      final target = store(_FakeFetcher());
      await put(
        target,
        'a',
        AyahClip.basmalaSurah,
        AyahClip.basmalaAyah,
        bytes: 4,
      );
      await put(target, 'a', 1, 1, bytes: 6);
      await put(target, 'a', 2, 1, bytes: 8);

      final surahs = await target.surahs('a');
      expect(surahs.map((s) => s.surah), [0, 1, 2]);
      expect(surahs.first.files, 1);
      expect(surahs.first.bytes, 4);
      expect(await _saved(target, 'a', 0), {0});
      expect(await _saved(target, 'a', 1), {1});
      expect((await target.reciters()).single.files, 3);

      await target.deleteSurah('a', 2);
      expect(await _saved(target, 'a', 0), {0});
      await target.deleteSurah('a', 0);
      expect(await _saved(target, 'a', 0), isEmpty);
      expect(await _saved(target, 'a', 1), {1});
    },
  );

  test('trim treats the basmala like any other file', () async {
    final target = store(_FakeFetcher());
    await put(
      target,
      'a',
      AyahClip.basmalaSurah,
      AyahClip.basmalaAyah,
      bytes: 5,
      age: const Duration(days: 9),
    );
    await put(target, 'a', 1, 1, bytes: 5, age: const Duration(days: 1));
    expect(await target.trim(5), 5);
    expect(await _saved(target, 'a', 0), isEmpty);
    expect(await _saved(target, 'a', 1), {1});
  });

  test('delete removes one file and leaves the rest', () async {
    final target = store(_FakeFetcher());
    await put(target, 'a', 1, 1);
    await put(target, 'a', 1, 2);
    await target.delete('a', 1, 1);
    expect(await _saved(target, 'a', 1), {2});
    await target.delete('a', 1, 1);
    await target.delete('a', 1, 2);
    expect(Directory('${folder.path}/a').existsSync(), isFalse);
  });

  test('deletes by surah, reciter and all, removing empty folders', () async {
    final target = store(_FakeFetcher());
    await put(target, 'a', 1, 1);
    await put(target, 'a', 2, 1);
    await put(target, 'b', 1, 1);
    await put(target, 'c', 1, 1);

    await target.deleteSurah('a', 1);
    expect(await _saved(target, 'a', 1), isEmpty);
    expect(await _saved(target, 'a', 2), {1});

    await target.deleteSurah('a', 2);
    expect(Directory('${folder.path}/a').existsSync(), isFalse);

    await target.deleteReciter('b');
    expect(await target.reciters().then((r) => r.map((e) => e.reciterId)), [
      'c',
    ]);

    await target.deleteAll();
    expect(await target.totalBytes(), 0);
    expect(await target.reciters(), isEmpty);
  });

  test('removing everything also forgets what the player kept', () async {
    var forgotten = 0;
    final target = FileAyahAudioStore(
      fetcher: _FakeFetcher(),
      directory: () async => folder,
      onDeleteAll: () async => forgotten++,
    );
    await put(target, 'a', 1, 1);

    await target.deleteReciter('a');
    expect(forgotten, 0);

    await target.deleteAll();
    expect(forgotten, 1);
  });

  test('trim removes the least recently used first', () async {
    final target = store(_FakeFetcher());
    await put(target, 'a', 1, 1, age: const Duration(days: 3));
    await put(target, 'a', 1, 2, age: const Duration(days: 1));
    await put(target, 'a', 1, 3, age: const Duration(days: 2));
    expect(await target.trim(8), 4);
    expect(await _saved(target, 'a', 1), {2, 3});
    expect(await target.trim(100), 0);
    expect(await target.trim(0), 8);
    expect(Directory('${folder.path}/a').existsSync(), isFalse);
  });

  test('trim spares the reciters it is asked to keep', () async {
    final target = store(_FakeFetcher());
    await put(target, 'keep', 1, 1, age: const Duration(days: 9));
    await put(target, 'other', 1, 1, age: const Duration(days: 1));
    expect(await target.trim(0, keepReciters: {'keep'}), 4);
    expect(await _saved(target, 'keep', 1), {1});
    expect(await _saved(target, 'other', 1), isEmpty);
  });

  test('trim spares what was used within keepRecent', () async {
    final target = store(_FakeFetcher());
    await put(target, 'a', 1, 1, age: const Duration(seconds: 20));
    await put(target, 'a', 1, 2, age: const Duration(days: 1));
    expect(await target.trim(0, keepRecent: const Duration(minutes: 1)), 4);
    expect(await _saved(target, 'a', 1), {1});
  });

  test('trimOlderThan removes what was not used for the age', () async {
    final target = store(_FakeFetcher());
    await put(target, 'a', 1, 1, age: const Duration(days: 40));
    await put(target, 'a', 1, 2, age: const Duration(days: 29));
    await put(target, 'b', 2, 1, age: const Duration(days: 31));
    expect(await target.trimOlderThan(const Duration(days: 30)), 8);
    expect(await _saved(target, 'a', 1), {2});
    expect(await target.reciters().then((r) => r.map((e) => e.reciterId)), [
      'a',
    ]);
    expect(await target.trimOlderThan(const Duration(days: 30)), 0);
  });

  test('changes tells of a save, a delete and a trim that freed', () async {
    final target = store(_FakeFetcher());
    var heard = 0;
    final sub = target.changes.listen((_) => heard++);
    await put(target, 'a', 1, 1);
    await Future<void>.delayed(Duration.zero);
    expect(heard, 1);
    await target.trim(100);
    await Future<void>.delayed(Duration.zero);
    expect(heard, 1, reason: 'nothing freed');
    await target.deleteSurah('a', 1);
    await Future<void>.delayed(Duration.zero);
    expect(heard, 2);
    await sub.cancel();
  });

  test('markUsed moves an ayah to the back of the line', () async {
    final target = store(_FakeFetcher());
    await put(target, 'a', 1, 1, age: const Duration(days: 3));
    await put(target, 'a', 1, 2, age: const Duration(days: 2));
    await target.markUsed('a', 1, 1);
    expect((await target.fileOf('a', 1, 1))!.lastModifiedSync(), now);
    await target.markUsed('a', 9, 9); // not saved: no error
    expect(await target.trim(4), 4);
    expect(await _saved(target, 'a', 1), {1});
  });

  test('an empty file counts as missing and is removed', () async {
    final target = store(_FakeFetcher());
    final file = File('${folder.path}/a/001001.mp3')
      ..createSync(recursive: true);
    expect(await target.fileOf('a', 1, 1), isNull);
    expect(file.existsSync(), isFalse);
  });

  test('cleans old partial files and keeps fresh ones', () async {
    final target = store(_FakeFetcher());
    File('${folder.path}/a/001001.mp3.part')
      ..createSync(recursive: true)
      ..setLastModifiedSync(now.subtract(const Duration(hours: 2)));
    File('${folder.path}/a/001002.mp3.part')
      ..createSync(recursive: true)
      ..setLastModifiedSync(now.subtract(const Duration(minutes: 5)));
    File('${folder.path}/b/001001.mp3.part')
      ..createSync(recursive: true)
      ..setLastModifiedSync(now.subtract(const Duration(days: 1)));
    await target.cleanPartials();
    expect(File('${folder.path}/a/001001.mp3.part').existsSync(), isFalse);
    expect(File('${folder.path}/a/001002.mp3.part').existsSync(), isTrue);
    expect(Directory('${folder.path}/b').existsSync(), isFalse);
  });
}
