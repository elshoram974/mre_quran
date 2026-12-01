import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_text/application/asbab_provider.dart';
import 'package:mre_quran/features/quran_text/domain/asbab_layout.dart';

String _joined(List<AsbabParagraph> paragraphs) =>
    paragraphs.map((paragraph) => paragraph.text).join('\n\n');

void main() {
  test('a chain leads to the narration; the citation and the heading are '
      'told apart', () {
    const text =
        'قوله تعالى: ﴿الۤمۤ * ذَلِكَ ٱلْكِتَابُ﴾. [١-٢].\n\n'
        'أخبرنا أبو عثمان، حدَّثنا شِبْل، عن مجاهد قال:\n\n'
        'أربع آيات من أول هذه السورة نزلت في المؤمنين.\n\n'
        'رواه مسلم عن أبي بكر بن أبي شيبة.\n\n'
        'وقال قتادة: نزلت في المنافقين.';
    final paragraphs = asbabParagraphs(text);
    expect(paragraphs.map((paragraph) => paragraph.layer), const [
      AsbabLayer.prose,
      AsbabLayer.chain,
      AsbabLayer.narration,
      AsbabLayer.citation,
      AsbabLayer.prose,
    ]);
    expect(_joined(paragraphs), text);
  });

  test('a chain that does not end in a colon tells the narration itself', () {
    const text = 'أخبرنا أبو بكر عن ابن عباس قال: نزلت في الأنصار.';
    expect(asbabParagraphs(text).single.layer, AsbabLayer.prose);
  });

  test('a paragraph that ends in a colon leads to a narration too', () {
    final layers = asbabParagraphs('قال ابن عباس:\n\nنزلت في ثقيف.')
        .map((paragraph) => paragraph.layer);
    expect(layers, const [AsbabLayer.prose, AsbabLayer.narration]);
  });

  test('every bundled passage is laid out whole, and some in each layer', () {
    final asbab = decodeAsbab(File(AsbabAsset.path).readAsBytesSync());
    final ayahs = [
      for (var surah = 1; surah <= 114; surah++) ...asbab.inSurah(surah),
    ];
    final seen = <AsbabLayer>{};
    for (final passage in asbab.passages(ayahs)) {
      final paragraphs = asbabParagraphs(passage.text);
      expect(_joined(paragraphs), passage.text);
      seen.addAll(paragraphs.map((paragraph) => paragraph.layer));
    }
    expect(seen, AsbabLayer.values.toSet());
  });
}
