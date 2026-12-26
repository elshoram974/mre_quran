import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/domain/kept_parts.dart';
import 'package:mre_quran/features/recitation/domain/surah_timings.dart';

void main() {
  // 128 kbps is 16000 bytes a second; ayahs begin at 2 s, 10 s and 20 s.
  final timings = SurahTimings.parse('1|1|2000\n1|2|10000\n1|3|20000\n');
  const second = 16000;
  List<KeptPart> of(
    List<ByteRange> ranges, {
    int? length = 30 * second,
    int kbps = 128,
  }) => KeptParts.of(
    ranges: ranges,
    length: length,
    kbps: kbps,
    timings: timings,
    surah: 1,
  );

  test('the whole file holds every ayah', () {
    final part = of([(start: 0, end: 30 * second)]).single;
    expect((part.first, part.last), (1, 3));
    expect(part.to, const Duration(seconds: 30));
  });

  test('a part names the ayahs heard whole in it', () {
    final part = of([(start: 9 * second, end: 24 * second)]).single;
    expect((part.first, part.last), (2, 2));
  });

  test('a part with no whole ayah names the one it is in', () {
    final part = of([(start: 12 * second, end: 19 * second)]).single;
    expect((part.first, part.within), (null, 2));
  });

  test('parts that touch are one, and a header read is left out', () {
    expect(
      of([(start: 5 * second, end: 9 * second), (start: 0, end: 5 * second)]),
      hasLength(1),
    );
    expect(of([(start: 0, end: second)]), isEmpty);
  });

  test('the measured length of the file gives its rate', () {
    // 30 s in twice the bytes is 256 kbps, whatever the catalogue says.
    final part = KeptParts.of(
      ranges: [(start: 0, end: 60 * second)],
      length: 60 * second,
      kbps: 128,
      timings: timings,
      surah: 1,
      duration: const Duration(seconds: 30),
    ).single;
    expect(part.to, const Duration(seconds: 30));
  });

  test('the tag a file opens with is not counted as sound', () {
    const tag = 5 * second;
    final part = KeptParts.of(
      ranges: [(start: tag + 9 * second, end: tag + 24 * second)],
      length: tag + 30 * second,
      kbps: 128,
      timings: timings,
      surah: 1,
      duration: const Duration(seconds: 30),
    ).single;
    expect(part.from, const Duration(seconds: 9));
    expect(part.to, const Duration(seconds: 24));
  });

  test('a rate that ends before the last ayah is taken as 128', () {
    final part = of([(start: 0, end: 30 * second)], kbps: 320).single;
    expect(part.to, const Duration(seconds: 30));
  });
}
