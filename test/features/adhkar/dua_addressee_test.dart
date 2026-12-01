import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/adhkar/domain/dhikr.dart';

import '../../helpers/adhkar_app.dart';
import '../../helpers/adhkar_fixtures.dart';

const _forHim = 'اللَّهُمَّ اغْفِرْ لَهُ وَارْحَمْهُ';
const _forHer = 'اللَّهُمَّ اغْفِرْ لَهَا وَارْحَمْهَا';

/// One list for the deceased: a dua with words for a woman, from a hadith
/// whose words are quoted, and a dhikr that reads the same for both.
AdhkarCatalog _catalog() => AdhkarCatalog(
  [
    AdhkarCollection(
      id: 'mayyit',
      titles: const {'ar': 'دعاء للمتوفى', 'en': 'Dua for the deceased'},
      icon: AdhkarIcon.janaza,
      group: kDaily,
      entries: [
        const Dhikr(
          order: 1,
          text: _forHim,
          feminineText: _forHer,
          repeat: 1,
          repeatLabel: 'مرة',
          source: 'أخرجه مسلم (963).',
          variant: 0,
          hadithText: 'عن عوف قال سمعته يقول " $_forHim " . رواه مسلم',
        ),
        dhikr(2),
      ],
    ),
  ],
  groups: [kDaily],
);

void main() {
  group('Dhikr.textFor', () {
    const dua = Dhikr(
      order: 1,
      text: 'اللَّهُمَّ اغْفِرْ لَهُ',
      feminineText: 'اللَّهُمَّ اغْفِرْ لَهَا',
      repeat: 1,
      repeatLabel: '',
      source: 'مسلم',
      variant: 0,
    );

    test('gives the words for a man or a woman', () {
      expect(dua.hasFeminine, isTrue);
      expect(dua.textFor(DuaAddressee.man), 'اللَّهُمَّ اغْفِرْ لَهُ');
      expect(dua.textFor(DuaAddressee.woman), 'اللَّهُمَّ اغْفِرْ لَهَا');
    });

    test('a dua with no feminine words reads the same for both', () {
      const plain = Dhikr(
        order: 2,
        text: 'سُبْحَانَ اللَّهِ',
        repeat: 1,
        repeatLabel: '',
        source: 'مسلم',
        variant: 0,
      );
      expect(plain.hasFeminine, isFalse);
      expect(plain.textFor(DuaAddressee.woman), 'سُبْحَانَ اللَّهِ');
    });
  });
  testWidgets('Arabic RTL: a dua for the deceased switches to a woman and '
      'back, and only such a dua offers it', (tester) async {
    await pumpAdhkarApp(tester, catalog: _catalog());
    await openList(tester, id: 'mayyit');
    expect(find.text(_forHim), findsOneWidget);
    // One choice, on the dua that has words for a woman.
    expect(find.text('مذكّر'), findsOneWidget);
    expect(find.text('مؤنّث'), findsOneWidget);
    await tester.tap(find.text('مؤنّث'));
    await tester.pumpAndSettle();
    expect(find.text(_forHer), findsOneWidget);
    expect(find.text(_forHim), findsNothing);
    // The dhikr with no feminine words is unchanged.
    expect(find.text('ذكر 2'), findsOneWidget);
    await tester.tap(find.text('مذكّر'));
    await tester.pumpAndSettle();
    expect(find.text(_forHim), findsOneWidget);
  });

  testWidgets('the evidence shows the quoted words bold, the chain plain', (
    tester,
  ) async {
    await pumpAdhkarApp(tester, catalog: _catalog());
    await openList(tester, id: 'mayyit');
    await tester.tap(find.text('الدليل').first);
    await tester.pumpAndSettle();
    // The hadith, quoted; where it is found is muted under it.
    final hadith = tester
        .widgetList<SelectableText>(find.byType(SelectableText))
        .firstWhere((text) => text.textSpan!.toPlainText().startsWith('عن عوف'))
        .textSpan!;
    final runs = [
      for (final span in hadith.children!.cast<TextSpan>())
        (span.text!, span.style?.fontWeight),
    ];
    expect(runs, [
      ('عن عوف قال سمعته يقول "', null),
      (' $_forHim ', FontWeight.w700),
      ('" . رواه مسلم', null),
    ]);
  });

  for (final (name, locale, size, scale, dark) in [
    ('English, compact', 'en', const Size(320, 640), 1.0, false),
    ('dark, large text', 'ar', const Size(390, 844), 2.0, true),
    ('medium width', 'ar', const Size(700, 1000), 1.0, false),
    ('expanded width', 'en', const Size(1200, 900), 1.0, false),
  ]) {
    testWidgets('the choice lays out: $name', (tester) async {
      await pumpAdhkarApp(
        tester,
        catalog: _catalog(),
        locale: locale,
        size: size,
        textScale: scale,
        theme: dark ? AppTheme.dark : null,
      );
      await openList(tester, id: 'mayyit');
      expect(tester.takeException(), isNull);
      expect(find.text(locale == 'en' ? 'Feminine' : 'مؤنّث'), findsOneWidget);
    });
  }
}
