import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../domain/video_timeline.dart';
import 'ayah_video_providers.dart';
import 'video_maker.dart';

/// Makes the recitation of ayahs into one sound file, to be shared, and gives
/// where it is.
final ayahSoundProvider = Provider(AyahSound.new);

/// Holds [ayahSoundProvider].
class AyahSound {
  /// Creates the maker.
  AyahSound(this._ref);

  final Ref _ref;

  /// The ayahs of [range] of the Mushaf with id [editionId], as [reciterId]
  /// recites them. Throws when a recording cannot be had or joined.
  Future<String> make({
    required String editionId,
    required String reciterId,
    required AyahRange range,
  }) async {
    final texts = (await _ref.read(
      editionTextsProvider(MushafEditions.byId(editionId)!).future,
    ))!;
    final ayahs = <RecitedAyah>[];
    for (final ayah in AyahOrder.of(texts).refs(range)) {
      // Listened to while it is waited for, or it is let go of half way.
      final got = _ref.listen(
        recitedAyahProvider((
          editionId: editionId,
          reciterId: reciterId,
          ayah: ayah,
        )).future,
        (_, _) {},
      );
      try {
        ayahs.add(await got.read());
      } finally {
        got.close();
      }
    }
    final folder = await _ref.read(videoWorkFolderProvider)();
    final path =
        '${folder.path}/quran-${range.start.surah}-${range.start.ayah}-'
        '${range.end.surah}-${range.end.ayah}.m4a';
    await _ref
        .read(videoExporterProvider)
        .exportAudio(VideoTimeline.of(ayahs).parts, path);
    return path;
  }
}
