import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/downloads/download_job.dart';
import 'package:mre_quran/core/downloads/wanted_downloads.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/mushaf/presentation/tafsir_sheet.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/application/tafsir_books_provider.dart';
import 'package:mre_quran/features/quran_text/application/tafsir_downloads_provider.dart';
import 'package:mre_quran/features/quran_text/application/tafsir_provider.dart';
import 'package:mre_quran/features/quran_text/data/quran_text_source.dart';
import 'package:mre_quran/features/quran_text/data/tafsir_book_store.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_texts.dart';
import 'package:mre_quran/features/quran_text/domain/quran_text.dart';
import 'package:mre_quran/features/quran_text/domain/tafsir_book.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_checked_downloads.dart';
import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';
import '../../helpers/memory_settings_repository.dart';

/// A surah's file as the build tool writes it.
Uint8List _file(List<String> texts, List<int> ayahs) => Uint8List.fromList(
  gzip.encode(utf8.encode(jsonEncode({'texts': texts, 'ayahs': ayahs}))),
);

TafsirBook _book(Uint8List surah) => TafsirBook(
  id: 'tabari',
  title: 'جامع البيان',
  author: 'الطبري (ت 310هـ)',
  edition: 'مؤسسة الرسالة',
  version: '2026-08-10',
  files: List.filled(114, (
    bytes: surah.length,
    sha256: sha256.convert(surah).toString(),
  )),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a passage that explains several ayahs says which', () {
    const surah = TafsirSurah(texts: ['أ', 'ب'], ayahs: [0, 1, 1, 1, -1, 0]);
    expect(surah.passageOf(1), (text: 'أ', first: 1, last: 1));
    expect(surah.passageOf(3), (text: 'ب', first: 2, last: 4));
    expect(surah.passageOf(5), isNull);
    // The same words again further on are a run of their own.
    expect(surah.passageOf(6), (text: 'أ', first: 6, last: 6));
    expect(surah.passageOf(0), isNull);
    expect(surah.passageOf(7), isNull);
  });

  test('the bundled catalogue describes a file for every surah', () {
    final json = jsonDecode(
      File(tafsirCatalogueAsset).readAsStringSync(),
    ) as Map<String, Object?>;
    final books = [
      for (final book in json['books']! as List<Object?>)
        TafsirBook.fromJson(book! as Map<String, Object?>),
    ];
    expect(books.map((book) => book.id), [
      'tabari',
      'ibn_kathir',
      'baghawi',
      'qurtubi',
      'jalalayn',
    ]);
    for (final book in books) {
      expect(book.files, hasLength(114), reason: book.id);
      expect(
        book.files.every((file) => file.bytes > 0 && file.sha256.length == 64),
        isTrue,
        reason: book.id,
      );
      expect(book.author, contains('ت '), reason: book.id);
      expect(book.version, matches(r'^\d{4}-\d{2}-\d{2}$'), reason: book.id);
    }
  });

  group('the store', () {
    late Directory directory;
    setUp(() => directory = Directory.systemTemp.createTempSync('tafsir'));
    tearDown(() => directory.deleteSync(recursive: true));

    final bytes = _file(['قول'], [0]);

    TafsirBookStore store(TafsirFetch fetch) =>
        TafsirBookStore(directory: () async => directory, fetch: fetch);

    test('downloads a surah once, then reads it from the device', () async {
      final asked = <Uri>[];
      final first = store((uri) async {
        asked.add(uri);
        return bytes;
      });
      expect((await first.surah(_book(bytes), 2)).texts, ['قول']);
      expect(asked.single.path, endsWith('/tafsir/tabari/2.json.gz'));

      final offline = store(
        (_) async => throw const TafsirDownloadException(
          'no network',
          unreachable: true,
        ),
      );
      expect((await offline.surah(_book(bytes), 2)).texts, ['قول']);
      await expectLater(
        offline.surah(_book(bytes), 3),
        throwsA(isA<TafsirDownloadException>()),
      );
    });

    test('asks the media\'s other address when the first gives none', () async {
      final asked = <String>[];
      final half = store((uri) async {
        asked.add(uri.host);
        if (uri.host == 'raw.githubusercontent.com') return bytes;
        throw const TafsirDownloadException('HTTP 503');
      });
      expect((await half.surah(_book(bytes), 2)).texts, ['قول']);
      expect(asked, ['elshoram974.github.io', 'raw.githubusercontent.com']);
    });

    test('never keeps a file that is not the catalogue\'s', () async {
      final wrong = store((_) async => _file(['غيره'], [0]));
      await expectLater(
        wrong.surah(_book(bytes), 2),
        throwsA(isA<TafsirDownloadException>()),
      );
      expect(directory.listSync(recursive: true).whereType<File>(), isEmpty);
    });

    test('downloads again a kept file that was damaged', () async {
      var downloads = 0;
      final kept = store((_) async {
        downloads++;
        return bytes;
      });
      await kept.surah(_book(bytes), 2);
      directory
          .listSync(recursive: true)
          .whereType<File>()
          .single
          .writeAsStringSync('damaged');
      expect((await kept.surah(_book(bytes), 2)).texts, ['قول']);
      expect(downloads, 2);
    });

    test('says which surahs are on the device, and deletes them', () async {
      final book = _book(bytes);
      final kept = store((_) async => bytes);
      expect(await kept.kept(book), isEmpty);
      await kept.surah(book, 2);
      await kept.surah(book, 5);
      expect(await kept.kept(book), {2, 5});
      await kept.delete(book);
      expect(await kept.kept(book), isEmpty);
    });
  });

  group('downloading a whole book', () {
    late Directory directory;
    setUp(() => directory = Directory.systemTemp.createTempSync('tafsir'));
    tearDown(() => directory.deleteSync(recursive: true));

    final bytes = _file(['قول'], [0]);
    final book = _book(bytes);
    final provider = tafsirDownloadProvider(book);

    FakeCheckedDownloads system({
      FutureOr<List<int>?> Function(Uri uri)? serve,
      bool hold = false,
    }) => FakeCheckedDownloads(
      directory,
      serve: serve ?? (_) => bytes,
      hold: hold,
    );

    WantedDownloads requests() => WantedDownloads(
      job: const ChannelDownloadJob(),
      support: () async => directory,
    );

    ProviderContainer make(FakeCheckedDownloads downloads) {
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            MemorySettingsRepository(),
          ),
          tafsirBookStoreProvider.overrideWithValue(
            TafsirBookStore(
              directory: () async => directory,
              downloads: downloads,
              wanted: requests(),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      // Watched, as its page does.
      container.listen(provider, (_, _) {});
      return container;
    }

    Future<void> until(bool Function() done) async {
      while (!done()) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    test('fetches every surah once, counts them, and deletes them', () async {
      final downloads = system();
      final container = make(downloads);
      expect((await container.read(provider.future)).surahs, 0);

      await container.read(provider.notifier).start();
      final state = container.read(provider).value!;
      expect(downloads.asked, hasLength(114));
      expect(downloads.headers[HttpHeaders.acceptEncodingHeader], 'identity');
      expect(state.complete, isTrue);
      expect(state.active, isFalse);
      expect(state.fraction, 1);

      await container.read(provider.notifier).delete();
      expect(container.read(provider).value!.surahs, 0);
    });

    test(
      'offline, keeps what arrived, says so, and carries on later',
      () async {
        var online = 10;
        final downloads = system(serve: (_) => online-- > 0 ? bytes : null);
        final container = make(downloads);
        await container.read(provider.notifier).start();
        var state = container.read(provider).value!;
        expect(state.offline, isTrue);
        expect(state.surahs, 10);
        expect(state.partial, isTrue);

        online = 200;
        downloads.asked.clear();
        await container.read(provider.notifier).start();
        state = container.read(provider).value!;
        expect(state.complete, isTrue);
        expect(downloads.asked, hasLength(104));
      },
    );

    test('never keeps a file that is not the catalogue\'s', () async {
      final container = make(system(serve: (_) => [1, 2, 3]));
      await container.read(provider.notifier).start();
      final state = container.read(provider).value!;
      expect(state.failed, isTrue);
      expect(state.surahs, 0);
      expect(directory.listSync(recursive: true).whereType<File>(), isEmpty);
    });

    test('stops when asked, keeping what arrived', () async {
      final downloads = system(hold: true);
      final container = make(downloads);
      final notifier = container.read(provider.notifier);
      final running = notifier.start();
      await until(() => downloads.held.length == 114);
      expect(container.read(provider).value!.active, isTrue);
      for (final id in downloads.held.keys.take(4).toList()) {
        await downloads.complete(id);
      }

      await notifier.stop();
      await running;
      final state = container.read(provider).value!;
      expect(state.active, isFalse);
      expect(state.failed, isFalse);
      expect(state.surahs, 4);
      expect(downloads.held, isEmpty);
    });

    test(
      'a book the system let go is asked for again, not a stopped one',
      () async {
        final downloads = system(hold: true);
        final container = make(downloads);
        unawaited(container.read(provider.notifier).start());
        await until(() => downloads.held.length == 114);
        while ((await requests().all()).isEmpty) {
          await pumpEventQueue();
        }
        downloads.held.clear();
        expect(await carryOnWanted(requests(), downloads), isTrue);
        expect(downloads.held, hasLength(114));

        await container.read(provider.notifier).delete();
        downloads.held.clear();
        expect(await carryOnWanted(requests(), downloads), isFalse);
        expect(downloads.held, isEmpty);
      },
    );

    test('takes up a download asked for before the app was closed', () async {
      final downloads = system(hold: true);
      final first = make(downloads);
      unawaited(first.read(provider.notifier).start());
      await until(() => downloads.held.length == 114);

      final second = make(downloads);
      await second.read(provider.future);
      await until(() => second.read(provider).value!.active);
      await pumpEventQueue();
      expect(downloads.asked, hasLength(114));
      for (final id in downloads.held.keys.toList()) {
        await downloads.complete(id);
      }
      await until(() => second.read(provider).value!.complete);
    });
  });

  group('the download', () {
    final bytes = _file(['قول'], [0]);
    late HttpServer server;
    HttpOverrides? overrides;

    setUp(() async {
      // The test binding answers every request itself; this asks a real one.
      overrides = HttpOverrides.current;
      HttpOverrides.global = null;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        if (request.uri.path == '/missing') {
          request.response.statusCode = HttpStatus.notFound;
        } else {
          // As a server that calls a gzip file's bytes an encoding would.
          request.response.headers.set(
            HttpHeaders.contentEncodingHeader,
            'gzip',
          );
          request.response.add(bytes);
        }
        await request.response.close();
      });
    });
    tearDown(() async {
      await server.close(force: true);
      HttpOverrides.global = overrides;
    });

    Uri at(String path) => Uri.parse('http://127.0.0.1:${server.port}$path');

    test('keeps the file\'s own bytes', () async {
      expect(await TafsirBookStore.download(at('/1.json.gz')), bytes);
    });

    test('tells a missing file from no connection', () async {
      Matcher failed({required bool unreachable}) => throwsA(
        isA<TafsirDownloadException>().having(
          (error) => error.unreachable,
          'unreachable',
          unreachable,
        ),
      );
      final gone = at('/1.json.gz');
      await expectLater(
        TafsirBookStore.download(at('/missing')),
        failed(unreachable: false),
      );
      await server.close(force: true);
      await expectLater(
        TafsirBookStore.download(gone),
        failed(unreachable: true),
      );
    });
  });

  group('the sheet', () {
    const surah = TafsirSurah(
      texts: ["قال أبو جعفر:\nيقول تعالى <span class='aya'>﴿اللَّهُ﴾</span>"],
      ayahs: [-1, 0, 0],
    );

    Future<ProviderContainer> open(
      WidgetTester tester, {
      TafsirSurah Function()? read,
      AyahRef ayah = const AyahRef(1, 2),
      Locale locale = const Locale('ar'),
      ThemeData? theme,
      double textScale = 1,
      Size size = const Size(390, 1600),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final catalogue = File(tafsirCatalogueAsset).readAsStringSync();
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            MemorySettingsRepository(),
          ),
          quranMetadataSourceProvider.overrideWithValue(
            FakeQuranMetadataSource(),
          ),
          quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
          tafsirBytesProvider.overrideWithValue(
            () async => File(QuranTextSource.mushafAsset).readAsBytesSync(),
          ),
          tafsirCatalogueProvider.overrideWithValue(() async => catalogue),
          tafsirSurahProvider.overrideWith(
            (ref, key) => (read ?? () => surah)(),
          ),
        ],
      );
      addTearDown(container.dispose);
      final text = await tester.runAsync(
        () => container.read(quranTextProvider.future),
      ) as QuranText;
      await tester.runAsync(() async {
        await container.read(settingsProvider.future);
        await container.read(
          readingTafsirProvider((MushafEditions.hafs, ayah)).future,
        );
      });
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: theme ?? AppTheme.light,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: Scaffold(
              body: TafsirSheet(
                edition: MushafEditions.hafs,
                text: HafsAyahTexts(text, fontFamily: 'KfgqpcHafs'),
                initial: ayah,
                scroll: scroll,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets(
      'a tab opens a book, says which ayahs, credits it and is kept',
      (tester) async {
        final container = await open(tester);
        expect(find.textContaining('[2]', findRichText: true), findsOneWidget);

        await tester.tap(find.text('الطبري'));
        await tester.pumpAndSettle();
        expect(find.textContaining('[2]', findRichText: true), findsNothing);
        expect(find.text('تفسير الآيات ٢–٣ معًا'), findsOneWidget);
        // Each paragraph on its own, the quoted ayah in a Quran font.
        expect(
          find.textContaining('قال أبو جعفر', findRichText: true),
          findsOneWidget,
        );
        final quote = tester.widget<RichText>(
          find.textContaining('﴿اللَّهُ﴾', findRichText: true),
        );
        String? font;
        quote.text.visitChildren((span) {
          if (span is TextSpan && (span.text?.startsWith('﴿') ?? false)) {
            font = span.style?.fontFamily;
          }
          return font == null;
        });
        expect(font, AppTokens.quranFontFamily);
        expect(
          find.textContaining('quranpedia.net', findRichText: true),
          findsOneWidget,
        );
        expect(container.read(settingsProvider).value!.tafsirBook, 'tabari');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('says when the book has nothing for an ayah', (tester) async {
      await open(tester, ayah: const AyahRef(1, 1));
      await tester.tap(find.text('الطبري'));
      await tester.pumpAndSettle();
      expect(
        find.text('لا يوجد لدينا تفسير مسجَّل لهذه الآية.'),
        findsOneWidget,
      );
    });

    testWidgets('offline, it says so and tries again when asked', (
      tester,
    ) async {
      var online = false;
      await open(
        tester,
        read: () => online
            ? surah
            : throw const TafsirDownloadException('off', unreachable: true),
      );
      await tester.tap(find.text('الطبري'));
      await tester.pumpAndSettle();
      expect(find.textContaining('لا يوجد اتصال بالإنترنت'), findsOneWidget);

      online = true;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.textContaining('لا يوجد اتصال'), findsNothing);
      expect(
        find.textContaining('قال أبو جعفر', findRichText: true),
        findsOneWidget,
      );
    });

    for (final (name, locale, theme, size, scale) in [
      (
        'English, dark, compact, text at 2',
        const Locale('en'),
        AppTheme.dark,
        const Size(360, 780),
        2.0,
      ),
      (
        'Arabic, medium',
        const Locale('ar'),
        AppTheme.light,
        const Size(700, 900),
        1.0,
      ),
      (
        'Arabic, expanded, text at 1.5',
        const Locale('ar'),
        AppTheme.dark,
        const Size(1200, 900),
        1.5,
      ),
    ]) {
      testWidgets('lays out without error: $name', (tester) async {
        await open(
          tester,
          locale: locale,
          theme: theme,
          size: size,
          textScale: scale,
        );
        final tab = find.text(
          locale.languageCode == 'en' ? 'Tabari' : 'الطبري',
        );
        await tester.ensureVisible(tab);
        await tester.tap(tab);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
