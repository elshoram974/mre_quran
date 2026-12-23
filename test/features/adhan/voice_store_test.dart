import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/downloads/checked_downloads.dart';
import 'package:mre_quran/core/downloads/download_job.dart';
import 'package:mre_quran/core/downloads/system_downloader.dart';
import 'package:mre_quran/core/downloads/wanted_downloads.dart';
import 'package:mre_quran/features/adhan/data/voice_store.dart';
import 'package:path/path.dart' as p;

import '../../helpers/adhan_fixtures.dart';
import '../../helpers/fake_checked_downloads.dart';

class _Job implements DownloadJob {
  int kept = 0;

  @override
  Future<void> keep() async => kept++;
}

const _primary = 'https://example.test/global/with_fallback.m4a';

const DownloadNotice _notice = (
  title: 'title',
  body: 'body',
  errorTitle: 'failed',
  errorBody: 'again',
);

Matcher _fails(VoiceDownloadFailure failure) => throwsA(
  isA<VoiceDownloadException>().having((e) => e.failure, 'failure', failure),
);

void main() {
  late Directory support;
  late Directory folder;
  late _Job job;
  late WantedDownloads wanted;
  setUp(() {
    job = _Job();
    support = Directory.systemTemp.createTempSync('voice_store');
    folder = Directory(p.join(support.path, 'adhan'))..createSync();
    wanted = WantedDownloads(job: job, support: () async => support);
  });
  tearDown(() => support.deleteSync(recursive: true));

  FakeCheckedDownloads system({
    List<int>? bytes = kVoiceBytes,
    Set<String> missing = const {},
    bool hold = false,
  }) => FakeCheckedDownloads(
    support,
    serve: (url) => missing.contains(url.toString()) ? null : bytes,
    hold: hold,
  );

  FileVoiceStore store(CheckedDownloads downloads) => FileVoiceStore(
    downloads: downloads,
    notice: () async => _notice,
    wanted: wanted,
    directory: () async => folder,
  );

  test('keeps a file whose SHA-256 matches, and says how far it got', () async {
    final progress = <double>[];
    final fake = system();
    final target = store(fake);
    await target.download(kMadinahVoice, onProgress: progress.add);

    final file = await target.fileOf(kMadinahVoice);
    expect(file, isNotNull);
    expect(await file!.readAsBytes(), kVoiceBytes);
    expect(progress.last, greaterThan(0));
    expect(fake.headers['User-Agent'], HttpVoiceFetcher.userAgent);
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
      final target = store(system(bytes: [9, 9, 9, 9]));
      await expectLater(
        target.download(kMadinahVoice),
        _fails(VoiceDownloadFailure.integrity),
      );
      expect(await target.fileOf(kMadinahVoice), isNull);
      expect(folder.listSync(), isEmpty);
    },
  );

  test('a download asked for before the app was closed is followed, not asked '
      'for again', () async {
    final fake = system(hold: true);
    final before = store(fake);
    final first = before.download(kMadinahVoice);
    await pumpEventQueue();
    expect(fake.asked, hasLength(1));

    // The app opens again: a new store over what the system still holds.
    final after = store(fake);
    expect(await after.downloading([kMadinahVoice]), {'madinah'});
    final again = after.download(kMadinahVoice);
    await pumpEventQueue();
    expect(fake.asked, hasLength(1));
    await fake.complete(fake.held.keys.single);
    await again;
    await first;
    expect(await after.fileOf(kMadinahVoice), isNotNull);
  });

  test('two askers share one download', () async {
    final fake = system(hold: true);
    final target = store(fake);
    final first = target.download(kMadinahVoice);
    final second = target.download(kMadinahVoice);
    await pumpEventQueue();
    expect(fake.asked, hasLength(1));
    await fake.complete(fake.held.keys.single);
    await Future.wait([first, second]);
  });

  test('cancel stops the system download and keeps nothing', () async {
    final fake = system(hold: true);
    final target = store(fake);
    final token = VoiceDownloadToken();
    final download = target.download(kMadinahVoice, token: token);
    await pumpEventQueue();
    token.cancel();
    await expectLater(download, _fails(VoiceDownloadFailure.cancelled));
    expect(fake.held, isEmpty);
    expect(await target.fileOf(kMadinahVoice), isNull);
  });

  test(
    'the notification\'s Cancel ends it without trying the backup',
    () async {
      final fake = system(hold: true);
      final target = store(fake);
      final download = target.download(kFallbackVoice);
      final expected = expectLater(
        download,
        _fails(VoiceDownloadFailure.cancelled),
      );
      await pumpEventQueue();
      fake.end(fake.held.keys.single, FileEnd.cancelled);
      await expected;
      expect(fake.asked, hasLength(1));
    },
  );

  test('a superseded cached recording needs the edited download', () async {
    final target = store(system());
    await target.download(kMadinahVoice);
    final old = (await target.fileOf(kMadinahVoice))!;
    await old.writeAsBytes([1], mode: FileMode.append);
    expect(await target.fileOf(kMadinahVoice), isNull);
    await target.download(kMadinahVoice);
    expect(await target.fileOf(kMadinahVoice), isNotNull);
  });

  test(
    'deleting removes the file; the bundled voice is never fetched',
    () async {
      final fake = system();
      final target = store(fake);
      await target.download(kMadinahVoice);
      await target.delete(kMadinahVoice);
      expect(await target.fileOf(kMadinahVoice), isNull);
      await target.download(kDefaultVoice);
      await target.delete(kDefaultVoice);
      expect(fake.asked, hasLength(1));
    },
  );

  test('falls back to the original when the copy cannot be had', () async {
    final fake = system(missing: {_primary});
    final target = store(fake);
    await target.download(kFallbackVoice);
    expect(fake.asked.map((uri) => uri.path), [
      '/global/with_fallback.m4a',
      '/original/with_fallback.mp3',
    ]);
    final file = await target.fileOf(kFallbackVoice);
    expect(file!.path, endsWith('with_fallback.mp3'));
    await target.delete(kFallbackVoice);
    expect(await target.fileOf(kFallbackVoice), isNull);
  });

  test('when every file fails, says why the last one did', () async {
    final target = store(system(bytes: null));
    await expectLater(
      target.download(kFallbackVoice),
      _fails(VoiceDownloadFailure.network),
    );
    expect(folder.listSync(), isEmpty);
  });

  test('a busy server is told apart', () async {
    final fake = system(hold: true);
    final target = store(fake);
    final download = expectLater(
      target.download(kMadinahVoice),
      _fails(VoiceDownloadFailure.busy),
    );
    await pumpEventQueue();
    fake.end(fake.held.keys.single, FileEnd.busy);
    await download;
    expect(await fake.pending(SystemDownloader.voiceGroup), isEmpty);
  });

  group('a download the system let go', () {
    Future<FakeCheckedDownloads> dropped() async {
      final fake = system(hold: true);
      unawaited(store(fake).download(kFallbackVoice));
      while (job.kept == 0) {
        await pumpEventQueue();
      }
      // Swiped away: the system holds nothing, and says nothing.
      fake.held.clear();
      return fake;
    }

    test('is asked for again, from the next source', () async {
      final fake = await dropped();
      expect(job.kept, 1);
      expect(await carryOnWanted(wanted, fake), isTrue);
      expect(fake.asked.last.path, '/original/with_fallback.mp3');
      await fake.complete(fake.held.keys.single);
      expect(await carryOnWanted(wanted, fake), isFalse);
      expect(await wanted.all(), isEmpty);
      expect(fake.asked, hasLength(2));
    });

    test('is left alone while the system holds it', () async {
      final fake = system(hold: true);
      unawaited(store(fake).download(kMadinahVoice));
      while (job.kept == 0) {
        await pumpEventQueue();
      }
      expect(await carryOnWanted(wanted, fake), isTrue);
      expect(fake.asked, hasLength(1));
    });

    test('is not asked for again once stopped', () async {
      final fake = system(hold: true);
      final token = VoiceDownloadToken();
      final download = expectLater(
        store(fake).download(kMadinahVoice, token: token),
        _fails(VoiceDownloadFailure.cancelled),
      );
      while (job.kept == 0) {
        await pumpEventQueue();
      }
      token.cancel();
      await download;
      expect(await carryOnWanted(wanted, fake), isFalse);
      expect(fake.asked, hasLength(1));
    });
  });

  test('one that arrived and was not checked is found', () async {
    File(p.join(folder.path, 'madinah.ogg.arrived'))
        .writeAsBytesSync(kVoiceBytes);
    final target = store(system());
    expect(await target.fileOf(kMadinahVoice), isNotNull);
  });
}
