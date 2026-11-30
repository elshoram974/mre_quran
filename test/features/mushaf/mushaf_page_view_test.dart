import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_page_view.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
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
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(
            body: MushafPageView(
              text: text,
              page: 2,
              fontScale: 1,
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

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
