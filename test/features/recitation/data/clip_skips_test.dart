import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/clip_skips.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/clip_skip.dart';

void main() {
  test('the teacher recording steps over the end of 2:254 inside 2:255', () {
    final skips = ClipSkips.of('minshawi-teacher', 2, 255);
    expect(skips, hasLength(1));
    // Measured silences of the file: 9.35 to 10.05 s and 14.99 to 15.85 s.
    // The stretch starts in the first and ends in the second, and with the
    // player's 200 ms steps it is reached before the children's voice.
    expect(skips.single.from, greaterThan(const Duration(milliseconds: 9350)));
    expect(
      skips.single.from + const Duration(milliseconds: 200),
      lessThan(const Duration(milliseconds: 10050)),
    );
    expect(skips.single.to, greaterThan(const Duration(milliseconds: 14990)));
    expect(skips.single.to, lessThan(const Duration(milliseconds: 15850)));
  });

  test('nothing else is skipped: the neighbours, other voices', () {
    expect(ClipSkips.of('minshawi-teacher', 2, 254), isEmpty);
    expect(ClipSkips.of('minshawi-teacher', 2, 256), isEmpty);
    expect(ClipSkips.of('alafasy', 2, 255), isEmpty);
    expect(ClipSkips.of('husary-muallim', 2, 255), isEmpty);
  });

  test('every entry is for a reciter of the catalogue and is in order', () {
    expect(RecitersCatalogue.byId('minshawi-teacher'), isNotNull);
    for (final skip in ClipSkips.of('minshawi-teacher', 2, 255)) {
      expect(skip.from, lessThan(skip.to));
      expect(skip.from, greaterThan(Duration.zero));
    }
  });

  test('skips of one file never overlap', () {
    final skips = ClipSkips.of('minshawi-teacher', 2, 255);
    for (var i = 1; i < skips.length; i++) {
      expect(skips[i].from, greaterThanOrEqualTo(skips[i - 1].to));
    }
    expect(skipTarget(skips, Duration.zero), isNull);
  });
}
