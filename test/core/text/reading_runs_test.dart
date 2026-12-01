import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/text/reading_runs.dart';

String _joined(List<ReadingRun> runs) => runs.map((run) => run.text).join();

String _marked(List<ReadingRun> runs, ReadingMark mark) =>
    runs.where((run) => run.mark == mark).map((run) => run.text).join('|');

void main() {
  test('the quoted words are spoken, the quotes and chain are not', () {
    const text = 'عن أنس قال كان يقول " اللهم إني أعوذ بك " . رواه البخاري';
    final runs = readingRuns(text);
    expect(_marked(runs, ReadingMark.spoken), ' اللهم إني أعوذ بك ');
    expect(_joined(runs), text);
    expect(runs.first.text, endsWith('"'));
  });

  test('a straight quote left open where the text ends runs to the end', () {
    const text = 'قال " لا بأس طهور " وقال " إن شاء الله';
    expect(
      readingRuns(text).last,
      const ReadingRun(' إن شاء الله', ReadingMark.spoken),
    );
  });

  test('guillemets and double brackets hold spoken words too', () {
    expect(
      _marked(readingRuns('أحد «البردين»، وهما الفجر'), ReadingMark.spoken),
      'البردين',
    );
    expect(
      _marked(
        readingRuns('عن أنس يرفعه: ((لأن أقعد)). أبو داود'),
        ReadingMark.spoken,
      ),
      'لأن أقعد',
    );
  });

  test('the Quran is set apart with its brackets', () {
    const text = 'قال تعالى: ﴿إن الصلاة كانت﴾ فهي فرض';
    final runs = readingRuns(text);
    expect(_marked(runs, ReadingMark.ayah), '﴿إن الصلاة كانت﴾');
    expect(_joined(runs), text);
  });

  test('a bracket of numbers is a reference; a bracket of words is not', () {
    const text = 'أخرجه الترمذي (579، 3424). قال الألباني: حسن (أي مقبول).';
    final runs = readingRuns(text);
    expect(_marked(runs, ReadingMark.reference), '(579، 3424)');
    expect(_joined(runs), text);
    // A full stop before the colon: not an opening term.
    expect(_marked(runs, ReadingMark.term), isEmpty);
  });

  test('a square bracket of numbers is a reference too; of words, not', () {
    const text = 'قوله تعالى: ﴿الم﴾. [١-٢]. عن [أبي] إسحاق';
    final runs = readingRuns(text);
    expect(_marked(runs, ReadingMark.reference), '[١-٢]');
    expect(_joined(runs), text);
    expect(
      _marked(readingRuns('[256] لا إكراه في الدين'), ReadingMark.reference),
      '[256]',
    );
  });

  test('no opening term is looked for when asked not to', () {
    const text = 'أي: لا إكراه';
    expect(_marked(readingRuns(text, term: false), ReadingMark.term), isEmpty);
    expect(_joined(readingRuns(text, term: false)), text);
    expect(_marked(readingRuns(text), ReadingMark.term), 'أي: ');
  });

  test('a short opening term before a colon is set apart', () {
    final runs = readingRuns('الشرط الأول: دخول الوقت.');
    expect(runs.first, const ReadingRun('الشرط الأول: ', ReadingMark.term));
    expect(
      _marked(
        readingRuns('هذه جملة طويلة جدا قبل النقطتين: ثم'),
        ReadingMark.term,
      ),
      isEmpty,
    );
  });

  test('with nothing quoted the dhikr is found despite tashkeel', () {
    const text =
        'فَسَمِعْتُهَا وَهِيَ تَقُولُ اللَّهُمَّ اكْتُبْ لِي بِهَا أَجْرًا وَضَعْ';
    final runs = readingRuns(text, spoken: 'اللهم اكتب لي بها أجرا');
    expect(
      _marked(runs, ReadingMark.spoken),
      'اللَّهُمَّ اكْتُبْ لِي بِهَا أَجْرًا',
    );
    expect(_joined(runs), text);
  });

  test('plain when nothing is marked', () {
    expect(readingRuns('حدثنا قتيبة', spoken: 'سبحان الله'), const [
      ReadingRun('حدثنا قتيبة', ReadingMark.plain),
    ]);
    expect(readingRuns(''), isEmpty);
  });
}
