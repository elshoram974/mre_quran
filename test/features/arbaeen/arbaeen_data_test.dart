import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/arbaeen/application/arbaeen_providers.dart';
import 'package:mre_quran/features/arbaeen/application/arbaeen_search.dart';
import 'package:mre_quran/features/arbaeen/data/arbaeen_parser.dart';
import 'package:mre_quran/features/arbaeen/data/arbaeen_repository.dart';
import 'package:mre_quran/features/arbaeen/data/arbaeen_source.dart';
import 'package:mre_quran/features/arbaeen/domain/arbaeen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}

Hadith _hadith(String spoken, {int number = 1}) => Hadith(
  number: number,
  lead: 'عَنْ فُلَانٍ',
  spoken: spoken,
  takhrij: 'رَوَاهُ مُسْلِمٌ',
);

void main() {
  group('the bundled book', () {
    late ArbaeenBook book;

    setUpAll(() async {
      book = await ArbaeenSource(bundle: _DiskBundle()).load();
    });

    test('is the file the checksum names, with forty-two hadith', () {
      final bytes = File(ArbaeenSource.assetPath).readAsBytesSync();
      expect(sha256.convert(bytes).toString(), ArbaeenSource.sha256Hex);
      expect(book.hadiths, hasLength(ArbaeenBook.count));
      expect(
        [for (final h in book.hadiths) h.number],
        [for (var n = 1; n <= ArbaeenBook.count; n++) n],
      );
    });

    test('gives every hadith its narrator, its words and its takhrij', () {
      for (final hadith in book.hadiths) {
        expect(hadith.lead, startsWith('عَنْ'), reason: '${hadith.number}');
        expect(hadith.spoken.length, greaterThan(15));
        expect(hadith.takhrij, isNotEmpty);
        expect(hadith.opening(), isNotEmpty);
        expect(hadith.phrases, isNotEmpty);
      }
    });

    test('opens each hadith with the words it is known by', () {
      expect(book.byNumber(1)!.opening(), 'إنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ');
      expect(book.byNumber(7)!.opening(), 'الدِّينُ النَّصِيحَةُ');
      expect(book.byNumber(32)!.opening(), 'لَا ضَرَرَ وَلَا ضِرَارَ');
    });

    test('keeps the text of the edition whole: the parts make it again', () {
      // Hadith 3 in the edition, once the line breaks are gone.
      final third = book.byNumber(3)!;
      expect(third.text, contains('بُنِيَ الْإِسْلَامُ عَلَى خَمْسٍ'));
      expect(third.text.indexOf(third.lead), 0);
      expect(third.takhrij, contains('الْبُخَارِيُّ'));
    });

    test('is found by the words of a hadith, whatever the tashkeel', () {
      expect(
        searchHadith(book, 'انما الاعمال بالنيات').map((h) => h.number),
        contains(1),
      );
      expect(
        searchHadith(book, 'لا ضرر ولا ضرار').map((h) => h.number),
        contains(32),
      );
      expect(searchHadith(book, 'كلمة لا توجد في الكتاب أبدا'), isEmpty);
      expect(searchHadith(book, '   '), isEmpty);
    });

    test('is refused when one byte is changed', () {
      final bytes = File(ArbaeenSource.assetPath).readAsBytesSync();
      final changed = Uint8List.fromList([...bytes, 0x20]);
      expect(
        () => ArbaeenSource.decode(changed),
        throwsA(isA<ArbaeenIntegrityException>()),
      );
    });
  });

  group('the parser', () {
    String file(List<Map<String, Object?>> hadiths) =>
        jsonEncode({'schema': 1, 'hadiths': hadiths});

    List<Map<String, Object?>> whole() => [
      for (var n = 1; n <= ArbaeenBook.count; n++)
        {'number': n, 'lead': 'عَنْ', 'spoken': 'كلام', 'takhrij': 'رواه'},
    ];

    test('reads a whole book', () {
      expect(
        ArbaeenParser.parse(file(whole())).hadiths,
        hasLength(ArbaeenBook.count),
      );
    });

    test('refuses a book of the wrong size, order or schema', () {
      expect(
        () => ArbaeenParser.parse(file(whole().take(41).toList())),
        throwsFormatException,
      );
      final shuffled = whole().reversed.toList();
      expect(() => ArbaeenParser.parse(file(shuffled)), throwsFormatException);
      expect(
        () => ArbaeenParser.parse(
          jsonEncode({'schema': 2, 'hadiths': <Object?>[]}),
        ),
        throwsFormatException,
      );
    });

    test('refuses a hadith with a part missing', () {
      final broken = whole()..[4]['takhrij'] = '';
      expect(() => ArbaeenParser.parse(file(broken)), throwsFormatException);
    });
  });

  group('a hadith', () {
    test('is told by its first words, up to the first stop', () {
      expect(
        _hadith(
          'إنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ',
        ).opening(),
        'إنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ',
      );
    });

    test(
      'goes on past a stop that comes too soon, and stops at seven words',
      () {
        expect(
          _hadith('يَا غُلَامِ! إنِّي أُعَلِّمُك كَلِمَاتٍ: احْفَظْ').opening(),
          'يَا غُلَامِ إنِّي أُعَلِّمُك كَلِمَاتٍ',
        );
        expect(
          _hadith('أ ب ج د هـ و ز ح ط ي ك ل').opening(),
          'أ ب ج د هـ و ز…',
        );
      },
    );

    test('ignores the quotation mark that opens the words', () {
      expect(
        _hadith('"لَا ضَرَرَ وَلَا ضِرَارَ".').opening(),
        'لَا ضَرَرَ وَلَا ضِرَارَ',
      );
    });

    test('is learnt in parts that end at a stop, none of a single word', () {
      final parts = _hadith(
        'الدِّينُ النَّصِيحَةُ. قُلْنَا: لِمَنْ؟ قَالَ: لِلَّهِ، وَلِكِتَابِهِ',
      ).phrases;
      expect(parts.every((part) => part.split(' ').length >= 2), isTrue);
      expect(parts.first, 'الدِّينُ النَّصِيحَةُ.');
      expect(parts.join(' ').replaceAll(' ', ''), contains('وَلِكِتَابِهِ'));
    });

    test('cuts a long piece into parts of about six words', () {
      final parts = _hadith('${List.filled(13, 'كلمة').join(' ')}.').phrases;
      expect(parts, hasLength(2));
      expect(parts.every((part) => part.split(' ').length <= 7), isTrue);
    });

    test('is never opened with a cut blessing', () {
      expect(
        _hadith(
          'بَيْنَمَا نَحْنُ جُلُوسٌ عِنْدَ رَسُولِ اللَّهِ صلى الله عليه وسلم',
        ).opening(),
        'بَيْنَمَا نَحْنُ جُلُوسٌ عِنْدَ رَسُولِ اللَّهِ…',
      );
    });

    test('is copied with its three parts in order', () {
      expect(_hadith('كلام').text, 'عَنْ فُلَانٍ كلام رَوَاهُ مُسْلِمٌ');
    });
  });

  group('the hadith of the day', () {
    test('is one a calendar day, in order, round the book', () {
      final first = hadithOfTheDay(DateTime(2026, 12, 17));
      expect(hadithOfTheDay(DateTime(2026, 12, 17, 23, 59)), first);
      expect(hadithOfTheDay(DateTime(2026, 12, 18)), first % 42 + 1);
      var day = DateTime(2026, 12, 17);
      final seen = <int>{};
      for (var i = 0; i < 42; i++) {
        seen.add(hadithOfTheDay(day));
        day = DateTime(day.year, day.month, day.day + 1);
      }
      expect(seen, hasLength(42));
    });

    test('does not skip or repeat a day when the clocks change', () {
      // Egypt moves its clocks at midnight: the day after is still the next.
      final before = hadithOfTheDay(DateTime(2026, 4, 23, 12));
      expect(hadithOfTheDay(DateTime(2026, 4, 24, 12)), before % 42 + 1);
    });
  });

  group('the progress', () {
    late LocalArbaeenRepository repository;

    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      repository = LocalArbaeenRepository(SharedPreferencesAsync());
    });

    test(
      'starts empty, then keeps what was learnt and where it stopped',
      () async {
        expect((await repository.load()).memorised, isEmpty);
        expect((await repository.load()).last, isNull);
        await repository.save(
          const ArbaeenProgress(memorised: {1, 5, 42}, last: 7),
        );
        final back = await repository.load();
        expect(back.memorised, {1, 5, 42});
        expect(back.last, 7);
      },
    );

    test('leaves out a number that is not in the book', () async {
      await SharedPreferencesAsync().setStringList('arbaeen.memorised', [
        '3',
        '0',
        '43',
        'x',
      ]);
      await SharedPreferencesAsync().setInt('arbaeen.last', 99);
      final back = await repository.load();
      expect(back.memorised, {3});
      expect(back.last, isNull);
    });

    test('is marked, unmarked and saved at each change', () async {
      final container = ProviderContainer(
        overrides: [arbaeenRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final controller = container.read(arbaeenProvider.notifier);
      await controller.setMemorised(2, memorised: true);
      await controller.setMemorised(9, memorised: true);
      await controller.setMemorised(2, memorised: false);
      await controller.setLast(9);
      expect((await repository.load()).memorised, {9});
      expect((await repository.load()).last, 9);
    });
  });
}
