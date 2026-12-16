import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/highlighted_ayah_provider.dart';
import 'package:mre_quran/features/mushaf/application/reader_immersive_provider.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_palette.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/theme/quran_colors.dart';
import 'package:mre_quran/core/widgets/empty_state.dart';
import 'package:mre_quran/core/widgets/pinch_zoom.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_compiler.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_parser.dart';
import 'package:mre_quran/features/mushaf/domain/svg_page.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_page_furniture.dart';
import 'package:mre_quran/features/mushaf/presentation/surah_banner.dart';
import 'package:mre_quran/features/mushaf/presentation/svg_page_view.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/quran_fonts.dart';
import '../../helpers/svg_page_fixtures.dart';

/// The reader with its bars put away, so the page's own labels show.
class _BarsAway extends ReaderImmersiveNotifier {
  @override
  bool build() => true;
}

void main() {
  final metadata = QuranMetadataParser.parse(
    File('assets/quran/quran-data.xml').readAsStringSync(),
  );

  // The words around a page are set in the bundled Quran font: measured as
  // on a phone.
  setUpAll(loadQuranFonts);

  /// The room the frame leaves the page body: under the header, over the
  /// footer, inside the side margins.
  Rect body(WidgetTester tester) {
    final frame = tester.getRect(find.byType(SvgPageView));
    return Rect.fromLTRB(
      frame.left + AppTokens.readerGutterPrinted,
      frame.top + AppTokens.readerHeaderExtent,
      frame.right - AppTokens.readerGutterPrinted,
      frame.bottom - AppTokens.readerFooterExtent,
    );
  }

  Future<void> pump(
    WidgetTester tester, {
    required Future<SvgPagePicture> Function(SvgPageRequest request) load,
    int page = 3,
    Locale locale = const Locale('ar'),
    ThemeData? theme,
    AyahRange? selected,
    Set<AyahRef> bookmarked = const {},
    VoidCallback? onTap,
    ValueChanged<AyahRef>? onAyahLongPress,
    ValueChanged<AyahRef>? onAyahTap,
    ValueChanged<int>? onBasmalaLongPress,
    WidgetBuilder? fallbackBuilder,
    Duration fallbackAfter = const Duration(seconds: 30),
    Size size = const Size(390, 844),
    bool fillWidth = false,
    VoidCallback? onPinchOut,
    VoidCallback? onOffline,
    ValueChanged<bool>? onReadText,
    WidgetBuilder? offlineExtras,
    bool barsAway = false,
    bool quarterMarks = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          svgPageProvider.overrideWith((ref, request) => load(request)),
          if (barsAway) readerImmersiveProvider.overrideWith(_BarsAway.new),
        ],
        child: MaterialApp(
          locale: locale,
          theme: theme ?? AppTheme.light,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(
            body: SvgPageView(
              metadata: metadata,
              page: page,
              onTap: onTap ?? () {},
              onAyahLongPress: onAyahLongPress,
              onAyahTap: onAyahTap,
              onBasmalaLongPress: onBasmalaLongPress,
              selected: selected,
              bookmarked: bookmarked,
              fallbackBuilder: fallbackBuilder,
              fallbackAfter: fallbackAfter,
              fillWidth: fillWidth,
              onPinchOut: onPinchOut,
              onOffline: onOffline,
              onReadText: onReadText,
              offlineExtras: offlineExtras,
              quarterMarks: quarterMarks,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// The two artwork layers: the script, then the ornaments.
  List<SvgPicture> layers(WidgetTester tester) =>
      tester.widgetList<SvgPicture>(find.byType(SvgPicture)).toList();

  /// The screen point of a page point: the artwork fills its sheet with the
  /// visible part of the page.
  Offset onScreen(WidgetTester tester, SvgPage page, double x, double y) {
    final box = page.layout.content;
    final rect = tester.getRect(find.byType(SvgPicture).first);
    return Offset(
      rect.left + (x - box.left) / pageBoxWidth(box) * rect.width,
      rect.top + (y - box.top) / pageBoxHeight(box) * rect.height,
    );
  }

  testWidgets('spreading two fingers on a printed page asks for a bigger way '
      'to read, without zooming or turning it', (tester) async {
    var pinched = 0;
    var taps = 0;
    await pump(
      tester,
      load: (request) async => fixturePicture(request),
      onPinchOut: () => pinched++,
      onTap: () => taps++,
    );
    final center = tester.getCenter(find.byType(PinchOut));
    final first = await tester.startGesture(center - const Offset(50, 0));
    final second = await tester.startGesture(center + const Offset(50, 0));
    await first.moveTo(center - const Offset(70, 0));
    await second.moveTo(center + const Offset(70, 0));
    await tester.pump();
    await first.up();
    await second.up();
    await tester.pump();
    expect(pinched, 1);
    expect(taps, 0);
    // The artwork does not enlarge or scroll: it is drawn as it is.
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(find.byType(PinchZoom), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('draws the script in the ink colour and the ayah numbers in '
      'the accent', (tester) async {
    final theme = AppTheme.of(AppPaper.green, AppAccent.crimson);
    await pump(
      tester,
      load: (request) async => fixturePicture(request),
      theme: theme,
    );
    final colors = theme.extension<QuranColors>()!;
    final [script, ornaments] = layers(tester);
    expect(script.colorFilter, ColorFilter.mode(colors.ink, BlendMode.srcIn));
    expect(
      ornaments.colorFilter,
      ColorFilter.mode(colors.ayahNumber, BlendMode.srcIn),
    );
    expect(colors.ayahNumber, isNot(colors.ink));
    expect(find.bySemanticsLabel('الصفحة ٣ من المصحف المطبوع'), findsOneWidget);
  });

  testWidgets('a long press selects the ayah under the finger; a tap is '
      'passed on', (tester) async {
    final page = fixturePage(3);
    final pressed = <AyahRef>[];
    var taps = 0;
    await pump(
      tester,
      load: (request) async => fixturePicture(request),
      onAyahLongPress: pressed.add,
      onTap: () => taps++,
    );
    for (final region in [page.layout.regions.first, page.layout.regions[3]]) {
      final ring = region.rings.first;
      await tester.longPressAt(
        onScreen(
          tester,
          page,
          (ring[0].x + ring[2].x) / 2,
          (ring[0].y + ring[2].y) / 2,
        ),
      );
      await tester.pump();
    }
    expect(pressed, [
      page.layout.regions.first.ref,
      page.layout.regions[3].ref,
    ]);

    await tester.tapAt(tester.getCenter(find.byType(SvgPicture).first));
    await tester.pump();
    expect(taps, 1);

    // A tap on an ayah also says which ayah it touched, so its page flashes
    // it, and is still passed on.
    final region = page.layout.regions[3];
    final ring = region.rings.first;
    await tester.tapAt(
      onScreen(
        tester,
        page,
        (ring[0].x + ring[2].x) / 2,
        (ring[0].y + ring[2].y) / 2,
      ),
    );
    await tester.pump();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SvgPicture).first),
    );
    expect(container.read(ayahTouchProvider)?.ayah, region.ref);
    expect(taps, 2);
    await tester.pumpAndSettle();
  });

  testWidgets('a screen reader\'s double tap shows the bars and touches no '
      'ayah; holding picks none at random', (tester) async {
    final semantics = tester.ensureSemantics();
    final pressed = <AyahRef>[];
    final tapped = <AyahRef>[];
    var taps = 0;
    await pump(
      tester,
      load: (request) async => fixturePicture(request),
      onAyahLongPress: pressed.add,
      onAyahTap: tapped.add,
      onTap: () => taps++,
    );
    final page = find.semantics.byLabel('الصفحة ٣ من المصحف المطبوع');
    expect(
      tester.getSemantics(find.bySemanticsLabel('الصفحة ٣ من المصحف المطبوع')),
      matchesSemantics(
        label: 'الصفحة ٣ من المصحف المطبوع',
        isImage: true,
        hasTapAction: true,
      ),
    );
    tester.semantics.tap(page);
    await tester.pump();
    expect(taps, 1);
    expect(tapped, isEmpty);
    expect(pressed, isEmpty);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SvgPicture).first),
    );
    expect(container.read(ayahTouchProvider), isNull);
    semantics.dispose();
  });

  testWidgets('while ayahs are being chosen, a tap on one reports it; a tap '
      'beside every ayah is still passed on', (tester) async {
    final page = fixturePage(3);
    final tapped = <AyahRef>[];
    var taps = 0;
    final region = page.layout.regions[2];
    await pump(
      tester,
      load: (request) async => fixturePicture(request),
      selected: AyahRange(page.layout.regions.first.ref, region.ref),
      onAyahTap: tapped.add,
      onTap: () => taps++,
    );
    final ring = region.rings.first;
    await tester.tapAt(
      onScreen(
        tester,
        page,
        (ring[0].x + ring[2].x) / 2,
        (ring[0].y + ring[2].y) / 2,
      ),
    );
    await tester.pump();
    expect(tapped, [region.ref]);
    expect(taps, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the page sits the same way in Arabic and in English', (
    tester,
  ) async {
    // A printed page reads the same in every app language: it must not
    // mirror with the app.
    final page = fixturePage(3);
    await pump(tester, load: (request) async => fixturePicture(request));
    final arabic = tester.getRect(find.byType(SvgPicture).first);
    final pressed = <AyahRef>[];
    await pump(
      tester,
      load: (request) async => fixturePicture(request),
      locale: const Locale('en'),
      onAyahLongPress: pressed.add,
    );
    expect(tester.getRect(find.byType(SvgPicture).first), arabic);
    final region = page.layout.regions.first;
    final ring = region.rings.first;
    await tester.longPressAt(
      onScreen(
        tester,
        page,
        (ring[0].x + ring[2].x) / 2,
        (ring[0].y + ring[2].y) / 2,
      ),
    );
    expect(pressed, [region.ref]);
  });

  testWidgets('fits inside the frame at compact, medium, and expanded '
      'widths', (tester) async {
    for (final size in const [
      Size(320, 640),
      Size(700, 900),
      Size(1100, 800),
    ]) {
      await pump(
        tester,
        load: (request) async => fixturePicture(request),
        size: size,
      );
      expect(tester.takeException(), isNull, reason: '$size');
      final sheet = tester.getRect(find.byType(SvgPicture).first);
      expect(sheet.width, lessThanOrEqualTo(size.width), reason: '$size');
      expect(sheet.height, lessThanOrEqualTo(size.height), reason: '$size');
      // The whole page keeps the proportions of its view box.
      expect(sheet.width / sheet.height, closeTo(345 / 550, 0.01));
    }
  });

  testWidgets('an opening page is shown cropped to its text, enlarged', (
    tester,
  ) async {
    final opening = SvgPageParser.page(
      1,
      svg: fixtureSvg.replaceFirst(
        'viewBox="0 0 345 550"',
        'viewBox="-53.3109 -198.4777 345 550"',
      ),
      json: File('test/fixtures/svg/001.json').readAsStringSync(),
    );
    await pump(
      tester,
      load: (_) async => SvgPageCompiler.compile(opening),
      page: 1,
    );
    expect(tester.takeException(), isNull);
    // The sheet takes the shape of the text block, not of the declared box,
    // and every ayah can still be pressed.
    final content = opening.layout.content;
    final sheet = tester.getRect(find.byType(SvgPicture).first);
    expect(
      sheet.width / sheet.height,
      closeTo(pageBoxWidth(content) / pageBoxHeight(content), 0.01),
    );
    expect(pageBoxWidth(content), lessThan(345));
    expect(
      opening.ink,
      isNot(contains('viewBox="-53.3109 -198.4777 345 550"')),
    );
  });

  testWidgets('shows a skeleton while loading, then the page', (tester) async {
    await pump(
      tester,
      load: (page) => Future.delayed(
        const Duration(seconds: 2),
        () => fixturePicture(page),
      ),
    );
    expect(find.byType(SvgPicture), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SvgPicture), findsNWidgets(2));
  });

  testWidgets('when the page cannot be had, the text stands in and retry '
      'brings the artwork', (tester) async {
    var offline = true;
    await pump(
      tester,
      load: (page) async => offline
          ? throw const SocketException('offline')
          : fixturePicture(page),
      fallbackBuilder: (_) => const Text('typeset page'),
    );
    expect(find.text('typeset page'), findsOneWidget);
    expect(
      find.text('تعذّر تحميل الصفحة المطبوعة، فيُعرض نصها.'),
      findsOneWidget,
    );
    // The notice line is thin; its Retry is a full-size target.
    final retry = tester.getSize(
      find.widgetWithText(TextButton, 'إعادة المحاولة'),
    );
    expect(retry.height, greaterThanOrEqualTo(48));
    expect(retry.width, greaterThanOrEqualTo(48));
    offline = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Let the text finish fading out.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SvgPicture), findsNWidgets(2));
    expect(find.text('typeset page'), findsNothing);
  });

  testWidgets('a page that cannot be had offline says so to its owner; one '
      'the server refused does not', (tester) async {
    var offline = 0;
    await pump(
      tester,
      load: (page) async => throw PageDownloadException(
        Uri.parse('https://example.test/003.svg'),
        'SocketException',
        unreachable: true,
      ),
      fallbackBuilder: (_) => const Text('typeset page'),
      onOffline: () => offline++,
    );
    expect(offline, greaterThan(0));

    offline = 0;
    await pump(
      tester,
      page: 4,
      load: (page) async => throw PageDownloadException(
        Uri.parse('https://example.test/004.svg'),
        'HTTP 404',
      ),
      fallbackBuilder: (_) => const Text('typeset page'),
      onOffline: () => offline++,
    );
    expect(offline, 0);
    // The text still stands in for that one page.
    expect(find.text('typeset page'), findsOneWidget);
  });

  testWidgets('a slow page gives way to the text after the wait', (
    tester,
  ) async {
    await pump(
      tester,
      load: (page) => Future.delayed(
        const Duration(minutes: 5),
        () => fixturePicture(page),
      ),
      fallbackBuilder: (_) => const Text('typeset page'),
      fallbackAfter: const Duration(seconds: 3),
    );
    expect(find.text('typeset page'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('typeset page'), findsOneWidget);
    // It says the page is only slow, not that it failed.
    expect(
      find.text('الصفحة المطبوعة تتأخر، فيُعرض نصها حتى تصل.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(minutes: 5));
  });

  testWidgets('without a stand-in, a page that never comes says it is slow '
      'and offers a retry and the text, never an endless placeholder', (
    tester,
  ) async {
    var calls = 0;
    final asked = <bool>[];
    final second = Completer<SvgPagePicture>();
    await pump(
      tester,
      load: (request) {
        calls++;
        // The first download stalls for good.
        return calls == 1 ? Completer<SvgPagePicture>().future : second.future;
      },
      fallbackAfter: const Duration(seconds: 3),
      onReadText: asked.add,
    );
    expect(find.text('الصفحة تتأخر'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('الصفحة تتأخر'), findsOneWidget);
    await tester.tap(find.text('اقرأ النص المكتوب'));
    await tester.pump();
    // Only slow: reading the text is the person's own choice, not offline.
    expect(asked, [false]);

    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(calls, 2);
    expect(find.text('الصفحة تتأخر'), findsNothing);
    second.complete(fixturePicture((page: 3, stretch: 1000)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SvgPicture), findsNWidgets(2));
  });

  testWidgets('without a stand-in, a failed page offers a retry', (
    tester,
  ) async {
    await pump(
      tester,
      load: (_) async => throw const SocketException('offline'),
      theme: AppTheme.dark,
      locale: const Locale('en'),
    );
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  group('on a screen taller than the page', () {
    testWidgets('the lines spread until the page fills the height', (
      tester,
    ) async {
      await pump(
        tester,
        load: (request) async => spreadPicture(request),
        fillWidth: true,
      );
      final sheet = tester.getRect(find.byType(SvgPicture).first);
      final room = body(tester);
      expect(sheet.width, closeTo(room.width, 1));
      expect(sheet.height, closeTo(room.height, 10));
      // The lines moved apart; the page was not scaled to fit.
      expect(sheet.height / (sheet.width * 550 / 345), greaterThan(1.2));
    });

    testWidgets('a surah name\'s frame goes around the name, moved with its '
        'line', (tester) async {
      // A name 60 wide and 24 tall on the line whose middle is at 98.
      const box = (left: 142.5, top: 88.0, right: 202.5, bottom: 112.0);
      SvgPagePicture named(SvgPagePicture picture) => SvgPagePicture(
        page: picture.page,
        ink: picture.ink,
        marks: picture.marks,
        layout: picture.layout,
        stretch: picture.stretch,
        titles: const [(surah: 3, box: box, line: 98)],
      );
      for (final fill in [false, true]) {
        await pump(
          tester,
          load: (request) async => named(spreadPicture(request)),
          fillWidth: fill,
        );
        final sheet = tester.getRect(find.byType(SvgPicture).first);
        final scale = sheet.width / 345;
        final stretch = sheet.height / (550 * scale);
        final moved = (98 - 0) * (stretch - 1);
        final name = Rect.fromLTRB(
          sheet.left + box.left * scale,
          sheet.top + (box.top + moved) * scale,
          sheet.left + box.right * scale,
          sheet.top + (box.bottom + moved) * scale,
        );
        final frame = tester.getRect(find.byType(SurahBanner));
        expect(frame.contains(name.topLeft), isTrue, reason: '$fill');
        expect(frame.contains(name.bottomRight), isTrue, reason: '$fill');
        expect(frame.center.dy, closeTo(name.center.dy, 0.5));
        expect(frame.width, greaterThan(sheet.width * 0.9));
      }
    });

    testWidgets('a very tall screen stops spreading and centres the page', (
      tester,
    ) async {
      await pump(
        tester,
        load: (request) async => spreadPicture(request),
        fillWidth: true,
        size: const Size(390, 1400),
      );
      final sheet = tester.getRect(find.byType(SvgPicture).first);
      expect(
        sheet.height,
        closeTo(sheet.width * 550 / 345 * AppTokens.readerMaxLineSpread, 1),
      );
      expect(sheet.center.dy, closeTo(body(tester).center.dy, 1));
    });

    testWidgets('a page whose lines are unclear keeps its printed height, '
        'centred', (tester) async {
      await pump(
        tester,
        load: (request) async => fixturePicture(request),
        fillWidth: true,
      );
      final sheet = tester.getRect(find.byType(SvgPicture).first);
      expect(sheet.height, closeTo(sheet.width * 550 / 345, 1));
      expect(sheet.center.dy, closeTo(body(tester).center.dy, 1));
    });

    testWidgets('a long press still finds the ayah under the finger', (
      tester,
    ) async {
      final picked = <AyahRef>[];
      await pump(
        tester,
        load: (request) async => spreadPicture(request),
        fillWidth: true,
        onAyahLongPress: picked.add,
      );
      final sheet = tester.getRect(find.byType(SvgPicture).first);
      // The lower line's ayah band runs from 117 to 154 of the page's 550.
      await tester.longPressAt(
        Offset(sheet.center.dx, sheet.top + sheet.height * 135 / 550),
      );
      await tester.longPressAt(
        Offset(sheet.center.dx, sheet.top + sheet.height * 98 / 550),
      );
      expect(picked, [const AyahRef(2, 7), const AyahRef(2, 6)]);
    });

    testWidgets('a surah\'s basmala is held on its own, never as its first '
        'ayah, and takes no press while ayahs are being chosen', (
      tester,
    ) async {
      // Al-Imran opens on the upper line; its basmala is the line above.
      const json =
          '[{"surahNumber": 3, "ayahNumber": 1, '
          '"polygon": "M 0 80 L 345 80 L 345 117 L 0 117 Z"}, '
          '{"surahNumber": 3, "ayahNumber": 2, '
          '"polygon": "M 0 117 L 345 117 L 345 154 L 0 154 Z"}, '
          '{"surahNumber": 3, "ayahNumber": 3, '
          '"polygon": "M 0 154 L 345 154 L 345 550 L 0 550 Z"}]';
      SvgPagePicture opening(SvgPageRequest request) => SvgPageCompiler.compile(
        SvgPageParser.page(request.page, svg: spreadSvg(), json: json),
        stretch: request.stretch / 1000,
      );
      final ayahs = <AyahRef>[];
      final basmalas = <int>[];
      await pump(
        tester,
        load: (request) async => opening(request),
        fillWidth: true,
        onAyahLongPress: ayahs.add,
        onBasmalaLongPress: basmalas.add,
      );
      var sheet = tester.getRect(find.byType(SvgPicture).first);
      // The basmala's line runs from about 43 to 80 of the page's 550.
      await tester.longPressAt(
        Offset(sheet.center.dx, sheet.top + sheet.height * 62 / 550),
      );
      await tester.longPressAt(
        Offset(sheet.center.dx, sheet.top + sheet.height * 98 / 550),
      );
      expect(basmalas, [3]);
      expect(ayahs, [const AyahRef(3, 1)]);

      await pump(
        tester,
        load: (request) async => opening(request),
        fillWidth: true,
        onAyahTap: ayahs.add,
        onBasmalaLongPress: basmalas.add,
      );
      sheet = tester.getRect(find.byType(SvgPicture).first);
      await tester.longPressAt(
        Offset(sheet.center.dx, sheet.top + sheet.height * 62 / 550),
      );
      expect(basmalas, [3]);
    });

    testWidgets('a screen shorter than the page scrolls it, unspread', (
      tester,
    ) async {
      await pump(
        tester,
        load: (request) async => spreadPicture(request),
        fillWidth: true,
        size: const Size(844, 390),
      );
      final sheet = tester.getRect(find.byType(SvgPicture).first);
      expect(sheet.height, closeTo(sheet.width * 550 / 345, 1));
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });

    testWidgets('a page that scrolls goes down to the ayah selected, and stays '
        'put for one already in view', (tester) async {
      Future<double> offsetWith(int ayah) async {
        await pump(
          tester,
          load: (request) async => spreadPicture(request),
          fillWidth: true,
          size: const Size(844, 390),
          selected: AyahRange.single(AyahRef(2, ayah)),
        );
        await tester.pump(const Duration(milliseconds: 300));
        return tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position
            .pixels;
      }

      // The first two lines are on screen; the rest of the page is not.
      expect(await offsetWith(6), 0);
      expect(await offsetWith(8), greaterThan(0));
    });
  });

  group('the printed page carries its surah, hizb, juz and number', () {
    /// A word of the header or footer, by its words.
    Finder word(String wording) => find.byWidgetPredicate(
      (widget) => widget is MushafPageLabel && widget.label == wording,
    );

    for (final (name, size, fill) in const [
      ('a phone', Size(390, 844), true),
      ('a small phone', Size(360, 640), true),
      ('a page of a spread', Size(597, 834), false),
      ('a phone on its side', Size(844, 390), true),
    ]) {
      testWidgets('around the page, never over it, with the bars away, on '
          '$name', (tester) async {
        await pump(
          tester,
          load: (request) async => spreadPicture(request),
          fillWidth: fill,
          size: size,
          barsAway: true,
        );
        final room = body(tester);
        final frame = tester.getRect(find.byType(SvgPageView));
        final header = tester.getRect(find.byType(MushafPageHeader));
        Rect words(String wording) => tester.getRect(
          find.descendant(of: word(wording), matching: find.byType(RichText)),
        );
        // Page 3: Al-Baqarah, in the first juz. No quarter begins on it,
        // so the hizb is not told.
        for (final wording in ['سورة البقرة', 'الجزء ١', '٣']) {
          expect(word(wording).hitTestable(), findsOneWidget, reason: wording);
        }
        expect(word('الحزب ١'), findsNothing);
        // The words keep to their rows, off the page; only their touch
        // targets reach into its margin.
        for (final wording in ['سورة البقرة', 'الجزء ١']) {
          expect(words(wording).top, greaterThanOrEqualTo(frame.top - 0.01));
          expect(
            words(wording).bottom,
            lessThanOrEqualTo(room.top - AppTokens.readerLabelGap + 0.01),
          );
        }
        expect(
          words('٣').top,
          greaterThanOrEqualTo(room.bottom + AppTokens.readerLabelGap - 0.01),
        );
        expect(words('٣').bottom, lessThanOrEqualTo(frame.bottom + 0.01));
        // The artwork stays in the room left to it; a page taller than the
        // room scrolls inside it.
        final view = tester.getRect(find.byType(SvgPicture).first);
        expect(view.width, lessThanOrEqualTo(room.width + 0.01));
        if (find.byType(SingleChildScrollView).evaluate().isEmpty) {
          expect(view.top, greaterThanOrEqualTo(room.top - 0.01));
          expect(view.bottom, lessThanOrEqualTo(room.bottom + 0.01));
          // The header spans the page, as a printed one does.
          expect(header.width, closeTo(view.width, 1));
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('while the bars show, they step aside', (tester) async {
      await pump(tester, load: (request) async => fixturePicture(request));
      expect(word('الجزء ١'), findsOneWidget);
      expect(word('الجزء ١').hitTestable(), findsNothing);
    });

    testWidgets('a tap between the words shows the bars, as a tap on the '
        'page does', (tester) async {
      var taps = 0;
      await pump(
        tester,
        load: (request) async => fixturePicture(request),
        barsAway: true,
        onTap: () => taps++,
      );
      final header = tester.getRect(find.byType(MushafPageHeader));
      final surah = tester.getRect(word('سورة البقرة'));
      final juz = tester.getRect(word('الجزء ١'));
      // Between the surah (right) and the juz (left).
      await tester.tapAt(
        Offset((surah.left + juz.right) / 2, header.center.dy),
      );
      expect(taps, 1);
    });
  });

  testWidgets('a single page a little too tall for its room is made smaller '
      'to fit, not scrolled', (tester) async {
    await pump(
      tester,
      load: (request) async => spreadPicture(request),
      fillWidth: true,
      size: const Size(360, 604),
    );
    final room = body(tester);
    final sheet = tester.getRect(find.byType(SvgPicture).first);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(sheet.height, closeTo(room.height, 1));
    expect(sheet.width, lessThan(room.width));
    expect(
      sheet.width,
      greaterThanOrEqualTo(room.width * AppTokens.readerFitLeast),
    );
    expect(sheet.center.dx, closeTo(room.center.dx, 1));
  });

  group('a quarter that begins on the page is marked in its margin', () {
    /// Page [page], its first ayah renamed the first of the second quarter
    /// (Al-Baqarah 26), so a quarter begins on its first line.
    SvgPagePicture quarterOn(int page, SvgPageRequest request) {
      final base = fixturePicture(request);
      final start = metadata.rubStarts[1];
      final regions = base.layout.regions;
      return SvgPagePicture(
        page: page,
        ink: base.ink,
        marks: base.marks,
        stretch: base.stretch,
        layout: SvgPageLayout(
          viewBox: base.layout.viewBox,
          regions: [
            AyahRegion(ref: start, rings: regions.first.rings),
            ...regions.skip(1),
          ],
        ),
      );
    }

    for (final locale in const [Locale('ar'), Locale('en')]) {
      testWidgets('beside its line, in the outer margin, in '
          '${locale.languageCode}', (tester) async {
        for (final page in [5, 6]) {
          await pump(
            tester,
            page: page,
            load: (request) async => quarterOn(page, request),
            size: const Size(597, 834),
            locale: locale,
            quarterMarks: true,
          );
          final mark = find.text(rubElHizb);
          expect(mark, findsOneWidget, reason: '$page');
          final sheet = tester.getRect(find.byType(SvgPicture).first);
          final at = tester.getCenter(mark);
          // An odd page is the right-hand one: its outer margin is the
          // right. The sides are the page's, in every language.
          if (page.isOdd) {
            expect(at.dx, greaterThan(sheet.right), reason: '$page');
          } else {
            expect(at.dx, lessThan(sheet.left), reason: '$page');
          }
          // The first line of the fixture's first ayah: 0.75 to 41 of 550.
          final scale = sheet.height / 550;
          expect(
            at.dy,
            closeTo(sheet.top + (0.75 + 41) / 2 * scale, 2),
            reason: '$page',
          );
        }
      });
    }

    testWidgets('not without room beside the page, nor for another reading', (
      tester,
    ) async {
      // A phone: the page fills the width.
      await pump(
        tester,
        page: 5,
        load: (request) async => quarterOn(5, request),
        fillWidth: true,
        quarterMarks: true,
      );
      expect(find.text(rubElHizb), findsNothing);
      // Room, but a reading whose ayahs are numbered its own way.
      await pump(
        tester,
        page: 5,
        load: (request) async => quarterOn(5, request),
        size: const Size(597, 834),
      );
      expect(find.text(rubElHizb), findsNothing);
    });
  });

  testWidgets('offline, a page with no text to stand in says so and points '
      'to the offline download', (tester) async {
    await pump(
      tester,
      load: (_) async => throw const SocketException('offline'),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('لا يوجد إنترنت الآن'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    // It says what is saved, and the button says what to do.
    expect(find.textContaining('الصفحات التي فتحتها من قبل'), findsOneWidget);
    expect(find.text('نزّل الرواية كلها'), findsOneWidget);
  });

  testWidgets('a page with no text to stand in offers the app\'s text, and '
      'says whether it failed offline', (tester) async {
    final asked = <bool>[];
    await pump(
      tester,
      load: (_) async => throw const SocketException('offline'),
      onReadText: asked.add,
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('اقرأ النص المكتوب'));
    await tester.pump();
    expect(asked, [true]);

    await pump(
      tester,
      page: 4,
      load: (page) async => throw PageDownloadException(
        Uri.parse('https://example.test/004.svg'),
        'HTTP 404',
      ),
      onReadText: asked.add,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('من الخادم'), findsOneWidget);
    await tester.tap(find.text('اقرأ النص المكتوب'));
    await tester.pump();
    expect(asked, [true, false]);
  });

  testWidgets('a retry shows the page loading, not the old failure, and '
      'builds the view afresh', (tester) async {
    var calls = 0;
    final second = Completer<SvgPagePicture>();
    await pump(
      tester,
      load: (request) {
        calls++;
        if (calls == 1) {
          return Future.error(const SocketException('offline'));
        }
        return second.future;
      },
    );
    await tester.pump(const Duration(milliseconds: 400));
    final before = tester.element(find.text('إعادة المحاولة'));
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(calls, 2);
    // Loading: no failure on screen while it tries.
    expect(find.text('إعادة المحاولة'), findsNothing);
    expect(find.textContaining('لا يوجد إنترنت الآن'), findsNothing);
    expect(before.mounted, isFalse, reason: 'the failed view was replaced');
    second.complete(fixturePicture((page: 3, stretch: 1000)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SvgPicture), findsNWidgets(2));
  });

  testWidgets('more ways to read on show under a page that failed offline, '
      'and not under one the server refused', (tester) async {
    Widget extras(BuildContext context) => const Text('elsewhere');
    await pump(
      tester,
      load: (_) async => throw const SocketException('offline'),
      offlineExtras: extras,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('elsewhere'), findsOneWidget);
    await pump(
      tester,
      page: 4,
      load: (page) async => throw PageDownloadException(
        Uri.parse('https://example.test/004.svg'),
        'HTTP 404',
      ),
      offlineExtras: extras,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('elsewhere'), findsNothing);
  });

  testWidgets('the failed page fits a short, large-text screen', (
    tester,
  ) async {
    await pump(
      tester,
      size: const Size(320, 480),
      load: (_) async => throw const SocketException('offline'),
      onReadText: (_) {},
    );
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the store\'s own "could not reach the server" reads as '
      'offline too', (tester) async {
    await pump(
      tester,
      load: (_) async => throw PageDownloadException(
        Uri.parse('https://example.test/003.svg'),
        'SocketException',
        unreachable: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('لا يوجد إنترنت الآن'), findsOneWidget);
  });
}
