import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/search/search_folding.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_source.dart';
import 'package:mre_quran/features/quran_text/data/kfgqpc_hafs_parser.dart';
import 'package:mre_quran/features/quran_text/data/quran_text_source.dart';

/// [code] as a one-character string, so invisible characters stay visible
/// in the source.
String _char(int code) => String.fromCharCode(code);

void main() {
  final lrm = _char(0x200E);

  group('foldForSearch', () {
    test('removes tashkeel, Quranic marks, and tatweel', () {
      expect(foldForSearch('الرَّحْمَٰنِ'), 'الرحمن');
      expect(foldForSearch('ٱلۡحَمۡدُ لِلَّهِ'), 'الحمد لله');
      // Small high letters and pause marks leave nothing behind.
      expect(foldForSearch('رَيۡبَۛ فِيهِۛ'), 'ريب فيه');
      expect(foldForSearch('يَسۡتَحۡيِۦٓ'), 'يستحي');
      expect(foldForSearch('الـلـه'), 'الله');
    });

    test('removes zero-width and direction marks inside and between words', () {
      expect(foldForSearch('دوني $lrmوكيلا'), 'دوني وكيلا');
      expect(foldForSearch('احكم $lrm بالحق'), 'احكم بالحق');
      expect(foldForSearch('يا$lrmليتها'), 'ياليتها');
      for (final mark in [
        0x00AD, // soft hyphen
        0x061C, // Arabic letter mark
        0x200B, // zero-width space
        0x200C, // zero-width non-joiner
        0x200D, // zero-width joiner
        0x200E, // left-to-right mark
        0x200F, // right-to-left mark
        0x202B, // right-to-left embedding
        0x2067, // right-to-left isolate
        0xFEFF, // byte-order mark
      ]) {
        expect(
          foldForSearch('كتا${_char(mark)}ب'),
          'كتاب',
          reason: mark.toRadixString(16),
        );
      }
    });

    test('unifies alef forms', () {
      for (final alef in ['أ', 'إ', 'آ', 'ٱ', 'ا']) {
        expect(foldForSearch('$alefمر'), 'امر', reason: alef);
      }
    });

    test('unifies ya, hamza seats, and ta marbuta', () {
      expect(foldForSearch('على'), 'علي');
      expect(foldForSearch('مائدة'), 'مايده');
      expect(foldForSearch('مؤمن'), 'مومن');
      expect(foldForSearch('رحمة'), foldForSearch('رحمه'));
    });

    test('folds Persian and Urdu letter forms to Arabic', () {
      // Persian yeh and Urdu yeh barree.
      expect(foldForSearch('عل${_char(0x06CC)}'), 'علي');
      expect(foldForSearch(_char(0x06D2)), 'ي');
      // Persian keheh and Sindhi swash kaf.
      expect(foldForSearch('${_char(0x06A9)}تاب'), 'كتاب');
      expect(foldForSearch(_char(0x06AA)), 'ك');
      // Urdu heh goal and heh doachashmee, teh marbuta goal, Kurdish ae.
      for (final heh in [0x06C1, 0x06BE, 0x06C3, 0x06D5]) {
        expect(
          foldForSearch('الل${_char(heh)}'),
          'الله',
          reason: heh.toRadixString(16),
        );
      }
    });

    test('turns Arabic-Indic and Persian digits into Latin digits', () {
      expect(foldForSearch('٢٥٥'), '255');
      expect(foldForSearch('۱۲'), '12');
      expect(foldForSearch('٠١٢٣٤٥٦٧٨٩'), '0123456789');
    });

    test('puts Latin letters in lower case', () {
      expect(foldForSearch('Al-Baqara'), 'al baqara');
      expect(foldForSearch('ÉTÉ'), 'été');
    });

    test('reads punctuation and symbols as one space between words', () {
      expect(foldForSearch('  a،b  '), 'a b');
      expect(foldForSearch('2:255'), '2 255');
      expect(foldForSearch("Al-An'aam"), 'al an aam');
      expect(foldForSearch('الله، ربنا؛ لا؟'), 'الله ربنا لا');
      // The rub el hizb sign and the no-break space after it.
      expect(foldForSearch('۞${_char(0x00A0)}إن'), 'ان');
      expect(foldForSearch('كلمة\n\tأخرى'), 'كلمه اخري');
      expect(foldForSearch(' ، '), '');
      expect(foldForSearch(''), '');
    });
  });

  group('FoldedText', () {
    test('leads each folded character back to its source', () {
      const source = 'ٱلۡحَمۡدُ لِلَّهِ';
      final folded = FoldedText.of(source);
      expect(folded.text, 'الحمد لله');
      expect(folded.origin, hasLength(folded.text.length));
      for (var i = 0; i < folded.text.length; i++) {
        expect(
          foldForSearch(source[folded.origin[i]]),
          folded.text[i].trim(),
          reason: 'character $i',
        );
      }
      // The space between the words is the source's space.
      expect(source[folded.origin[folded.text.indexOf(' ')]], ' ');
    });

    test('origins only grow', () {
      final folded = FoldedText.of('  بِسۡمِ ٱللَّهِ،  ٱلرَّحۡمَٰنِ  ');
      for (var i = 1; i < folded.origin.length; i++) {
        expect(folded.origin[i], greaterThan(folded.origin[i - 1]));
      }
    });
  });

  test('the five direction marks in the Complex’s plain spelling go', () {
    final metadata = QuranMetadataParser.parse(
      File(QuranMetadataSource.assetPath).readAsStringSync(),
    );
    final rows = KfgqpcHafsParser.parse(
      File(QuranTextSource.mushafAsset).readAsStringSync(),
      [for (final surah in metadata.surahs) surah.ayahCount],
    );
    final marked = [
      for (var i = 0; i < rows.plain.length; i++)
        if (rows.plain[i].contains(lrm)) i,
    ];
    // 17:2, 19:31, 21:112, 69:27, 77:26.
    expect(marked, hasLength(5));
    for (final i in marked) {
      final key = foldForSearch(rows.plain[i]);
      expect(key.contains(lrm), isFalse);
      expect(key.contains('  '), isFalse);
    }
  });
}
