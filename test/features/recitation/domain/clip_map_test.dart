import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/tafsir_provider.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

void main() {
  final ClipMap map = ClipMap({
    const AyahRef(1, 1): [const AyahRef(1, 2)],
    const AyahRef(2, 1): [const AyahRef(2, 1), const AyahRef(2, 2)],
    const AyahRef(2, 285): [const AyahRef(2, 286)],
  });

  test('hafsOf maps and falls back to identity', () {
    expect(map.hafsOf(const AyahRef(1, 1)), [const AyahRef(1, 2)]);
    expect(map.hafsOf(const AyahRef(2, 1)), [
      const AyahRef(2, 1),
      const AyahRef(2, 2),
    ]);
    expect(map.hafsOf(const AyahRef(3, 4)), [const AyahRef(3, 4)]);
  });

  test('editionOf reverses and falls back to identity', () {
    expect(map.editionOf(const AyahRef(1, 2)), const AyahRef(1, 1));
    expect(map.editionOf(const AyahRef(2, 2)), const AyahRef(2, 1));
    expect(map.editionOf(const AyahRef(2, 286)), const AyahRef(2, 285));
    expect(map.editionOf(const AyahRef(3, 4)), const AyahRef(3, 4));
  });

  test('shared Hafs ayah takes the first edition ayah in Quran order', () {
    final ClipMap m = ClipMap({
      const AyahRef(5, 3): [const AyahRef(5, 3)],
      const AyahRef(5, 2): [const AyahRef(5, 2), const AyahRef(5, 3)],
    });
    expect(m.editionOf(const AyahRef(5, 3)), const AyahRef(5, 2));
  });

  test('identity', () {
    expect(ClipMap.identity.hafsOf(const AyahRef(2, 5)), [const AyahRef(2, 5)]);
    expect(
      ClipMap.identity.editionOf(const AyahRef(2, 5)),
      const AyahRef(2, 5),
    );
  });

  test('an ayah counted as two gives each its half', () {
    const hafs = AyahRef(2, 255);
    final ClipMap m = ClipMap({
      const AyahRef(2, 253): [hafs],
      const AyahRef(2, 254): [hafs],
    });
    expect(m.halfOf(const AyahRef(2, 253), hafs), AyahHalf.first);
    expect(m.halfOf(const AyahRef(2, 254), hafs), AyahHalf.second);
    expect(m.editionOf(hafs), const AyahRef(2, 253));
    expect(m.editionOf(hafs, half: AyahHalf.first), const AyahRef(2, 253));
    expect(m.editionOf(hafs, half: AyahHalf.second), const AyahRef(2, 254));
  });

  test('an ayah that is whole in the edition has no half', () {
    expect(map.halfOf(const AyahRef(2, 1), const AyahRef(2, 2)), isNull);
    expect(map.halfOf(const AyahRef(3, 4), const AyahRef(3, 4)), isNull);
  });

  test('the Basmala of Al-Fatiha has no ayah in a reading that skips it', () {
    expect(map.editionOf(const AyahRef(1, 1)), isNull);
  });

  test(
    'the real Warsh and Duri maps round-trip every Hafs ayah they cover',
    () {
      for (final name in ['warsh', 'qalon', 'douri']) {
        final raw = parseHafsMap(
          File('assets/quran/riwayat/${name}_hafs.txt').readAsStringSync(),
        );
        final real = ClipMap(raw);
        for (final entry in raw.entries) {
          for (final hafs in entry.value) {
            expect(
              real.editionOf(hafs, half: real.halfOf(entry.key, hafs)),
              entry.key,
              reason: '$name ${entry.key} -> $hafs and back',
            );
            final back = real.editionOf(hafs);
            expect(back, isNotNull, reason: '$name $hafs');
            expect(
              real.hafsOf(back!),
              contains(hafs),
              reason: '$name $hafs -> $back',
            );
          }
        }
        expect(real.hafsOf(const AyahRef(1, 1)), [const AyahRef(1, 2)]);
        expect(real.editionOf(const AyahRef(1, 1)), isNull);
      }
    },
  );
}
