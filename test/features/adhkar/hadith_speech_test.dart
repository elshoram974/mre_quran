import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhkar/domain/dhikr.dart';
import 'package:mre_quran/features/adhkar/domain/hadith_speech.dart';

void main() {
  group('splitHadithSpeech', () {
    String spoken(List<HadithRun> runs) =>
        runs.where((run) => run.spoken).map((run) => run.text).join('|');

    test('the quoted words are spoken, the quotes and chain are not', () {
      const hadith = 'عن أنس قال كان يقول " اللهم إني أعوذ بك " . رواه البخاري';
      final runs = splitHadithSpeech(hadith);
      expect(spoken(runs), ' اللهم إني أعوذ بك ');
      // Nothing of the source is lost or moved.
      expect(runs.map((run) => run.text).join(), hadith);
      expect(runs.first.text, endsWith('"'));
    });

    test('a quote left open where the text ends runs to the end', () {
      const hadith = 'قال " لا بأس طهور " وقال " إن شاء الله';
      expect(
        splitHadithSpeech(hadith).last,
        const HadithRun(' إن شاء الله', spoken: true),
      );
    });

    test('double brackets mark the words in the dataset', () {
      final runs = splitHadithSpeech('عن أنس يرفعه: ((لأن أقعد)). أبو داود');
      expect(spoken(runs), 'لأن أقعد');
    });

    test('with no quotes the dhikr is found despite tashkeel', () {
      const hadith =
          'فَسَمِعْتُهَا وَهِيَ تَقُولُ اللَّهُمَّ اكْتُبْ لِي بِهَا أَجْرًا وَضَعْ';
      final runs = splitHadithSpeech(hadith, words: 'اللهم اكتب لي بها أجرا');
      expect(spoken(runs), 'اللَّهُمَّ اكْتُبْ لِي بِهَا أَجْرًا');
      expect(runs.map((run) => run.text).join(), hadith);
    });

    test('plain when nothing is quoted and the words are not there', () {
      expect(splitHadithSpeech('حدثنا قتيبة', words: 'سبحان الله'), const [
        HadithRun('حدثنا قتيبة', spoken: false),
      ]);
      expect(splitHadithSpeech(''), isEmpty);
    });
  });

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
}
