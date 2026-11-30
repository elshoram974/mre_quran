import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/saved_pages_provider.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/data/saved_pages_reader.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';
import 'package:mre_quran/features/mushaf/data/watched_page_store.dart';
import 'package:mre_quran/features/mushaf/domain/saved_pages.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';

import '../../helpers/svg_page_fixtures.dart';

void main() {
  group('SavedPages', () {
    final saved = SavedPages(
      pageCount: 20,
      pages: [3, 4, 5, 9, 12, 13, 20, 20, 0, 21],
      bytes: 700,
    );

    test('counts each page once, and only pages of the reading', () {
      expect(saved.count, 7);
      expect(saved.contains(4), isTrue);
      expect(saved.contains(6), isFalse);
      expect(saved.contains(0), isFalse);
      expect(saved.contains(21), isFalse);
      expect(saved.fraction, 7 / 20);
      expect(saved.isEmpty, isFalse);
      expect(saved.complete, isFalse);
    });

    test('tells runs of pages that follow one another', () {
      expect(saved.runs, [
        (first: 3, last: 5),
        (first: 9, last: 9),
        (first: 12, last: 13),
        (first: 20, last: 20),
      ]);
      expect(SavedPages(pageCount: 5).runs, isEmpty);
      expect(SavedPages(pageCount: 3, pages: [1, 2, 3]).runs, [
        (first: 1, last: 3),
      ]);
    });

    test('counts and finds within a stretch of pages, such as a juz', () {
      expect(saved.countIn(1, 10), 4);
      expect(saved.countIn(14, 19), 0);
      expect(saved.firstIn(6, 15), 9);
      expect(saved.firstIn(14, 19), isNull);
    });

    test('finds the nearest saved page, the one before on a tie', () {
      // 7 is as far from 5 as from 9: 5, as the store's own search says.
      expect(saved.nearest(7), 5);
      expect(saved.nearest(16), 13);
      expect(saved.nearest(4), 3);
      expect(saved.nearest(1), 3);
      expect(SavedPages(pageCount: 5, pages: [2]).nearest(2), isNull);
      expect(SavedPages(pageCount: 5).nearest(2), isNull);
    });

    test('a whole reading is complete; none is empty', () {
      final whole = SavedPages(pageCount: 3, pages: [1, 2, 3]);
      expect(whole.complete, isTrue);
      expect(whole.fraction, 1);
      expect(SavedPages(pageCount: 3).isEmpty, isTrue);
      expect(SavedPages(pageCount: 0).complete, isFalse);
    });

    test(
      'a page added is counted with its bytes; one already there is not',
      () {
        final more = saved.withPage(6, bytes: 100);
        expect(more.contains(6), isTrue);
        expect(more.count, 8);
        expect(more.bytes, 800);
        expect(more.runs.first, (first: 3, last: 6));
        expect(identical(saved.withPage(4, bytes: 100), saved), isTrue);
        expect(saved.contains(6), isFalse, reason: 'the original stays');
      },
    );

    test('equal when the same pages take the same room', () {
      expect(
        SavedPages(pageCount: 5, pages: [1, 2], bytes: 9),
        SavedPages(pageCount: 5, pages: [2, 1], bytes: 9),
      );
      expect(
        SavedPages(pageCount: 5, pages: [1, 2], bytes: 9),
        isNot(SavedPages(pageCount: 5, pages: [1, 3], bytes: 9)),
      );
    });
  });

  group('reading the store folder', () {
    late Directory root;
    final server = FakePageServer();

    setUp(() => root = Directory.systemTemp.createTempSync('saved_pages'));
    tearDown(() => root.deleteSync(recursive: true));

    SvgPageStore store() => SvgPageStore(
      root: () async => root,
      manifest: () async => fixtureManifest(pages: 5),
      fetch: server.fetch,
    );

    String folder() => '${root.path}/mushaf/svg/hafs-kfqc';

    test('nothing downloaded: no page, no bytes', () async {
      final saved = await SavedPagesReader.read(
        store(),
        fixtureManifest(pages: 5),
      );
      expect(saved.isEmpty, isTrue);
      expect(saved.bytes, 0);
      expect(saved.pageCount, 5);
    });

    test('finds the pages the store saved, and the room they take', () async {
      final pages = store();
      await pages.fetch(2);
      await pages.fetch(4);
      final saved = await SavedPagesReader.read(
        pages,
        fixtureManifest(pages: 5),
      );
      expect(saved.runs, [(first: 2, last: 2), (first: 4, last: 4)]);
      expect(saved.bytes, await pages.bytesOnDevice());
      expect(
        await SavedPagesReader.bytesOf(pages, fixtureManifest(pages: 5), 2),
        saved.bytes ~/ 2,
      );
      expect(
        await SavedPagesReader.bytesOf(pages, fixtureManifest(pages: 5), 3),
        isNull,
      );
    });

    test('a page with one file, a file being written and the pack archives '
        'are not saved pages', () async {
      File('${folder()}/001.svg.gz')
        ..createSync(recursive: true)
        ..writeAsBytesSync(gzip.encode(utf8.encode(fixtureSvg)));
      File('${folder()}/003.svg.gz.123-0.part').createSync();
      File('${folder()}/003.json.gz.123-1.part').createSync();
      File('${folder()}/pack/hafs-kfqc-svg.zip').createSync(recursive: true);
      final saved = await SavedPagesReader.read(
        store(),
        fixtureManifest(pages: 5),
      );
      expect(saved.isEmpty, isTrue);
      // What deleting would free: the lone file.
      expect(saved.bytes, File('${folder()}/001.svg.gz').lengthSync());
    });
  });

  group('the record of each reading', () {
    late Directory root;
    late ProviderContainer container;
    final server = FakePageServer();
    const hafs = MushafEditions.hafs;

    setUp(() {
      root = Directory.systemTemp.createTempSync('saved_pages_live');
      server
        ..offline = false
        ..tamper = false;
      container = ProviderContainer(
        overrides: [
          svgManifestProvider.overrideWith(
            (ref, edition) async => fixtureManifest(pages: 5),
          ),
          svgPageStoreProvider.overrideWith((ref, edition) {
            final store = WatchedPageStore(
              root: () async => Directory('${root.path}/${edition.id}'),
              manifest: () async => fixtureManifest(pages: 5),
              fetch: server.fetch,
            );
            ref.onDispose(store.close);
            return store;
          }),
        ],
      );
      // Kept alive, as a screen showing it would.
      container.listen(savedPagesProvider(hafs), (_, _) {});
    });
    tearDown(() {
      container.dispose();
      root.deleteSync(recursive: true);
    });

    SvgPageStore store() => container.read(svgPageStoreProvider(hafs));

    /// Waits until the record says what [done] wants.
    Future<SavedPages> until(bool Function(SavedPages saved) done) async {
      for (var i = 0; i < 400; i++) {
        final saved = container.read(savedPagesProvider(hafs)).value;
        if (saved != null && done(saved)) return saved;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      fail('the record never got there');
    }

    test('a page downloaded is counted at once, without reading the folder '
        'again', () async {
      await container.read(savedPagesProvider(hafs).future);
      await store().fetch(3);
      final saved = await until((saved) => saved.contains(3));
      expect(saved.count, 1);
      expect(saved.bytes, greaterThan(0));
    });

    test('a page drawn is counted too', () async {
      await container.read(savedPagesProvider(hafs).future);
      await store().page(1);
      await until((saved) => saved.contains(1));
    });

    test('deleting every page empties the record', () async {
      await store().fetch(1);
      await store().fetch(2);
      await until((saved) => saved.count == 2);
      await store().deleteAll();
      final saved = await until((saved) => saved.isEmpty);
      expect(saved.bytes, 0);
    });

    test('a page found damaged leaves the record', () async {
      await store().fetch(2);
      await container.read(savedPagesProvider(hafs).future);
      // The file on the device no longer matches its checksum.
      File('${root.path}/hafs-kfqc/mushaf/svg/hafs-kfqc/002.svg.gz')
          .writeAsBytesSync(gzip.encode(utf8.encode('$fixtureSvg ')));
      await expectLater(store().page(2), throwsA(isA<PageDownloadException>()));
      await until((saved) => !saved.contains(2));
    });

    test('a page that could not be downloaded changes nothing', () async {
      await store().fetch(1);
      await container.read(savedPagesProvider(hafs).future);
      server.offline = true;
      await expectLater(store().page(4), throwsA(isA<Object>()));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final saved = container.read(savedPagesProvider(hafs)).value!;
      expect(saved.runs, [(first: 1, last: 1)]);
    });

    test('an unpacked offline pack is counted whole', () async {
      await container.read(savedPagesProvider(hafs).future);
      for (final extension in ['svg', 'json']) {
        File(
            '${root.path}/hafs-kfqc/mushaf/svg/hafs-kfqc/pack/'
            'hafs-kfqc-$extension.zip',
          )
          ..createSync(recursive: true)
          ..writeAsBytesSync(fixtureArchive(extension, pages: 5));
      }
      await store().install();
      final saved = await until((saved) => saved.complete);
      expect(saved.count, 5);
    });

    test('each reading keeps its own record', () async {
      await store().fetch(1);
      final warsh = await container.read(
        savedPagesProvider(MushafEditions.warsh).future,
      );
      expect(warsh.isEmpty, isTrue);
    });
  });
}
