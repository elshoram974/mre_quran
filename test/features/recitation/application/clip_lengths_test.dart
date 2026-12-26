import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/clip_lengths.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

import '../../../helpers/per_ayah_reciters.dart';

void main() {
  usePerAyahReciters();
  final reciter = RecitersCatalogue.byId('alafasy')!;
  RecitationItem item(int ayah, {bool basmala = false}) => RecitationItem(
    reciter: reciter,
    surah: 2,
    ayah: ayah,
    hasBasmala: basmala,
  );
  const letters = <int, int>{1: 40, 2: 100, 3: 200, 4: 20};

  late ClipLengths lengths;
  setUp(
    () => lengths = ClipLengths()..lettersOf = (AyahRef a) => letters[a.ayah],
  );

  test('a measured length is exact', () {
    lengths.measured(
      item(2),
      basmala: false,
      length: const Duration(seconds: 7),
    );
    expect(lengths.exact(item(2)), const Duration(seconds: 7));
    final length = lengths.lengthOf(item(2))!;
    expect(
      (length.length, length.estimated),
      (const Duration(seconds: 7), false),
    );
  });

  test('a saved file gives an estimate that the player then replaces', () {
    // 128 kbps is 16,000 bytes a second.
    lengths.fromBytes(item(2), basmala: false, bytes: 160000);
    expect(lengths.exact(item(2)), isNull);
    var length = lengths.lengthOf(item(2))!;
    expect(
      (length.length, length.estimated),
      (const Duration(seconds: 10), true),
    );
    lengths.measured(
      item(2),
      basmala: false,
      length: const Duration(milliseconds: 10400),
    );
    lengths.fromBytes(item(2), basmala: false, bytes: 160000);
    length = lengths.lengthOf(item(2))!;
    expect(
      (length.length, length.estimated),
      (const Duration(milliseconds: 10400), false),
    );
  });

  test('a saved file that stops early is no longer than where it stops', () {
    final kahf = RecitationItem(
      reciter: RecitersCatalogue.byId('warsh-jazaery')!,
      surah: 18,
      ayah: 23,
    );
    // 64 kbps is 8,000 bytes a second: 17.5 seconds of file.
    lengths.fromBytes(kahf, basmala: false, bytes: 140000);
    expect(lengths.sized(kahf), const Duration(milliseconds: 8660));
  });

  test('a half of a saved file is as long as its part', () {
    final dosary = RecitersCatalogue.byId('warsh-dosary')!;
    RecitationItem kursi([AyahHalf? half]) =>
        RecitationItem(reciter: dosary, surah: 2, ayah: 255, half: half);
    // 128 kbps is 16,000 bytes a second: 60 seconds of file.
    for (final item in [
      kursi(),
      kursi(AyahHalf.first),
      kursi(AyahHalf.second),
    ]) {
      lengths.fromBytes(item, basmala: false, bytes: 960000);
    }
    expect(lengths.sized(kursi()), const Duration(seconds: 60));
    expect(
      lengths.sized(kursi(AyahHalf.first)),
      const Duration(milliseconds: 11610),
    );
    expect(
      lengths.sized(kursi(AyahHalf.second)),
      const Duration(milliseconds: 60000 - 11610),
    );
  });

  test('one clip moves the rate only part of the way', () {
    lengths.measured(
      item(2),
      basmala: false,
      length: const Duration(seconds: 50),
    );
    // 100 letters at half a second, against 400 of the default 0.28.
    expect(
      lengths.secondsPerLetter(reciter.id),
      closeTo(
        (50 + ClipLengths.defaultSecondsPerLetter * ClipLengths.priorLetters) /
            (100 + ClipLengths.priorLetters),
        1e-9,
      ),
    );
  });

  test('an unknown ayah is estimated from its letters', () {
    final length = lengths.lengthOf(item(3))!;
    expect(length.estimated, isTrue);
    expect(
      length.length.inMilliseconds / 1000,
      closeTo(200 * ClipLengths.defaultSecondsPerLetter, 0.01),
    );
  });

  test('estimates converge as recordings are heard', () {
    // This reciter takes half a second a letter.
    const truth = 0.5;
    Duration real(int ayah) =>
        Duration(milliseconds: (letters[ayah]! * truth * 1000).round());
    double error() =>
        (lengths.lengthOf(item(3))!.length.inMilliseconds -
                real(3).inMilliseconds)
            .abs()
            .toDouble();

    final before = error();
    lengths.measured(item(2), basmala: false, length: real(2));
    final after = error();
    expect(after, lessThan(before));

    var last = after;
    for (final ayah in [1, 4]) {
      lengths.measured(item(ayah), basmala: false, length: real(ayah));
      expect(error(), lessThan(last), reason: 'each clip tightens it');
      last = error();
    }
    for (var surah = 5; surah < 60; surah++) {
      lengths.measured(
        RecitationItem(reciter: reciter, surah: surah, ayah: 2),
        basmala: false,
        length: real(2),
      );
    }
    expect(lengths.secondsPerLetter(reciter.id), closeTo(truth, 0.05));
  });

  test('a basmala is estimated, then known for every surah', () {
    final opening = item(1, basmala: true);
    var length = lengths.lengthOf(opening)!;
    expect(length.estimated, isTrue);

    lengths.measured(
      opening,
      basmala: true,
      length: const Duration(seconds: 4),
    );
    lengths.measured(
      opening,
      basmala: false,
      length: const Duration(seconds: 6),
    );
    length = lengths.lengthOf(opening)!;
    expect(
      (length.length, length.estimated),
      (const Duration(seconds: 10), false),
    );
    final other = RecitationItem(
      reciter: reciter,
      surah: 3,
      ayah: 1,
      hasBasmala: true,
    );
    expect(lengths.exact(other, basmala: true), const Duration(seconds: 4));
  });

  test('without the text an ayah takes the average of those heard', () {
    final bare = ClipLengths();
    expect(bare.lengthOf(item(2)), isNull);
    bare.measured(item(1), basmala: false, length: const Duration(seconds: 4));
    bare.measured(item(3), basmala: false, length: const Duration(seconds: 8));
    final length = bare.lengthOf(item(2))!;
    expect(
      (length.length, length.estimated),
      (const Duration(seconds: 6), true),
    );
  });

  test('each reciter has their own rate', () {
    final other = RecitersCatalogue.byId('husary')!;
    lengths.measured(
      item(2),
      basmala: false,
      length: const Duration(seconds: 50),
    );
    expect(
      lengths.secondsPerLetter(other.id),
      ClipLengths.defaultSecondsPerLetter,
    );
    expect(
      lengths.secondsPerLetter(reciter.id),
      closeTo(
        (50 + ClipLengths.defaultSecondsPerLetter * ClipLengths.priorLetters) /
            (100 + ClipLengths.priorLetters),
        1e-9,
      ),
    );
  });
}
