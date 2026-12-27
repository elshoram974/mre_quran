import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/application/video_matches.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/video_background.dart';
import 'package:mre_quran/features/ayah_video/domain/video_sound.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';

import 'ayah_suggestions_test.dart' show backgroundsOfTheApp;

void main() {
  final List<VideoBackground> all = backgroundsOfTheApp();
  AyahVideoDesign design(String scene, Map<VideoSound, double> sounds) =>
      AyahVideoDesign(
        editionId: 'hafs-kfqc',
        range: const AyahRange.single(AyahRef(13, 12)),
        reciterId: 'alafasy',
        scene: OfferedScene(scene),
        sounds: sounds,
      );

  test('sounds together are never louder than one may be alone', () {
    for (final sound in VideoSound.values) {
      expect(VideoSound.gainsOf({sound: 1}), {sound: sound.most});
    }
    final together = VideoSound.gainsOf({
      for (final sound in VideoSound.values) sound: 1,
    });
    expect(
      together.values.fold<double>(0, (sum, gain) => sum + gain),
      lessThanOrEqualTo(.5),
    );
  });

  test('a new background brings its own sound; an added one stays', () {
    final storm = design('lightning', {
      VideoSound.thunder: .8,
      VideoSound.crickets: .3,
    });
    expect(overScene(storm, const OfferedScene('shore'), all).sounds, {
      VideoSound.waves: .8,
      VideoSound.crickets: .3,
    });
    // Nothing was wanted, so nothing is brought.
    expect(
      overScene(
        design('lightning', const {}),
        const OfferedScene('shore'),
        all,
      ).sounds,
      isEmpty,
    );
  });

  test('what is heard is kept with the video', () {
    final kept = design('waves', {VideoSound.waves: .7, VideoSound.birds: .2});
    expect(AyahVideoDesign.fromJson(kept.toJson()), kept);
    expect(kept == kept.copyWith(sounds: {VideoSound.waves: .7}), isFalse);
  });
}
