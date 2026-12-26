import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/ayah_clip_url.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/data/repaired_clips.dart';
import 'package:mre_quran/features/recitation/domain/ayah_clip.dart';

void main() {
  Uri uri(String reciterId, int surah, int ayah) => ayahClipUri(
    RecitersCatalogue.byId(reciterId)!,
    AyahClip(reciterId: reciterId, surah: surah, ayah: ayah),
  );

  test('a broken ayah comes from the app, from either address of its media', () {
    final url = uri('minshawi-teacher', 39, 6);

    expect(
      url.toString(),
      'https://elshoram974.github.io/mre_quran_global/recitations/repairs/'
      'Minshawy_Teacher_128kbps/039006.mp3',
    );
    // Never from a mirror of EveryAyah, which holds the broken file.
    expect(clipUriCandidates(url), <Uri>[
      url,
      Uri.parse(
        'https://raw.githubusercontent.com/elshoram974/mre_quran_global/global/'
        'recitations/repairs/Minshawy_Teacher_128kbps/039006.mp3',
      ),
    ]);
  });

  test('its neighbour still comes from EveryAyah', () {
    expect(uri('minshawi-teacher', 39, 7).host, 'everyayah.com');
  });

  test('every repair names a reciter in the catalogue and a checksum', () {
    for (final entry in RepairedClips.sha256.entries) {
      final parts = entry.key.split('/');
      expect(RecitersCatalogue.all.map((r) => r.id), contains(parts.first));
      expect(parts.last, matches(RegExp(r'^\d{6}$')));
      expect(entry.value, matches(RegExp(r'^[0-9a-f]{64}$')));
    }
  });
}
