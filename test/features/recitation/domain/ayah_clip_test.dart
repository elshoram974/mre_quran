import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/domain/ayah_clip.dart';

void main() {
  test('fileName is zero padded', () {
    const AyahClip c = AyahClip(reciterId: 'a', surah: 1, ayah: 7);
    expect(c.fileName, '001007.mp3');
    expect(
      const AyahClip(reciterId: 'a', surah: 114, ayah: 6).fileName,
      '114006.mp3',
    );
  });

  test('parseFileName round-trips and rejects junk', () {
    expect(
      AyahClip.parseFileName('a', '002255.mp3'),
      const AyahClip(reciterId: 'a', surah: 2, ayah: 255),
    );
    for (final String bad in [
      'bismillah.mp3',
      '1007.mp3',
      '0010070.mp3',
      '001007.mp4',
      'x001007.mp3',
      '001007.mp3x',
      '',
    ]) {
      expect(AyahClip.parseFileName('a', bad), isNull, reason: bad);
    }
  });

  test('equality', () {
    const AyahClip a = AyahClip(reciterId: 'a', surah: 1, ayah: 1);
    const AyahClip b = AyahClip(reciterId: 'a', surah: 1, ayah: 1);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(const AyahClip(reciterId: 'b', surah: 1, ayah: 1)));
  });
}
