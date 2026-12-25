import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_text/application/tafsir_provider.dart';
import 'package:mre_quran/features/recitation/data/clip_cuts.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

void main() {
  RecitationItem item(String id, int surah, int ayah, [AyahHalf? half]) =>
      RecitationItem(
        reciter: RecitersCatalogue.byId(id)!,
        surah: surah,
        ayah: ayah,
        half: half,
      );

  test('a file that ends with the next one starts stops there', () {
    for (final (surah, ayah, end) in [
      (18, 23, 8660),
      (30, 4, 10970),
      (42, 32, 5610),
      (79, 23, 1100),
    ]) {
      expect(ClipCuts.of(item('warsh-jazaery', surah, ayah)), (
        start: null,
        end: Duration(milliseconds: end),
      ));
    }
  });

  test(
    'Muaiqly\'s files that carry the next ayah\'s words stop before them',
    () {
      for (final (surah, ayah, end) in [
        (7, 199, 4860),
        (22, 46, 25800),
        (23, 107, 6820),
        (25, 51, 4840),
        (34, 24, 12920),
        (35, 18, 39020),
        (44, 50, 5400),
      ]) {
        expect(ClipCuts.of(item('muaiqly', surah, ayah)), (
          start: null,
          end: Duration(milliseconds: end),
        ), reason: '$surah:$ayah');
      }
      expect(ClipCuts.of(item('muaiqly', 7, 198)), (start: null, end: null));
    },
  );

  test('a file cut late stops at its words, and the next one opens with what '
      'it took (D-245)', () {
    const cut = Duration(milliseconds: 17650);
    const length = Duration(milliseconds: 348);

    expect(ClipCuts.of(item('bukhatir', 2, 58)).end, cut);
    expect(ClipCuts.lead(item('bukhatir', 2, 59)), (
      ayah: 58,
      start: cut,
      length: length,
    ));
    // Nothing is taken from another surah, or given to a second half.
    expect(ClipCuts.lead(item('bukhatir', 3, 1)), isNull);
    expect(ClipCuts.lead(item('bukhatir', 2, 59, AyahHalf.second)), isNull);
    expect(ClipCuts.lead(item('matroud', 37, 141)), isNull);
  });

  test('the next file and another voice play whole', () {
    for (final other in [
      item('warsh-jazaery', 18, 24),
      item('warsh-dosary', 18, 23),
      item('alafasy', 42, 32),
    ]) {
      expect(ClipCuts.of(other), (start: null, end: null));
    }
  });

  test('every ayah Warsh counts as two is split for both its reciters', () {
    final map = parseHafsMap(
      File('assets/quran/riwayat/warsh_hafs.txt').readAsStringSync(),
    );
    final hafs = [for (final voiced in map.values) ...voiced];
    final split = hafs.where((a) => hafs.where((b) => b == a).length > 1);
    expect(split.toSet(), hasLength(20));
    for (final reciter in ['warsh-dosary', 'warsh-jazaery']) {
      for (final ayah in split.toSet()) {
        RecitationItem half(AyahHalf part) =>
            item(reciter, ayah.surah, ayah.ayah, part);
        final first = ClipCuts.of(half(AyahHalf.first));
        final second = ClipCuts.of(half(AyahHalf.second));
        expect(first.start, isNull, reason: '$reciter $ayah');
        expect(first.end, greaterThan(Duration.zero), reason: '$reciter $ayah');
        expect(second.start, first.end, reason: '$reciter $ayah');
        if (second.end != null) {
          expect(second.end, greaterThan(second.start!), reason: '$ayah');
        }
      }
    }
  });

  test('a voice with no measured split plays the whole file for a half', () {
    expect(ClipCuts.of(item('alafasy', 2, 255, AyahHalf.second)), (
      start: null,
      end: null,
    ));
  });
}
