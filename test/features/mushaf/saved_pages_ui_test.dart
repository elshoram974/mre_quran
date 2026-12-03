import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_inert.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/features/mushaf/application/mushaf_packs.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/application/saved_pages_provider.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';
import 'package:mre_quran/features/mushaf/domain/saved_pages.dart';
import 'package:mre_quran/features/mushaf/presentation/display_options_sheet.dart';
import 'package:mre_quran/features/mushaf/presentation/reader_navigation.dart';
import 'package:mre_quran/features/mushaf/presentation/saved_juz_map.dart';
import 'package:mre_quran/features/mushaf/presentation/saved_pages_panel.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_pack_downloader.dart';
import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/memory_reading_position_repository.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/svg_page_fixtures.dart';

/// A record of what is on the phone that the test sets, or that cannot be
/// read while [broken] says so.
class _FixedSavedPages extends SavedPagesNotifier {
  _FixedSavedPages(super.edition, this._saved, this._broken, this._hold);

  final SavedPages Function() _saved;
  final bool Function() _broken;

  /// When it gives a future, the pages are counted only once it completes.
  final Future<void>? Function() _hold;

  @override
  Future<SavedPages> build() async {
    await _hold();
    if (_broken()) throw const FileSystemException('unreadable');
    return _saved();
  }

  /// Says that the pages on the phone are now [saved].
  void set(SavedPages saved) => state = AsyncData(saved);
}

void main() {
  late Directory root;
  late MemorySettingsRepository settings;
  late MemoryReadingPositionRepository position;
  late FakePackDownloader downloader;
  late Map<MushafEdition, SavedPages> saved;
  var broken = false;
  Future<void>? hold;

  /// Juz 1 whole (pages 1–21), three pages of juz 3, and page 300.
  SavedPages partial() => SavedPages(
    pageCount: 604,
    pages: [for (var p = 1; p <= 21; p++) p, 50, 51, 52, 300],
    bytes: 9 * 1024 * 1024,
  );

  setUp(() {
    root = Directory.systemTemp.createTempSync('saved_pages_ui');
    settings = MemorySettingsRepository()
      // Western digits, so the numbers read as typed here.
      ..settings = const AppSettings(
        readerMode: ReaderMode.printed,
        useArabicDigits: false,
      );
    position = MemoryReadingPositionRepository()..page = 100;
    downloader = FakePackDownloader();
    saved = {
      for (final edition in MushafEditions.all)
        edition: SavedPages(pageCount: 604),
    };
    saved[MushafEditions.hafs] = partial();
    broken = false;
    hold = null;
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    ThemeData? theme,
    double textScale = 1,
    Size size = const Size(390, 844),
    Widget Function(BuildContext context)? home,
    bool settle = true,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Builder(
              builder: (context) =>
                  home?.call(context) ??
                  Consumer(
                    builder: (context, ref, _) {
                      // Loaded, as the reader has them.
                      ref.watch(settingsProvider);
                      final page = ref.watch(readingPositionProvider).value;
                      return TextButton(
                        onPressed: () => askReaderPage(
                          context,
                          page: page ?? 1,
                          pageCount: 604,
                          digits: (value) => '$value',
                        ),
                        child: const Text('open'),
                      );
                    },
                  ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoute.settingsOffline.path,
          builder: (_, _) => const Scaffold(body: Text('offline page')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settings),
          readingPositionRepositoryProvider.overrideWithValue(position),
          quranMetadataSourceProvider.overrideWithValue(
            FakeQuranMetadataSource(),
          ),
          packDownloaderProvider.overrideWithValue(downloader),
          svgManifestProvider.overrideWith(
            (ref, edition) async => fixtureManifest(),
          ),
          svgPageStoreProvider.overrideWith(
            (ref, edition) => SvgPageStore(
              root: () async => Directory('${root.path}/${edition.id}'),
              manifest: () async => fixtureManifest(),
              fetch: (_) async => throw StateError('no network in this test'),
              fetchRange: FakePageServer().fetchRange,
            ),
          ),
          for (final edition in MushafEditions.all)
            savedPagesProvider(edition).overrideWith(
              () => _FixedSavedPages(
                edition,
                () => saved[edition]!,
                () => broken,
                () => hold,
              ),
            ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: theme ?? AppTheme.light,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> openSaved(
    WidgetTester tester, {
    String label = 'المحفوظة على الهاتف',
  }) async {
    await openSheet(tester);
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  /// Scrolls the sheet to [finder] and taps it.
  Future<void> tapInSheet(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('the saved pages beside every page', () {
    testWidgets('the go-to-page sheet starts on every page, with the saved '
        'pages a tap away', (tester) async {
      await pump(tester);
      await openSheet(tester);
      expect(find.text('كل الصفحات'), findsOneWidget);
      expect(find.text('المحفوظة على الهاتف'), findsOneWidget);
      expect(find.byType(SavedPagesPanel), findsNothing);
      await tester.tap(find.text('المحفوظة على الهاتف'));
      await tester.pumpAndSettle();
      expect(find.byType(SavedPagesPanel), findsOneWidget);
      expect(find.text('حفص عن عاصم'), findsOneWidget);
      expect(
        find.text('25 صفحة من 604 على هاتفك · 9 ميجابايت'),
        findsOneWidget,
      );
    });

    testWidgets('goes to the nearest saved page', (tester) async {
      await pump(tester);
      await openSaved(tester);
      // From page 100: 52 is nearer than 300.
      await tester.tap(find.text('اذهب إلى أقرب صفحة محفوظة (صفحة 52)'));
      await tester.pumpAndSettle();
      expect(find.byType(SavedPagesPanel), findsNothing);
      expect(position.page, 52);
    });

    testWidgets('lists the runs of saved pages with their surahs, and goes to '
        'one', (tester) async {
      await pump(tester);
      await openSaved(tester);
      expect(find.text('الصفحات 1–21'), findsOneWidget);
      expect(find.text('الفاتحة – البقرة · 21 صفحة'), findsOneWidget);
      expect(find.text('الصفحات 50–52'), findsOneWidget);
      expect(find.text('صفحة 300'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('صفحة 300'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('صفحة 300'));
      await tester.pumpAndSettle();
      expect(position.page, 300);
    });

    testWidgets('a juz goes to its first saved page; one with none is not a '
        'button', (tester) async {
      await pump(tester);
      await openSaved(tester);
      final third = find.bySemanticsLabel('الجزء 3، المحفوظ منه 3 من 20');
      expect(third, findsOneWidget);
      expect(
        find.bySemanticsLabel('الجزء 1، المحفوظ منه 21 من 21'),
        findsOneWidget,
      );
      // Juz 2 has nothing on the phone: a tap does nothing.
      await tester.tap(find.bySemanticsLabel('الجزء 2، المحفوظ منه 0 من 20'));
      await tester.pumpAndSettle();
      expect(find.byType(SavedPagesPanel), findsOneWidget);
      await tester.tap(third);
      await tester.pumpAndSettle();
      expect(position.page, 50);
    });

    testWidgets('follows pages as they arrive while it is open', (
      tester,
    ) async {
      await pump(tester);
      await openSaved(tester);
      expect(find.text('صفحة 400'), findsNothing);
      (containerOf(tester).read(
        savedPagesProvider(MushafEditions.hafs).notifier,
      ) as _FixedSavedPages).set(partial().withPage(400, bytes: 1));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('صفحة 400'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('صفحة 400'), findsOneWidget);
    });

    testWidgets('nothing saved: says how pages are kept, and offers the '
        'whole reading after asking', (tester) async {
      saved[MushafEditions.hafs] = SavedPages(pageCount: 604);
      await pump(tester);
      await openSaved(tester);
      expect(
        find.text('لا شيء من رواية حفص عن عاصم على هاتفك بعد'),
        findsOneWidget,
      );
      expect(find.textContaining('حسب الأجزاء'), findsNothing);
      await tester.tap(find.text('نزّل الرواية كلها'));
      await tester.pumpAndSettle();
      expect(find.text('تحميل حفص عن عاصم؟'), findsOneWidget);
      expect(downloader.enqueued, isEmpty, reason: 'nothing before the answer');
      await tester.tap(find.widgetWithText(FilledButton, 'تحميل'));
      for (var i = 0; i < 100 && downloader.enqueued.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(
        downloader.enqueued[MushafPack.groupOf(MushafEditions.hafs)],
        isNotNull,
      );
    });

    testWidgets('a whole reading says it reads offline', (tester) async {
      saved[MushafEditions.hafs] = SavedPages(
        pageCount: 604,
        pages: [for (var p = 1; p <= 604; p++) p],
      );
      await pump(tester);
      await openSaved(tester);
      expect(
        find.text('كل صفحاتها على هاتفك، فتُقرأ كلها بلا إنترنت.'),
        findsOneWidget,
      );
      expect(find.text('كاملة على هاتفك'), findsOneWidget);
      expect(find.text('حسب الأجزاء'), findsNothing);
    });

    testWidgets('while the pages are counted, the reading\'s name is there, '
        'inert, and only the rest waits under the shimmer', (tester) async {
      final gate = Completer<void>();
      hold = gate.future;
      await pump(
        tester,
        settle: false,
        home: (_) => SingleChildScrollView(
          child: SavedPagesPanel(
            edition: MushafEditions.hafs,
            page: 100,
            onGo: (_) {},
          ),
        ),
      );
      await tester.pump();
      final name = find.text(MushafEditions.hafs.name('ar'));
      expect(name, findsOneWidget);
      expect(tester.widget<AppInert>(find.byType(AppInert)).inert, isTrue);
      // A quick count shows no loader at all.
      expect(find.byType(AppShimmer), findsNothing);
      final at = tester.getRect(name);
      await tester.pump(AppTokens.loaderDelay);
      expect(find.byType(AppShimmer), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppShimmer), findsNothing);
      expect(tester.widget<AppInert>(find.byType(AppInert)).inert, isFalse);
      expect(tester.getRect(name), at);
      expect(find.text('الصفحات 1–21'), findsOneWidget);
    });

    testWidgets('a record that cannot be read says so, and tries again', (
      tester,
    ) async {
      broken = true;
      await pump(tester);
      await openSaved(tester);
      expect(
        find.text('تعذّرت معرفة الصفحات المحفوظة على هاتفك.'),
        findsOneWidget,
      );
      broken = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('الصفحات 1–21'), findsOneWidget);
    });

    testWidgets('the typeset text chosen by the person has no saved pages', (
      tester,
    ) async {
      settings.settings = const AppSettings(
        readerMode: ReaderMode.text,
        useArabicDigits: false,
      );
      await pump(tester);
      await openSheet(tester);
      expect(find.text('المحفوظة على الهاتف'), findsNothing);
      expect(find.text('انتقال'), findsOneWidget);
    });

    testWidgets('offline, the text in place of the printed pages opens on the '
        'saved ones, and one chosen shows printed', (tester) async {
      settings.settings = const AppSettings(
        readerMode: ReaderMode.text,
        textUntilOnline: true,
        useArabicDigits: false,
      );
      await pump(tester);
      await openSheet(tester);
      expect(find.byType(SavedPagesPanel), findsOneWidget);
      await tapInSheet(tester, find.text('الصفحات 50–52'));
      expect(position.page, 50);
      expect(settings.settings.readerMode, ReaderMode.printed);
      expect(settings.settings.textUntilOnline, isFalse);
    });

    testWidgets('a page typed by number leaves the offline text as it is', (
      tester,
    ) async {
      settings.settings = const AppSettings(
        readerMode: ReaderMode.text,
        textUntilOnline: true,
        useArabicDigits: false,
      );
      await pump(tester);
      await openSheet(tester);
      await tester.tap(find.text('كل الصفحات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('انتقال'));
      await tester.pumpAndSettle();
      expect(position.page, 100);
      expect(settings.settings.readerMode, ReaderMode.text);
    });

    for (final (name, locale, theme, scale, size) in [
      ('English', const Locale('en'), null, 1.0, const Size(390, 844)),
      (
        'Arabic, dark',
        const Locale('ar'),
        AppTheme.dark,
        1.0,
        const Size(390, 844),
      ),
      (
        'compact, large text',
        const Locale('ar'),
        null,
        2.0,
        const Size(320, 800),
      ),
      ('medium', const Locale('en'), null, 1.0, const Size(700, 900)),
      (
        'expanded',
        const Locale('ar'),
        AppTheme.dark,
        1.0,
        const Size(1100, 900),
      ),
    ]) {
      testWidgets('lays out without overflow: $name', (tester) async {
        await pump(
          tester,
          locale: locale,
          theme: theme,
          textScale: scale,
          size: size,
        );
        await openSaved(
          tester,
          label: locale.languageCode == 'en'
              ? 'On this phone'
              : 'المحفوظة على الهاتف',
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(SavedPagesPanel), findsOneWidget);
        if (locale.languageCode == 'en') {
          expect(
            find.text('25 pages of 604 on your phone · 9 MB'),
            findsOneWidget,
          );
          expect(find.text('Pages 1–21'), findsOneWidget);
          expect(
            find.text('Go to the nearest saved page (52)'),
            findsOneWidget,
          );
        }
      });
    }

    testWidgets('a juz draws its first page at the right end, as the Mushaf '
        'does, in either direction', (tester) async {
      final metadata = await FakeQuranMetadataSource().load();
      // Page 1 alone, of juz 1's 21 pages.
      final saved = SavedPages(pageCount: 604, pages: [1]);
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
            child: MaterialApp(
              theme: AppTheme.light,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: appLocalizationsDelegates,
              home: Directionality(
                textDirection: direction,
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: SavedJuzMap(
                      metadata: metadata,
                      saved: saved,
                      page: 1,
                      onGo: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final strip = find
            .byWidgetPredicate(
              (widget) =>
                  widget is CustomPaint &&
                  widget.painter.runtimeType.toString() == '_PageStripPainter',
            )
            .first;
        final width = tester.getSize(strip).width;
        // 21 pages in two rows: 11 marks to a row, a point apart.
        final mark = (width - 10) / 11;
        final primary = AppTheme.light.colorScheme.primary;
        expect(
          strip,
          paints..rrect(
            rrect: RRect.fromLTRBR(
              width - mark,
              0,
              width,
              4,
              const Radius.circular(1),
            ),
            color: primary,
          ),
          reason: '$direction',
        );
      }
    });
  });

  group('the reading picker', () {
    Future<void> openOptions(
      WidgetTester tester, {
      Locale locale = const Locale('ar'),
      double textScale = 1,
      Size size = const Size(390, 844),
      ThemeData? theme,
    }) async {
      saved[MushafEditions.warsh] = SavedPages(
        pageCount: 604,
        pages: [for (var p = 1; p <= 604; p++) p],
        bytes: 150 * 1024 * 1024,
      );
      saved[MushafEditions.qalon] = SavedPages(pageCount: 604, pages: [7]);
      await pump(
        tester,
        locale: locale,
        textScale: textScale,
        size: size,
        theme: theme,
        home: (context) => TextButton(
          onPressed: () => showDisplayOptions(context),
          child: const Text('open'),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('says how much of the chosen reading is on the phone, and '
        'leads to where readings are downloaded and deleted', (tester) async {
      await openOptions(tester);
      expect(
        find.text('25 صفحة من 604 على هاتفك · 9 ميجابايت'),
        findsOneWidget,
      );
      await tester.tap(find.text('إدارة التنزيل'));
      await tester.pumpAndSettle();
      expect(find.text('offline page'), findsOneWidget);
    });

    testWidgets('each reading in the list shows how much of it is on the '
        'phone', (tester) async {
      await openOptions(tester);
      await tester.tap(find.text('حفص عن عاصم').first);
      await tester.pumpAndSettle();
      expect(find.text('كاملة على هاتفك · 150 ميجابايت'), findsOneWidget);
      // Its room is not known: none is said.
      expect(find.text('صفحة واحدة من 604 على هاتفك'), findsOneWidget);
      expect(find.text('لا صفحات منها على هاتفك بعد'), findsNWidgets(2));
      // The list's rows and the field's own line.
      expect(
        find.text('25 صفحة من 604 على هاتفك · 9 ميجابايت'),
        findsNWidgets(2),
      );
    });

    for (final (name, locale, scale, size, theme) in [
      ('English', const Locale('en'), 1.0, const Size(390, 844), null),
      (
        'compact, large text, dark',
        const Locale('ar'),
        2.0,
        const Size(320, 800),
        AppTheme.dark,
      ),
      ('expanded', const Locale('ar'), 1.0, const Size(1100, 900), null),
    ]) {
      testWidgets('lays out without overflow: $name', (tester) async {
        await openOptions(
          tester,
          locale: locale,
          textScale: scale,
          size: size,
          theme: theme,
        );
        expect(tester.takeException(), isNull);
        if (locale.languageCode == 'en') {
          expect(find.text('Manage downloads'), findsOneWidget);
          await tester.tap(find.text('Hafs from Asim').first);
          await tester.pumpAndSettle();
          expect(find.text('All on your phone · 150 MB'), findsOneWidget);
          expect(find.text('1 page of 604 on your phone'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      });
    }
  });
}
