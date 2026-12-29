import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/assets/app_assets.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_source.dart';
import 'package:mre_quran/features/quran_text/application/tafsir_provider.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/passage_breaks.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';
import 'package:mre_quran/features/recitation/domain/surah_timings.dart';
import 'package:mre_quran/features/recitation/domain/voice_units.dart';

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

  test('a reading that counts otherwise breaks nowhere in its own Mushaf', () {
    final metadata = QuranMetadataParser.parse(
      File(QuranMetadataSource.assetPath).readAsStringSync(),
    );
    int ayahCount(int surah) => metadata.surahs[surah - 1].ayahCount;
    final voices = <Reciter>[
      for (final r in RecitersCatalogue.all)
        if (r.isSurahRecording &&
            const {'warsh', 'qalon', 'douri'}.contains(r.qiraaId))
          r,
    ];
    expect(voices, isNotEmpty);
    for (final voice in voices) {
      final timings = SurahTimings.parse(
        File(AppAssets.surahTimings(voice.id)).readAsStringSync(),
      );
      final units = VoiceUnits(
        ClipMap(
          parseHafsMap(
            File('assets/quran/riwayat/${voice.qiraaId}_hafs.txt')
                .readAsStringSync(),
          ),
          ayahCount: timings.ayahCount,
        ),
      );
      final items = units.unitsOf([
        for (var surah = 1; surah <= 114; surah++)
          ...RecitationQueue.surahItems(voice, surah, ayahCount),
      ]);
      final broken = <String>[
        for (var i = 1; i < items.length; i++)
          if (isBreak(items[i - 1], items[i], ayahCount, unitsOf: (_) => units))
            '${items[i - 1]} → ${items[i]}',
      ];
      expect(broken, isEmpty, reason: voice.id);
      // A surah left out of its queue is still one.
      expect(
        isBreak(items.first, items.last, ayahCount, unitsOf: (_) => units),
        isTrue,
      );
    }
  });

  test('a queue with one anywhere has a break', () {
    expect(hasBreak([at(2, 1), at(2, 2), at(2, 3)], count), isFalse);
    expect(hasBreak([at(2, 1), at(2, 2), at(2, 9)], count), isTrue);
    expect(hasBreak(const [], count), isFalse);
  });
}
