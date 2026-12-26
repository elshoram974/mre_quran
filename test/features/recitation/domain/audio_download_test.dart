import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/audio_download.dart';
import 'package:mre_quran/features/recitation/domain/ayah_clip.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';

import '../../../helpers/per_ayah_reciters.dart';

void main() {
  usePerAyahReciters();
  final hafs = RecitersCatalogue.byId('alafasy')!;
  final qalon = RecitersCatalogue.byId('qalon-hudhaify')!;

  RecitationItem item(Reciter reciter, int surah, int ayah) =>
      RecitationItem(reciter: reciter, surah: surah, ayah: ayah);

  group('the file an item is kept in', () {
    test('an ayah of a reciter with a file for each ayah has its own', () {
      expect(audioFileOf(item(hafs, 2, 7)), (
        reciterId: 'alafasy',
        surah: 2,
        ayah: 7,
      ));
    });

    test('every ayah of a surah recording is the surah file', () {
      for (final ayah in [1, 7, 286]) {
        expect(audioFileOf(item(qalon, 2, ayah)), (
          reciterId: 'qalon-hudhaify',
          surah: 2,
          ayah: AyahClip.surahRecordingAyah,
        ));
      }
    });

    test('a list of items names each surah file once', () {
      final files = audioFilesOf([
        item(qalon, 2, 1),
        item(qalon, 2, 2),
        item(qalon, 3, 1),
        item(hafs, 2, 1),
        item(hafs, 2, 2),
      ]);
      expect(files, hasLength(4));
    });
  });

  group('how big a download is', () {
    test('a surah recording is counted once, by its own length', () {
      final items = [for (var a = 1; a <= 5; a++) item(qalon, 2, a)];
      final bytes = estimateBytes(
        items,
        recordingLength: (reciter, surah) => const Duration(seconds: 100),
      );
      // 100 s at 128 kbps.
      expect(bytes, 100 * 128 * 125);
    });

    test('two surahs of it are two recordings', () {
      final bytes = estimateBytes([
        item(qalon, 2, 1),
        item(qalon, 3, 1),
        item(qalon, 3, 2),
      ], recordingLength: (reciter, surah) => Duration(seconds: surah * 10));
      expect(bytes, (20 + 30) * 128 * 125);
    });

    test('without its length the ayahs stand in', () {
      final guess = estimateBytes([item(qalon, 2, 1)]);
      expect(hafs.kbps, qalon.kbps);
      expect(guess, estimateBytes([item(hafs, 2, 1)]));
      expect(guess, greaterThan(0));
    });
  });
}
