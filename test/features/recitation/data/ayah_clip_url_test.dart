import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/ayah_clip_url.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/ayah_clip.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';

import '../../../helpers/per_ayah_reciters.dart';

void main() {
  usePerAyahReciters();
  final Reciter alafasy = RecitersCatalogue.byId('alafasy')!;

  test('an ayah clip is under the reciter folder', () {
    expect(
      ayahClipUri(
        alafasy,
        const AyahClip(reciterId: 'alafasy', surah: 2, ayah: 255),
      ).toString(),
      'https://everyayah.com/data/Alafasy_128kbps/002255.mp3',
    );
  });

  test('a basmala is the reciter basmala file', () {
    expect(
      basmalaClipUri(alafasy).toString(),
      'https://everyayah.com/data/Alafasy_128kbps/bismillah.mp3',
    );
    expect(
      recitationItemUri(
        RecitationItem(reciter: alafasy, surah: 3, ayah: 1, hasBasmala: true),
        basmala: true,
      ).path,
      endsWith('/Alafasy_128kbps/bismillah.mp3'),
    );
  });

  test('a reciter without a basmala file has no basmala address', () {
    const none = Reciter(
      id: 'x',
      sheikhId: 'x',
      qiraaId: 'hafs',
      names: {'ar': 'x'},
      folder: 'X',
      kbps: 64,
    );
    expect(() => basmalaClipUri(none), throwsStateError);
  });

  test('an ayah item has the address of its clip', () {
    expect(
      recitationItemUri(RecitationItem(reciter: alafasy, surah: 1, ayah: 1))
          .toString(),
      'https://everyayah.com/data/Alafasy_128kbps/001001.mp3',
    );
  });
}
