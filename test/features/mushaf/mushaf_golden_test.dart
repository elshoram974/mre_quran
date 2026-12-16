import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_text/application/ayah_texts_provider.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_texts.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/mushaf/application/reader_immersive_provider.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_page_view.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/quran_text/domain/quran_text.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_quran_text_source.dart';
import '../../helpers/quran_fonts.dart';

/// Golden pages from the plan: 1, 2, 42 (Ayat al-Kursi), and 604, in light
/// and dark. Rendered in the King Fahd Complex script with its bundled font;
/// Amiri Quran draws the surah banner and the words around the page.
void main() {
  late QuranText text;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadQuranFonts(mushafScript: true);
    final metadata = QuranMetadataParser.parse(
      File('assets/quran/quran-data.xml').readAsStringSync(),
    );
    final data = await FakeQuranTextSource().load([
      for (final s in metadata.surahs) s.ayahCount,
    ]);
    text = QuranText(
      metadata: metadata,
      uthmani: data.uthmani,
      clean: data.clean,
      basmala: data.basmala,
      prefixed: data.prefixed,
      mushaf: data.mushaf,
      marks: data.marks,
    );
  });

  for (final locale in [const Locale('ar'), const Locale('en')]) {
    testWidgets(
      'selected ayah scrolls into view and remains manually scrollable in ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(360, 320);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final selection = ValueNotifier<AyahRange?>(null);
        addTearDown(selection.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: Scaffold(
              body: ValueListenableBuilder<AyahRange?>(
                valueListenable: selection,
                builder: (_, selected, _) => MushafPageView(
                  texts: HafsAyahTexts(text, fontFamily: appQuranFont(text)),
                  page: 42,
                  fontScale: 2,
                  onTap: () {},
                  framed: false,
                  selected: selected,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        selection.value = AyahRange.single(text.pageAyahs(42).last.ref);
        await tester.pumpAndSettle();
        final scroll = tester.widget<SingleChildScrollView>(
          find.byType(SingleChildScrollView),
        );
        expect(scroll.controller!.offset, greaterThan(0));
        final before = scroll.controller!.offset;
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, 200),
        );
        await tester.pumpAndSettle();
        expect(scroll.controller!.offset, lessThan(before));
      },
    );
  }

  for (final (width, page) in [
    (430.0, 1),
    (430.0, 604),
    (360.0, 604),
    (780.0, 604),
    (430.0, 50),
  ]) {
    testWidgets('page $page at $width wide: a surah\'s last line stands in '
        'the middle, and no ayah\'s number opens a line', (tester) async {
      tester.view.physicalSize = Size(width, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: Scaffold(
              body: MushafPageView(
                texts: HafsAyahTexts(text, fontFamily: appQuranFont(text)),
                page: page,
                fontScale: 1,
                onTap: () {},
                framed: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final texts = find.descendant(
        of: find.byType(MushafPageView),
        matching: find.byType(RichText),
      );
      final paragraphs = tester
          .widgetList<RichText>(texts)
          .where(
            (text) =>
                text.textAlign == TextAlign.justify &&
                text.text.toPlainText().length > 40,
          )
          .toList();
      expect(paragraphs, isNotEmpty);
      // Each ayah's number (a span read out as its number) stays on the
      // line of the word before it.
      for (final paragraph in paragraphs) {
        final width = tester.getSize(find.byWidget(paragraph)).width;
        final painter = TextPainter(
          text: paragraph.text,
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
        )..layout(maxWidth: width);
        var at = 0;
        paragraph.text.visitChildren((span) {
          final length = span.toPlainText(includeSemanticsLabels: false).length;
          if (span is TextSpan && span.semanticsLabel != null) {
            expect(
              painter.getLineBoundary(TextPosition(offset: at)).start,
              isNot(at),
              reason: 'the number at $at opens a line',
            );
          }
          at += length;
          return true;
        });
        painter.dispose();
      }
      // A surah's last line is set over its paragraph's, centred, on one
      // line, at its foot.
      final lasts = tester
          .widgetList<RichText>(texts)
          .where((text) => text.textAlign == TextAlign.center)
          .where((text) => text.text.toPlainText().length > 6)
          .toList();
      var centred = 0;
      for (final last in lasts) {
        // The basmala is centred too, but stands alone.
        final stacks = find.ancestor(
          of: find.byWidget(last),
          matching: find.byType(Stack),
        );
        if (stacks.evaluate().isEmpty) continue;
        final box = tester.getRect(find.byWidget(last));
        final stack = tester.getRect(stacks.first);
        final painter = TextPainter(
          text: last.text,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
        )..layout(maxWidth: box.width);
        if (painter.computeLineMetrics().length != 1) {
          painter.dispose();
          continue;
        }
        painter.dispose();
        centred++;
        expect(box.width, stack.width);
        expect(box.bottom, stack.bottom);
      }
      // Al-Fatiha ends on page 1; three surahs end on page 604.
      if (page == 1) expect(centred, 1);
      if (page == 604) expect(centred, greaterThanOrEqualTo(2));
      expect(tester.takeException(), isNull);
    });
  }

  for (final page in [1, 2, 42, 604]) {
    for (final (name, theme) in [
      ('light', AppTheme.light),
      ('dark', AppTheme.dark),
    ]) {
      testWidgets('page $page, $name', (tester) async {
        tester.view.physicalSize = const Size(430 * 2, 760 * 2);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final container = ProviderContainer();
        addTearDown(container.dispose);
        // The page's labels show while the floating bars are away.
        container.read(readerImmersiveProvider.notifier).toggle();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: theme,
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: appLocalizationsDelegates,
              home: Scaffold(
                body: MushafPageView(
                  texts: HafsAyahTexts(text, fontFamily: appQuranFont(text)),
                  page: page,
                  fontScale: 1,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MushafPageView),
          matchesGoldenFile('goldens/page_${page}_$name.png'),
        );
        // Compared only where the images were drawn (macOS): CI leaves them
        // out.
      }, tags: 'golden');
    }
  }
}
