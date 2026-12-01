import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_text/application/ayah_texts_provider.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_texts.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_page_view.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';
import 'package:mre_quran/features/quran_text/domain/quran_text.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_quran_text_source.dart';

void main() {
  late QuranText text;

  setUpAll(() async {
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

  /// Pumps page 2 of the typeset Mushaf in a window of [size].
  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(400, 800),
    Locale locale = const Locale('ar'),
    VoidCallback? onTap,
    ValueChanged<AyahRef>? onAyahTap,
    ValueChanged<AyahRef>? onAyahLongPress,
    ValueChanged<int>? onBasmalaLongPress,
    AyahRange? selected,
    int? selectedBasmala,
    ValueNotifier<bool>? choosing,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final always = ValueNotifier(onAyahTap != null);
    addTearDown(always.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: choosing ?? always,
              builder: (_, on, _) => MushafPageView(
                texts: HafsAyahTexts(text, fontFamily: appQuranFont(text)),
                page: 2,
                fontScale: 1,
                onTap: onTap ?? () {},
                onAyahTap: on ? onAyahTap : null,
                onAyahLongPress: onAyahLongPress,
                onBasmalaLongPress: onBasmalaLongPress,
                selected: selected,
                selectedBasmala: selectedBasmala,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The centre of the first word of the page's ayahs: Al-Baqarah 1.
  Offset firstAyah(WidgetTester tester) {
    final paragraph = tester.renderObject<RenderParagraph>(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().length > 200,
      ),
    );
    final boxes = paragraph.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: 3),
    );
    return paragraph.localToGlobal(boxes.first.toRect().center);
  }

  const first = AyahRef(2, 1);

  for (final locale in [const Locale('ar'), const Locale('en')]) {
    group('${locale.languageCode}: while ayahs are being chosen', () {
      testWidgets('a tap on an ayah goes to it, not to the page', (
        tester,
      ) async {
        final tapped = <AyahRef>[];
        var pageTaps = 0;
        await pump(
          tester,
          locale: locale,
          onTap: () => pageTaps++,
          onAyahTap: tapped.add,
          onAyahLongPress: (_) => fail('a long press while choosing'),
        );
        await tester.tapAt(firstAyah(tester));
        await tester.pump();
        expect(tapped, [first]);
        expect(pageTaps, 0, reason: 'the bars stay as they are');
      });

      testWidgets('a press held on an ayah goes there too', (tester) async {
        final tapped = <AyahRef>[];
        await pump(
          tester,
          locale: locale,
          onAyahTap: tapped.add,
          onAyahLongPress: (_) => fail('a long press while choosing'),
        );
        await tester.longPressAt(firstAyah(tester));
        await tester.pump();
        expect(tapped, [first]);
      });
    });
  }

  testWidgets('otherwise a tap on an ayah is a tap on the page, and a press '
      'held on it opens it', (tester) async {
    final pressed = <AyahRef>[];
    var pageTaps = 0;
    await pump(tester, onTap: () => pageTaps++, onAyahLongPress: pressed.add);
    await tester.tapAt(firstAyah(tester));
    await tester.pump();
    expect(pageTaps, 1);
    await tester.longPressAt(firstAyah(tester));
    await tester.pump();
    expect(pressed, [first]);
  });

  testWidgets('a tap on an ayah flashes it, as on the printed page, and is '
      'still a tap on the page; not with animations off', (tester) async {
    var pageTaps = 0;
    // The ayahs lit on the page: spans with a background.
    int lit() {
      var count = 0;
      for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
        text.text.visitChildren((span) {
          if (span is TextSpan && span.style?.backgroundColor != null) count++;
          return true;
        });
      }
      return count;
    }

    await pump(tester, onTap: () => pageTaps++, onAyahLongPress: (_) {});
    expect(lit(), 0);
    await tester.tapAt(firstAyah(tester));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(lit(), greaterThan(0));
    expect(pageTaps, 1);
    await tester.pumpAndSettle();
    expect(lit(), 0);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    await tester.tapAt(firstAyah(tester));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(lit(), 0);
    expect(pageTaps, 2);
  });

  testWidgets('a basmala is held and highlighted on its own, never with its '
      'surah\'s first ayah', (tester) async {
    final ayahs = <AyahRef>[];
    final basmalas = <int>[];
    Color? highlight() => tester
        .widget<Text>(find.text(text.mushafBasmala))
        .style
        ?.backgroundColor;

    await pump(
      tester,
      onAyahLongPress: ayahs.add,
      onBasmalaLongPress: basmalas.add,
      selected: const AyahRange.single(first),
    );
    expect(highlight(), isNull);
    await tester.longPress(find.text(text.mushafBasmala));
    await tester.pump();
    expect(basmalas, [2]);
    expect(ayahs, isEmpty);

    await pump(tester, selectedBasmala: 2);
    expect(highlight(), isNotNull);
  });

  testWidgets('choosing starting and ending changes what a press does', (
    tester,
  ) async {
    final tapped = <AyahRef>[];
    final pressed = <AyahRef>[];
    final choosing = ValueNotifier(false);
    addTearDown(choosing.dispose);
    await pump(
      tester,
      choosing: choosing,
      onAyahTap: tapped.add,
      onAyahLongPress: pressed.add,
    );
    await tester.tapAt(firstAyah(tester));
    await tester.pump();
    expect(tapped, isEmpty);
    choosing.value = true;
    await tester.pumpAndSettle();
    await tester.tapAt(firstAyah(tester));
    await tester.pump();
    expect(tapped, [first]);
    choosing.value = false;
    await tester.pumpAndSettle();
    await tester.longPressAt(firstAyah(tester));
    await tester.pump();
    expect(pressed, [first]);
    expect(tapped, hasLength(1));
  });

  /// The size the page's ayahs are set in.
  double fontSize(WidgetTester tester) => tester
      .widget<RichText>(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().length > 200,
        ),
      )
      .text
      .style!
      .fontSize!;

  testWidgets('the text is fitted again when its room changes', (tester) async {
    await pump(tester, size: const Size(400, 800));
    final small = fontSize(tester);
    await pump(tester, size: const Size(800, 1600));
    expect(fontSize(tester), greaterThan(small));
    await pump(tester, size: const Size(400, 800));
    expect(fontSize(tester), small);
  });
}
