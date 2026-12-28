import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/ayah_texts_provider.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';
import 'package:mre_quran/features/quran_text/presentation/ayah_range_field.dart';

import '../../helpers/ayah_range_app.dart';

void main() {
  late AyahRange range;

  Future<AyahRangeHarness> open(
    WidgetTester tester,
    AyahRange initial, {
    int limit = 10,
    double textScale = 1,
    Size size = const Size(390, 844),
    String locale = 'ar',
  }) async {
    range = initial;
    return pumpAyahRange(
      tester,
      textScale: textScale,
      size: size,
      locale: Locale(locale),
      home: Consumer(
        builder: (context, ref, _) {
          final text = ref
              .watch(editionTextsProvider(MushafEditions.hafs))
              .value;
          return Scaffold(
            body: text == null
                ? null
                : StatefulBuilder(
                    builder: (context, setState) => SingleChildScrollView(
                      child: AyahRangeField(
                        text: text,
                        range: range,
                        limit: limit,
                        onChanged: (to) => setState(() => range = to),
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }

  Finder ayah(int surah, int ayah) => find.byKey(ValueKey('pick-$surah-$ayah'));
  Finder button(String tip) =>
      find.widgetWithIcon(IconButton, Icons.add).at(tip == 'before' ? 0 : 1);

  testWidgets('more is more and less is less at both ends', (tester) async {
    await open(tester, const AyahRange.single(AyahRef(2, 255)), limit: 3);
    expect(find.text('البقرة ٢٥٥'), findsOneWidget);
    await tester.tap(button('before'));
    await tester.pump();
    await tester.tap(button('after'));
    await tester.pump();
    expect(range, const AyahRange(AyahRef(2, 254), AyahRef(2, 256)));
    // Three is the most here.
    expect(tester.widget<IconButton>(button('after')).onPressed, isNull);
    await tester.tap(find.byTooltip('بدون أول آية'));
    await tester.pump();
    expect(range, const AyahRange(AyahRef(2, 255), AyahRef(2, 256)));
  });

  Future<void> press(
    WidgetTester tester,
    AyahRangeHarness app,
    Finder on,
  ) async {
    await tester.tap(on);
    await app.settle(6);
  }

  testWidgets('each neighbour pressed is added, a chosen one is left out', (
    tester,
  ) async {
    final app = await open(tester, const AyahRange.single(AyahRef(36, 12)));
    await tester.tap(find.byKey(const ValueKey('rangeOpen')));
    await app.settle();
    // It opens where the person was, and what is before it is above.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 260));
    await app.settle(4);
    await press(tester, app, ayah(36, 11));
    await press(tester, app, ayah(36, 10));
    await press(tester, app, ayah(36, 10));
    expect(
      tester.getSemantics(ayah(36, 11)),
      isSemantics(isSelected: true, isButton: true),
    );
    await tester.tap(find.byKey(const ValueKey('rangeDone')));
    await app.settle();
    expect(range, const AyahRange(AyahRef(36, 11), AyahRef(36, 12)));
  });

  testWidgets('an ayah apart takes their place only when agreed', (
    tester,
  ) async {
    final app = await open(
      tester,
      const AyahRange(AyahRef(112, 1), AyahRef(112, 2)),
    );
    await tester.tap(find.byKey(const ValueKey('rangeOpen')));
    await app.settle();
    await press(tester, app, ayah(112, 4));
    await press(tester, app, find.text('الإبقاء على اختياري'));
    expect(
      tester.getSemantics(ayah(112, 1)),
      isSemantics(isSelected: true, isButton: true),
    );
    await press(tester, app, ayah(112, 4));
    await press(tester, app, find.text('اختيار الآية ٤ فقط'));
    await tester.tap(find.byKey(const ValueKey('rangeDone')));
    await app.settle();
    expect(range, const AyahRange.single(AyahRef(112, 4)));
  });

  testWidgets('no more than the limit is added', (tester) async {
    final app = await open(
      tester,
      const AyahRange.single(AyahRef(112, 1)),
      limit: 2,
    );
    await tester.tap(find.byKey(const ValueKey('rangeOpen')));
    await app.settle();
    await press(tester, app, ayah(112, 2));
    await press(tester, app, ayah(112, 3));
    await tester.tap(find.byKey(const ValueKey('rangeDone')));
    await app.settle();
    expect(range, const AyahRange(AyahRef(112, 1), AyahRef(112, 2)));
  });

  for (final (size, scale, locale) in [
    (const Size(360, 640), 2.0, 'ar'),
    (const Size(844, 390), 1.0, 'ar'),
    (const Size(1280, 800), 1.3, 'en'),
  ]) {
    testWidgets('it fits $size $scale $locale', (tester) async {
      final app = await open(
        tester,
        const AyahRange(AyahRef(2, 280), AyahRef(3, 2)),
        size: size,
        textScale: scale,
        locale: locale,
      );
      await tester.tap(find.byKey(const ValueKey('rangeOpen')));
      await app.settle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('rangeDone')), findsOneWidget);
    });
  }
}
