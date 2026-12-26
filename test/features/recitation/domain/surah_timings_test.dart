import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/domain/surah_timings.dart';

void main() {
  const source = '1|1|12810\n1|2|17880\n1|3|21920\n2|1|9000\n2|2|15000\n';

  test('each ayah begins where it says and ends where the next begins', () {
    final timings = SurahTimings.parse(source);
    expect(timings.surahs, [1, 2]);
    expect(timings.ayahCount(1), 3);
    expect(timings.ayahCount(2), 2);
    expect(timings.ayahCount(3), 0);
    expect(timings.start(1, 2), const Duration(milliseconds: 17880));
    expect(timings.end(1, 2), const Duration(milliseconds: 21920));
    expect(timings.has(2, 2), isTrue);
    expect(timings.has(2, 3), isFalse);
    expect(timings.has(2, 0), isFalse);
  });

  test('the last ayah plays to the end of the recording', () {
    final timings = SurahTimings.parse(source);
    expect(timings.end(1, 3), isNull);
    expect(timings.end(2, 2), isNull);
  });

  test('the length of a recording is estimated past its last start', () {
    final timings = SurahTimings.parse(source);
    // Surah 1: the last ayah starts at 21.92 s and the ayahs average 4.555 s,
    // under the 5 s a last ayah is never taken to be shorter than.
    expect(timings.estimatedLength(1), const Duration(milliseconds: 26920));
    // Surah 2: the last ayah starts at 15 s after an ayah of 6 s.
    expect(timings.estimatedLength(2), const Duration(milliseconds: 21000));
    expect(timings.estimatedLength(3), isNull);
    expect(
      SurahTimings.parse('1|1|1000\n').estimatedLength(1),
      const Duration(milliseconds: 6000),
    );
  });

  test('blank lines are skipped', () {
    expect(SurahTimings.parse('\n1|1|5\n\n1|2|9\n  \n').ayahCount(1), 2);
  });

  test('a damaged file is refused, never played from', () {
    for (final bad in [
      '1|1\n',
      '1|x|5\n',
      '1|1|-5\n',
      '0|1|5\n',
      // An ayah missing, repeated, or out of order.
      '1|2|5\n',
      '1|1|5\n1|1|9\n',
      '1|1|5\n1|3|9\n',
      // A start that does not go forward.
      '1|1|9\n1|2|9\n',
      '1|1|9\n1|2|4\n',
    ]) {
      expect(() => SurahTimings.parse(bad), throwsFormatException, reason: bad);
    }
  });

  group('corrected', () {
    final timings = SurahTimings.parse('2|1|1000\n2|2|5000\n2|3|9000');

    test('a corrected start replaces the timed one', () {
      final fixed = timings.corrected({
        2: {2: 6000},
      });
      expect(fixed.start(2, 2), const Duration(seconds: 6));
      expect(fixed.end(2, 1), const Duration(seconds: 6));
      expect(timings.start(2, 2), const Duration(seconds: 5));
    });

    test('one that is out of place is left out', () {
      final fixed = timings.corrected({
        2: {2: 9500, 7: 100},
        3: {1: 0},
      });
      expect(fixed.start(2, 2), const Duration(seconds: 5));
      expect(fixed.has(3, 1), isFalse);
    });
  });
}
