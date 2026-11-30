import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/search/search_folding.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_source.dart';
import 'package:mre_quran/features/quran_index/domain/index_search.dart';

void main() {
  final metadata = QuranMetadataParser.parse(
    File(QuranMetadataSource.assetPath).readAsStringSync(),
  );
  final searcher = IndexSearcher(metadata);

  group('foldForSearch', () {
    test('ignores diacritics and unifies letter forms', () {
      expect(foldForSearch('الرَّحْمَٰن'), foldForSearch('الرحمن'));
      expect(foldForSearch('أحمد'), foldForSearch('احمد'));
      expect(foldForSearch('مائدة'), foldForSearch('مايدة'));
    });

    test('maps Arabic-Indic digits to Latin', () {
      expect(foldForSearch('٢٥'), '25');
      expect(foldForSearch('۱۲'), '12');
    });
  });

  group('searchSurahs', () {
    test('empty query returns everything', () {
      expect(searcher.surahs('  '), hasLength(114));
    });

    test('finds by Arabic name without diacritics', () {
      final names = searcher.surahs('بقره').map((s) => s.number);
      expect(names, contains(2));
    });

    test('finds by transliteration, English name, and number', () {
      expect(searcher.surahs('faatiha').single.number, 1);
      expect(searcher.surahs('the cow').single.number, 2);
      expect(searcher.surahs('36').single.number, 36);
    });
  });

  test('searchJuzs finds by number', () {
    expect(searcher.juzs('3').map((j) => j.number), contains(3));
    expect(searcher.juzs(''), hasLength(30));
    expect(searcher.hizbs(''), hasLength(60));
    expect(searcher.hizbs('5').map((h) => h.number), [5]);
    expect(searcher.hizbs('٥').map((h) => h.number), [5]);
    // By the surah a hizb begins in: only Al-Fatiha's own begins at 1:1.
    expect(searcher.hizbs('الفاتحة').map((h) => h.number), [1]);
    expect(searcher.hizbs('zzzz'), isEmpty);
    expect(searcher.sajdas(''), hasLength(15));
    expect(searcher.sajdas('٥').map((s) => s.number), [5]);
    expect(searcher.sajdas('الحج').map((s) => (s.surah, s.ayah)), [
      (22, 18),
      (22, 77),
    ]);
    expect(searcher.sajdas('zzzz'), isEmpty);
  });
}
