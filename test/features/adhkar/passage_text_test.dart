import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhkar/application/passage_text.dart';
import 'package:mre_quran/features/adhkar/domain/quran_passage.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/domain/quran_text.dart';

import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';

QuranPassage _passage(List<(int, int, int)> spans, {bool recited = true}) =>
    QuranPassage(
      recited: recited,
      spans: [
        for (final (surah, from, to) in spans)
          AyahSpan(surah: surah, from: from, to: to),
      ],
    );

void main() {
  late QuranText text;

  setUpAll(() async {
    final container = ProviderContainer(
      overrides: [
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
      ],
    );
    text = await container.read(quranTextProvider.future);
  });

  test('the ayahs are in the Mushaf script, not the plain Uthmani text', () {
    final result = composePassage(_passage([(2, 255, 255)]), text);
    expect(text.hasMushafScript, isTrue);
    expect(result, contains(text.mushaf(const AyahRef(2, 255))));
    expect(result, isNot(contains(text.uthmani(const AyahRef(2, 255)))));
  });

  test('a mid-surah ayah has no basmala and no brackets', () {
    final result = composePassage(_passage([(2, 255, 255)]), text);
    // An ayah from inside a surah: the isti'adha, then the ayah, as in the
    // Mushaf: no quotation brackets around a recitation.
    expect(result.startsWith(Recitation.istiadha), isTrue);
    expect(result, contains('\n${text.mushaf(const AyahRef(2, 255))}'));
    expect(result, isNot(contains('﴿')));
    expect(result, isNot(contains(text.mushafBasmala)));
    expect(result, contains(text.mushaf(const AyahRef(2, 255))));
  });

  test(
    'a recited passage starts with the isti\'adha, once, wherever it is',
    () {
      for (final spans in [
        [(2, 255, 255)],
        [(112, 1, 4), (113, 1, 5), (114, 1, 6)],
        [(1, 1, 7)],
      ]) {
        final result = composePassage(_passage(spans), text);
        expect(
          result.startsWith(Recitation.istiadha),
          isTrue,
          reason: '$spans',
        );
        expect(Recitation.istiadha.allMatches(result), hasLength(1));
      }
    },
  );

  test('a surah from its beginning has the basmala after the isti\'adha', () {
    final result = composePassage(_passage([(112, 1, 4)]), text);
    expect(result.startsWith(Recitation.istiadha), isTrue);
    expect(
      result.indexOf(text.mushafBasmala),
      greaterThan(Recitation.istiadha.length),
    );
    // The ayah that ends a surah opens nothing: no basmala.
    final ayat = composePassage(_passage([(18, 101, 110)]), text);
    expect(ayat.startsWith(Recitation.istiadha), isTrue);
    expect(ayat, isNot(contains(text.mushafBasmala)));
    // Al-Kahf 1 opens its surah: basmala.
    expect(
      composePassage(_passage([(18, 1, 10)]), text),
      contains(text.mushafBasmala),
    );
  });

  test('an ayah said as a supplication has neither formula', () {
    for (final spans in [
      [(2, 201, 201)],
      [(2, 127, 128)],
      [(112, 1, 4)],
    ]) {
      final result = composePassage(_passage(spans, recited: false), text);
      expect(result, isNot(contains(Recitation.istiadha)), reason: '$spans');
      expect(result, isNot(contains(text.mushafBasmala)), reason: '$spans');
      expect(
        passageParts(
          _passage(spans, recited: false),
          text,
        ).whereType<PassageFormula>(),
        isEmpty,
      );
    }
  });

  test('a surah opening gets its basmala, each time', () {
    final result = composePassage(
      _passage([(112, 1, 4), (113, 1, 5), (114, 1, 6)]),
      text,
    );
    expect(text.mushafBasmala.allMatches(result), hasLength(3));
    expect(result.startsWith(Recitation.istiadha), isTrue);
  });

  test('a range of ayahs is one run, each ayah numbered', () {
    final parts = passageParts(_passage([(2, 285, 286)]), text);
    final ayahs = parts.whereType<PassageAyahs>().single.ayahs;
    expect(ayahs.map((ayah) => ayah.ref), const [
      AyahRef(2, 285),
      AyahRef(2, 286),
    ]);
    expect(ayahs.first.words, text.mushaf(const AyahRef(2, 285)));
    expect(parts.whereType<PassageSurahTitle>(), isEmpty);
  });

  test('several surahs in one dhikr each come under their own name', () {
    final parts = passageParts(
      _passage([(112, 1, 4), (113, 1, 5), (114, 1, 6)]),
      text,
    );
    expect(
      [
        for (final part in parts)
          switch (part) {
            PassageFormula() => 'formula',
            PassageSurahTitle(:final surah) => 'title $surah',
            PassageAyahs(:final ayahs) => 'ayahs ${ayahs.length}',
          },
      ],
      [
        'formula',
        'title 112',
        'formula',
        'ayahs 4',
        'title 113',
        'formula',
        'ayahs 5',
        'title 114',
        'formula',
        'ayahs 6',
      ],
    );
    expect(
      parts.whereType<PassageSurahTitle>().first.title,
      'سورة ${text.metadata.surah(112).arabicName}',
    );
  });

  test('without the Mushaf script the number sits in the end-of-ayah sign', () {
    final refs = [
      for (final (index, surah) in text.metadata.surahs.indexed)
        for (var ayah = 1; ayah <= surah.ayahCount; ayah++)
          AyahRef(index + 1, ayah),
    ];
    final plain = QuranText(
      metadata: text.metadata,
      uthmani: [for (final ref in refs) text.uthmani(ref)],
      clean: [for (final ref in refs) text.clean(ref)],
      basmala: text.basmala,
      prefixed: [for (final _ in refs) false],
    );
    expect(plain.hasMushafScript, isFalse);
    expect(ayahMark(plain, const AyahRef(113, 5)), '\u06DD٥');
    expect(ayahMark(plain, const AyahRef(2, 255)), '\u06DD٢٥٥');
    // With the Mushaf script, the font's own ornament.
    expect(
      ayahMark(text, const AyahRef(113, 1)),
      text.mark(const AyahRef(113, 1)),
    );
  });

  test('each ayah ends with its own number, tied to its last word', () {
    final result = composePassage(_passage([(113, 1, 5)]), text);
    for (var ayah = 1; ayah <= 5; ayah++) {
      final ref = AyahRef(113, ayah);
      expect(
        result,
        contains('${text.mushaf(ref)}\u00A0${text.mark(ref)}'),
        reason: '113:$ayah',
      );
    }
    // The last ayah's number closes the passage.
    expect(result, endsWith(text.mark(const AyahRef(113, 5))!));
    // 2:286, whose number the source writes as two glyphs, is one number.
    expect(
      composePassage(_passage([(2, 286, 286)]), text),
      endsWith('\u00A0٢٨٦'),
    );
  });

  test('Al-Fatiha and At-Tawba get no extra basmala', () {
    expect(text.hasBasmala(1), isFalse);
    expect(text.hasBasmala(9), isFalse);
    expect(
      composePassage(_passage([(9, 1, 1)]), text),
      isNot(contains(text.mushafBasmala)),
    );
    // Al-Fatiha's basmala is its own first ayah, so it is there once.
    final fatiha = composePassage(_passage([(1, 1, 7)]), text);
    expect(text.mushafBasmala.allMatches(fatiha), hasLength(1));
  });

  test('describes spans by surah name and ayah numbers', () {
    String digits(int n) => '$n';
    final name2 = text.metadata.surah(2).arabicName;
    expect(
      describePassage(_passage([(2, 255, 255)]), text, digits, 'ar'),
      '$name2 255',
    );
    expect(
      describePassage(_passage([(2, 285, 286)]), text, digits, 'ar'),
      '$name2 285–286',
    );
  });

  test('names the surah in the app\'s language', () {
    String digits(int n) => '$n';
    final surah = text.metadata.surah(2);
    expect(
      describePassage(
        _passage([(2, 255, 255), (2, 285, 286)]),
        text,
        digits,
        'en',
      ),
      '${surah.transliteration} 255, ${surah.transliteration} 285–286',
    );
  });
}
