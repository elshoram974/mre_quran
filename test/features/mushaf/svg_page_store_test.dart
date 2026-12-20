import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/data/pack_downloader.dart';
import 'package:mre_quran/features/mushaf/data/svg_manifest_parser.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';
import 'package:mre_quran/features/mushaf/domain/svg_manifest.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';

import '../../helpers/svg_page_fixtures.dart';

void main() {
  late Directory root;
  late FakePageServer server;
  late SvgPageStore store;

  setUp(() {
    root = Directory.systemTemp.createTempSync('svg_store');
    server = FakePageServer();
    store = SvgPageStore(
      root: () async => root,
      manifest: () async => fixtureManifest(),
      fetch: server.fetch,
      fetchRange: server.fetchRange,
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  File stored(String name) => File('${root.path}/mushaf/svg/hafs-kfqc/$name');

  group('the bundled manifests', () {
    for (final edition in MushafEditions.all) {
      final file = File(edition.manifestAsset);

      test('${edition.id}: content matches the recorded SHA-256', () {
        final compact = jsonEncode(jsonDecode(file.readAsStringSync()));
        expect(
          sha256.convert(utf8.encode(compact)).toString(),
          edition.manifestSha256,
        );
      });

      test('${edition.id}: lists its own 604 pages and two archives', () {
        final manifest = SvgManifestParser.parse(file.readAsStringSync());
        expect(manifest.edition, edition.id);
        expect(manifest.pageCount, 604);
        expect(
          manifest.url(10, 'svg').toString(),
          'https://raw.githubusercontent.com/elshoram974/mre_quran_mushaf/'
          '7881bfba8a2e66268ff6b71c4b44d80482c2c51c/mushafs/'
          '${edition.id.replaceAll('-', '/')}/svg/010.svg',
        );
        expect(
          [for (final archive in manifest.archives) archive.url.toString()],
          [
            for (final kind in ['svg', 'json'])
              'https://github.com/elshoram974/mre_quran_mushaf/releases/download/'
                  'v1.1.1/${edition.id}-$kind.zip',
          ],
        );
      });
    }

    test('no two editions share a page file', () {
      // A page of one reading must never pass for a page of another.
      final seen = <String>{};
      for (final edition in MushafEditions.all) {
        final manifest = SvgManifestParser.parse(
          File(edition.manifestAsset).readAsStringSync(),
        );
        for (final page in manifest.pages) {
          expect(seen.add(page.svgSha256), isTrue, reason: edition.id);
        }
      }
    });

    final file = File(MushafEditions.hafs.manifestAsset);

    test('lists all 604 pages on the versioned, immutable folder', () {
      final manifest = SvgManifestParser.parse(file.readAsStringSync());
      expect(manifest.pageCount, 604);
      expect(manifest.edition, 'hafs-kfqc');
      // The owner's fork, at the commit the artwork was checked against.
      expect(
        manifest.url(10, 'svg').toString(),
        'https://raw.githubusercontent.com/elshoram974/mre_quran_mushaf/'
        '7881bfba8a2e66268ff6b71c4b44d80482c2c51c/mushafs/hafs/kfqc/svg/010.svg',
      );
      expect(
        manifest.url(10, 'json').toString(),
        'https://raw.githubusercontent.com/elshoram974/mre_quran_mushaf/'
        '7881bfba8a2e66268ff6b71c4b44d80482c2c51c/mushafs/hafs/kfqc/json/010.json',
      );
      expect(
        manifest.entry(10).svgSha256,
        'ccbceb7ff356e89052bab82adef24bd95fece0cb36bd087633d3ae410f96600b',
      );
      expect(manifest.totalBytes, greaterThan(300 * 1000 * 1000));
      // Kept compressed, the whole Mushaf is about a quarter of that.
      expect(manifest.packedBytes, lessThan(manifest.totalBytes ~/ 3));
      // The two release archives, on the versioned release.
      expect(
        [for (final archive in manifest.archives) archive.name],
        ['hafs-kfqc-svg.zip', 'hafs-kfqc-json.zip'],
      );
      expect(
        manifest.archives.first.url.toString(),
        'https://github.com/elshoram974/mre_quran_mushaf/releases/download/v1.1.1/'
        'hafs-kfqc-svg.zip',
      );
      expect(manifest.downloadBytes, greaterThan(100 * 1000 * 1000));
    });

    test('a broken manifest is rejected', () {
      expect(() => SvgManifestParser.parse('{}'), throwsFormatException);
      expect(
        () => SvgManifestParser.parse(
          '{"edition":"x","base":"https://x","packedBytes":1,"archives":[],'
          '"pages":[["zz","zz",1]]}',
        ),
        throwsFormatException,
      );
    });
  });

  test('downloads a page once, then reads it from the device', () async {
    final page = await store.page(2);
    expect(page.page, 2);
    expect(page.layout.regions, isNotEmpty);
    expect(page.ink, isNotEmpty);
    expect(page.marks, isNotEmpty);
    expect(page.stretch, 1);
    expect(
      [for (final uri in server.requests) uri.pathSegments.last],
      ['002.svg', '002.json'],
    );

    server.offline = true;
    final again = await store.page(2);
    expect(again.layout.regions.length, page.layout.regions.length);
    expect(server.requests, hasLength(2), reason: 'no second download');
  });

  test('many pages asked for at once are all prepared', () async {
    // Only two are prepared at a time; the rest wait their turn.
    final pages = await Future.wait([
      for (var page = 1; page <= 3; page++) store.page(page),
      store.page(1),
      store.page(2),
    ]);
    expect([for (final page in pages) page.page], [1, 2, 3, 1, 2]);
  });

  test('files are kept compressed, smaller than they came', () async {
    await store.fetch(1);
    expect(stored('001.svg.gz').existsSync(), isTrue);
    expect(stored('001.json.gz').existsSync(), isTrue);
    expect(stored('001.svg').existsSync(), isFalse);
    expect(stored('001.json.gz').lengthSync(), lessThan(fixtureJson.length));
  });

  test('a file that fails its checksum is refused and not kept', () async {
    server.tamper = true;
    await expectLater(
      store.page(1),
      throwsA(
        isA<PageDownloadException>().having(
          (e) => e.reason,
          'reason',
          'checksum mismatch',
        ),
      ),
    );
    expect(stored('001.svg.gz').existsSync(), isFalse);
    // No half-written side file is left either.
    final folder = stored('').parent;
    expect(
      folder.existsSync()
          ? folder.listSync().where((file) => file.path.endsWith('.part'))
          : const <FileSystemEntity>[],
      isEmpty,
    );

    // The real file is taken once it can be had.
    server.tamper = false;
    expect((await store.page(1)).page, 1);
  });

  test('a page as large as the real ones is checked and packed in an '
      'isolate of its own, and a damaged one is refused there too', () async {
    // A real page's drawing is a few hundred kilobytes.
    final large = '$fixtureSvg<!--${'x' * 200000}-->';
    var damaged = false;
    final base = fixtureManifest(pages: 1);
    final manifest = SvgManifest(
      edition: base.edition,
      base: base.base,
      packedBytes: base.packedBytes,
      archives: base.archives,
      pages: [
        (
          svgSha256: sha256.convert(utf8.encode(large)).toString(),
          jsonSha256: base.entry(1).jsonSha256,
          bytes: large.length + fixtureJson.length,
        ),
      ],
    );
    final big = SvgPageStore(
      root: () async => root,
      manifest: () async => manifest,
      fetch: (uri) async => bytesOf(
        uri.path.endsWith('.svg') ? (damaged ? '$large ' : large) : fixtureJson,
      ),
    );
    damaged = true;
    await expectLater(big.fetch(1), throwsA(isA<PageDownloadException>()));
    expect(stored('001.svg.gz').existsSync(), isFalse);

    damaged = false;
    await big.fetch(1);
    expect(
      utf8.decode(gzip.decode(stored('001.svg.gz').readAsBytesSync())),
      large,
    );
    expect(stored('001.svg.gz').lengthSync(), lessThan(large.length ~/ 10));
  });

  test('concurrent requests for a page share one download', () async {
    await Future.wait([store.fetch(3), store.fetch(3), store.page(3)]);
    expect(server.requests, hasLength(2));
  });

  test(
    'offline with nothing on the device fails, and can be retried',
    () async {
      server.offline = true;
      await expectLater(store.page(1), throwsA(isA<SocketException>()));
      server.offline = false;
      expect((await store.page(1)).page, 1);
    },
  );

  group('a download that stalls', () {
    late HttpServer http;
    late HttpClient client;
    final held = <Socket>[];
    late Uri uri;

    setUp(() async {
      http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      client = HttpClient();
      uri = Uri.parse('http://127.0.0.1:${http.port}/001.svg');
    });
    tearDown(() async {
      client.close(force: true);
      await http.close(force: true);
      for (final socket in held) {
        socket.destroy();
      }
    });

    /// Answers with [status] and the first part of a body, then goes quiet.
    void stallAfterHeaders(int status) {
      http.listen((request) {
        request.response
          ..statusCode = status
          ..contentLength = 1000
          ..add(List.filled(10, 1));
        // Flushed, then left open for ever.
        unawaited(request.response.flush());
      });
    }

    test('in the middle of the body fails as unreachable', () async {
      stallAfterHeaders(HttpStatus.ok);
      await expectLater(
        SvgPageStore.download(
          uri,
          client: client,
          idle: const Duration(milliseconds: 200),
        ),
        throwsA(
          isA<PageDownloadException>().having(
            (error) => error.unreachable,
            'unreachable',
            isTrue,
          ),
        ),
      );
    });

    test('with an error status is cut off and reported as an answer', () async {
      stallAfterHeaders(HttpStatus.notFound);
      await expectLater(
        SvgPageStore.download(
          uri,
          client: client,
          idle: const Duration(milliseconds: 200),
        ),
        throwsA(
          isA<PageDownloadException>()
              .having((error) => error.unreachable, 'unreachable', isFalse)
              .having((error) => error.reason, 'reason', 'HTTP 404'),
        ),
      );
    });

    test('that trickles for longer than the whole is cut off', () async {
      http.listen((request) async {
        request.response
          ..statusCode = HttpStatus.ok
          ..contentLength = 100000;
        for (var i = 0; i < 100; i++) {
          request.response.add([1]);
          await request.response.flush();
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await expectLater(
        SvgPageStore.download(
          uri,
          client: client,
          whole: const Duration(milliseconds: 300),
        ),
        throwsA(
          isA<PageDownloadException>().having(
            (error) => error.unreachable,
            'unreachable',
            isTrue,
          ),
        ),
      );
    });

    test('is a whole file when it does not stall', () async {
      http.listen((request) async {
        request.response.add([1, 2, 3]);
        await request.response.close();
      });
      expect(await SvgPageStore.download(uri, client: client), [1, 2, 3]);
    });
  });

  test(
    'a page whose download never ends fails, and is fetched afresh',
    () async {
      final hung = SvgPageStore(
        root: () async => root,
        manifest: () async => fixtureManifest(),
        fetch: (uri) => Completer<Uint8List>().future,
        downloadLimit: const Duration(milliseconds: 100),
      );
      final first = hung.fetch(3);
      // The same download is shared, as before.
      expect(hung.fetch(3), same(first));
      await expectLater(
        first,
        throwsA(
          isA<PageDownloadException>().having(
            (error) => error.unreachable,
            'unreachable',
            isTrue,
          ),
        ),
      );
      // Nothing is left holding the page: the next call is a new download, so
      // a retry can succeed.
      final again = hung.fetch(3);
      expect(again, isNot(same(first)));
      await expectLater(again, throwsA(isA<PageDownloadException>()));
      await store.fetch(3);
      expect(await store.isOnDevice(3), isTrue);
    },
  );

  test('tells an unreachable server from one that answered', () async {
    final uri = Uri.parse('https://example.test/001.svg');
    expect(isUnreachable(const SocketException('offline')), isTrue);
    expect(isUnreachable(TimeoutException('slow')), isTrue);
    expect(
      isUnreachable(PageDownloadException(uri, 'x', unreachable: true)),
      isTrue,
    );
    expect(isUnreachable(PageDownloadException(uri, 'HTTP 404')), isFalse);
    expect(
      isUnreachable(PageDownloadException(uri, 'checksum mismatch')),
      isFalse,
    );
    expect(isUnreachable(StateError('other')), isFalse);
  });

  test(
    'finds the nearest page not on the device, going on and round',
    () async {
      expect(await store.nearestMissing(2), 2);
      await store.fetch(2);
      expect(await store.nearestMissing(2), 3);
      await store.fetch(3);
      // Past the last page it starts again from the first.
      expect(await store.nearestMissing(2), 1);
      await store.fetch(1);
      expect(await store.nearestMissing(2), isNull);
    },
  );

  test('finds the nearest page on the device, either way', () async {
    expect(await store.nearestOnDevice(2), isNull);
    await store.fetch(3);
    expect(await store.nearestOnDevice(1), 3);
    await store.fetch(1);
    expect(await store.nearestOnDevice(2), 1);
    // The page itself does not count.
    expect(await store.nearestOnDevice(3), 1);
  });

  test('a damaged file on the device is dropped and fetched again', () async {
    await store.fetch(1);
    stored('001.svg.gz').writeAsBytesSync([1, 2, 3]);
    await expectLater(store.page(1), throwsA(isA<PageDownloadException>()));
    expect(stored('001.svg.gz').existsSync(), isFalse);
    expect((await store.page(1)).page, 1);
  });

  group('the offline pack', () {
    SvgPageStore bundled() => SvgPageStore(
      root: () async => root,
      manifest: () async => fixtureManifest(),
      fetch: server.fetch,
      fetchRange: server.fetchRange,
      index: fixtureIndex,
    );

    test(
      'without the internet the bundled lists plan the same parts',
      () async {
        final online = [for (final file in await store.missing()) file.path];
        root.deleteSync(recursive: true);
        root.createSync();
        server.offline = true;
        final offline = await bundled().missing();
        expect([for (final file in offline) file.path], online);
        expect(offline.every((file) => file.range != null), isTrue);
      },
    );

    test('keeps that a download was asked for until it is stopped', () async {
      const text = PackNotificationText(
        runningTitle: 'r',
        runningBody: 'b',
        completeTitle: 'c',
        completeBody: 'd',
        errorTitle: 'e',
        errorBody: 'f',
      );
      expect(await store.wanted(), isNull);
      await store.setWanted(text);
      expect((await store.wanted())?.completeBody, 'd');
      expect(await store.filesOnDevice(), 0);
      await store.setWanted(null);
      expect(await store.wanted(), isNull);
    });

    /// Puts an archive where an earlier version's downloader wrote it whole.
    File arrived(String extension, {List<int>? bytes}) =>
        stored('pack/hafs-kfqc-$extension.zip')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes ?? fixtureArchive(extension));

    /// Puts [part] where the system downloader writes it, with the bytes it
    /// asked for (or [bytes]).
    File arrivedPart(PackFile part, {List<int>? bytes}) {
      final range = part.range!;
      final archive = server.archives[part.url.pathSegments.last]!;
      return File('${root.path}/mushaf/${part.path}')
        ..createSync(recursive: true)
        ..writeAsBytesSync(
          bytes ?? Uint8List.sublistView(archive, range.start, range.end + 1),
        );
    }

    test('asks for the archives in parts, at the paths the downloader '
        'writes, reading each archive\'s list once', () async {
      expect(await store.packFileCount(), 6);
      final missing = await store.missing();
      final svg = server.archives['hafs-kfqc-svg.zip']!;
      expect(missing, hasLength(2));
      expect(
        missing.first.url.toString(),
        'https://example.test/hafs-kfqc-svg.zip',
      );
      expect(
        missing.first.path,
        startsWith('svg/hafs-kfqc/pack/hafs-kfqc-svg.zip@'),
      );
      // The part runs from the first page file to the last, not the list.
      expect(missing.first.range!.end, lessThan(svg.length - 1));
      expect(
        missing.first.bytes,
        missing.first.range!.end - missing.first.range!.start + 1,
      );
      // The two lists were read from the archives' ends, and are kept.
      expect(server.ranges, hasLength(2));
      await store.missing();
      expect(server.ranges, hasLength(2));
      // A part that has arrived is not asked for again.
      arrivedPart(missing.last);
      expect(
        [for (final file in await store.missing()) file.path],
        [missing.first.path],
      );
      expect(await store.hasArchives(), isTrue);
    });

    test('each part is kept as soon as it arrives, while the rest still '
        'comes down', () async {
      final missing = await store.missing();
      arrivedPart(missing.first);
      await store.install();
      // Every SVG is on the device: the part held them; the JSON part has
      // not come yet.
      expect(await store.filesOnDevice(), 3);
      expect(stored('002.svg.gz').existsSync(), isTrue);
      expect(stored('001-surah1.svg.gz').existsSync(), isFalse);
      expect(await store.hasArchives(), isFalse);
      // Only what is still missing is asked for again.
      final rest = await store.missing();
      expect([for (final file in rest) file.path], [missing.last.path]);
      arrivedPart(rest.single);
      await store.install();
      expect(await store.filesOnDevice(), 6);
      expect(await store.missing(), isEmpty);
      server.offline = true;
      for (final page in [1, 2, 3]) {
        expect((await store.page(page)).page, page);
      }
      expect(server.requests, isEmpty);
    });

    test('unpacking beside the app leaves a part it has no list for', () async {
      final missing = await store.missing();
      arrivedPart(missing.first);
      // The lists are gone, as for parts of another host's archives.
      Directory('${root.path}/mushaf/svg/hafs-kfqc/index')
          .deleteSync(recursive: true);
      await store.install(keepUnlisted: true);
      expect(await store.hasArchives(), isTrue);
      expect(await store.filesOnDevice(), 0);
    });

    test(
      'a damaged part keeps nothing of it, and is asked for again',
      () async {
        final missing = await store.missing();
        arrivedPart(missing.first, bytes: '<html>Not found</html>'.codeUnits);
        arrivedPart(missing.last);
        await store.install();
        expect(await store.filesOnDevice(), 3);
        expect(stored('001.svg.gz').existsSync(), isFalse);
        expect(await store.hasArchives(), isFalse);
        expect(
          [for (final file in await store.missing()) file.path],
          [missing.first.path],
        );
      },
    );

    test(
      'a host that sends no parts has the archives asked for whole',
      () async {
        server.noRanges = true;
        final missing = await store.missing();
        expect(
          [for (final file in missing) file.path],
          [
            'svg/hafs-kfqc/pack/hafs-kfqc-svg.zip',
            'svg/hafs-kfqc/pack/hafs-kfqc-json.zip',
          ],
        );
        expect([for (final file in missing) file.range], [null, null]);
        arrived('svg');
        arrived('json');
        await store.install();
        expect(await store.filesOnDevice(), 6);
      },
    );

    test('without the internet or a list, the archives come whole', () async {
      server.offline = true;
      final files = await store.missing();
      expect(
        [for (final file in files) (file.path, file.range)],
        [
          for (final kind in ['svg', 'json'])
            ('svg/hafs-kfqc/pack/hafs-kfqc-$kind.zip', null),
        ],
      );
    });

    test('installing checks, unpacks, and compresses every page', () async {
      arrived('svg');
      arrived('json');
      await store.install();

      expect(await store.filesOnDevice(), 6);
      expect(stored('002.svg.gz').existsSync(), isTrue);
      expect(stored('003.json.gz').existsSync(), isTrue);
      // The archives are gone, and so are the files that are not pages.
      expect(await store.hasArchives(), isFalse);
      expect(stored('001-surah1.svg.gz').existsSync(), isFalse);
      expect(await store.missing(), isEmpty);
      // Every page now opens without the network.
      server.offline = true;
      for (final page in [1, 2, 3]) {
        expect((await store.page(page)).page, page);
      }
      expect(server.requests, isEmpty);
    });

    test('a page of a Mushaf still in its archives is unpacked, not '
        'downloaded', () async {
      // The system finished the download while the app was closed; nothing
      // unpacked it. The reader asks for a page offline.
      arrived('svg');
      arrived('json');
      server.offline = true;
      expect((await store.page(2)).page, 2);
      expect(server.requests, isEmpty);
      expect(await store.hasArchives(), isFalse);
      expect(await store.filesOnDevice(), 6);
    });

    test('two unpackings at once do not trip over each other', () async {
      // Each deletes the archives it finished; the other finds them gone.
      arrived('svg');
      arrived('json');
      await Future.wait([store.install(), store.install()]);
      expect(await store.filesOnDevice(), 6);
      expect(await store.hasArchives(), isFalse);
    });

    test('a whole archive that fails its checksum installs nothing', () async {
      final altered = fixtureArchive('svg')..[40] ^= 0xFF;
      arrived('svg', bytes: altered);
      arrived('json', bytes: '<html>Not found</html>'.codeUnits);
      await store.install();
      expect(await store.filesOnDevice(), 0);
      expect(await store.hasArchives(), isFalse);
      // Both are asked for again, in parts.
      expect(await store.missing(), hasLength(2));
    });

    test('a page inside a sound archive is still checked on its own', () async {
      // An archive whose checksum the manifest vouches for, but holding a
      // page that does not match its own checksum.
      final manifest = fixtureManifest();
      final odd = SvgPageStore(
        root: () async => root,
        manifest: () async => SvgManifestParser.parse(
          jsonEncode({
            'edition': manifest.edition,
            'base': '${manifest.base}',
            'packedBytes': 1,
            'archives': [
              for (final archive in manifest.archives)
                {
                  'name': archive.name,
                  'url': '${archive.url}',
                  'sha256': archive.sha256,
                  'bytes': archive.bytes,
                },
            ],
            'pages': [
              for (final page in manifest.pages)
                ['0' * 64, page.jsonSha256, page.bytes],
            ],
          }),
        ),
        fetch: server.fetch,
        fetchRange: server.fetchRange,
      );
      for (final part in await odd.missing()) {
        arrivedPart(part);
      }
      await odd.install();
      expect(stored('001.svg.gz').existsSync(), isFalse);
      expect(stored('001.json.gz').existsSync(), isTrue);
    });

    test('pages already on the device are kept as they are', () async {
      await store.fetch(1);
      final before = stored('001.svg.gz').lastModifiedSync();
      arrived('svg');
      arrived('json');
      await store.install();
      expect(stored('001.svg.gz').lastModifiedSync(), before);
      expect(await store.filesOnDevice(), 6);
    });

    test('counts its bytes and deletes everything', () async {
      expect(await store.bytesOnDevice(), 0);
      await store.fetch(1);
      expect(await store.bytesOnDevice(), greaterThan(0));
      arrived('json');
      await store.deleteAll();
      expect(await store.bytesOnDevice(), 0);
      expect(await store.hasArchives(), isFalse);
      expect(await store.missing(), hasLength(2));
    });
  });
}
