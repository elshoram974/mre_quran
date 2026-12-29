import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/passage_breaks.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

void main() {
  final reciter = RecitersCatalogue.all.first;
  RecitationItem at(int surah, int ayah, [AyahHalf? half]) =>
      RecitationItem(reciter: reciter, surah: surah, ayah: ayah, half: half);
  int count(int surah) => const {2: 286, 8: 75, 112: 4}[surah] ?? 200;
  bool breaks(RecitationItem a, RecitationItem b) => isBreak(a, b, count);

  test('what comes next in the Mushaf is no break', () {
    expect(breaks(at(2, 1), at(2, 2)), isFalse);
    expect(breaks(at(8, 75), at(9, 1)), isFalse);
    expect(breaks(at(112, 4), at(113, 1)), isFalse);
    expect(breaks(at(2, 5), at(2, 5)), isFalse, reason: 'a repetition');
    expect(
      breaks(at(2, 5, AyahHalf.first), at(2, 5, AyahHalf.second)),
      isFalse,
    );
    expect(breaks(at(2, 4), at(2, 5, AyahHalf.first)), isFalse);
    expect(breaks(at(2, 5, AyahHalf.second), at(2, 6)), isFalse);
  });

  test('anything else is one', () {
    expect(breaks(at(2, 1), at(2, 3)), isTrue, reason: 'an ayah left out');
    expect(breaks(at(2, 2), at(2, 1)), isTrue, reason: 'gone back');
    expect(breaks(at(2, 1), at(3, 2)), isTrue);
    expect(breaks(at(2, 285), at(3, 1)), isTrue, reason: 'one ayah short');
    expect(breaks(at(112, 4), at(114, 1)), isTrue, reason: 'a surah left out');
    expect(breaks(at(2, 5, AyahHalf.first), at(2, 6)), isTrue);
    expect(breaks(at(2, 4), at(2, 5, AyahHalf.second)), isTrue);
  });

  test('a queue with one anywhere has a break', () {
    expect(hasBreak([at(2, 1), at(2, 2), at(2, 3)], count), isFalse);
    expect(hasBreak([at(2, 1), at(2, 2), at(2, 9)], count), isTrue);
    expect(hasBreak(const [], count), isFalse);
  });
}
