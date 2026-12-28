import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/domain/own_clip.dart';
import 'package:mre_quran/features/ayah_video/domain/video_schedule.dart';
import 'package:mre_quran/features/ayah_video/domain/video_text.dart';

void main() {
  const a = OwnClip.picture('a.jpg', ms: 4000);
  const b = OwnClip.picture('b.jpg', ms: 4000);

  test('clips go round until the recitation ends', () {
    expect(clipSlots(const [a, b], 10000), [
      (clip: 0, startMs: 0, endMs: 4000),
      (clip: 1, startMs: 4000, endMs: 8000),
      (clip: 0, startMs: 8000, endMs: 10000),
    ]);
    expect(clipSlots(const [a], 90000), [(clip: 0, startMs: 0, endMs: 90000)]);
  });

  test('each clip is come to as it asks, never longer than half of one', () {
    final clips = [a, b.entering(VideoTransition.black), a];
    final changes = clipChanges(clips, clipSlots(clips, 9000));
    expect(changes.map((c) => c.kind), [
      VideoTransition.black,
      VideoTransition.fade,
    ]);
    // A dip stands over the joint; the last slot is one second long.
    expect(changes.first.time.startMs, 4000 - transitionMs ~/ 2);
    expect(changes.last.from, 1);
    expect(changes.last.time.endMs - changes.last.time.startMs, 500);
    final cut = [a, b.entering(VideoTransition.cut)];
    expect(clipChanges(cut, clipSlots(cut, 8000)), isEmpty);
  });

  test('a layer is not there before it comes or after it goes', () {
    const fade = LayerTime(startMs: 1000, endMs: 2000, outMs: 1000);
    expect(fade.lookAt(999), isNull);
    expect(fade.lookAt(1000)!.alpha, 1);
    expect(fade.lookAt(1500)!.alpha, .5);
    expect(fade.lookAt(2000), isNull);
    const slide = LayerTime(
      startMs: 0,
      endMs: 1000,
      outMs: 1000,
      move: VideoMove.slide,
    );
    expect(slide.lookAt(500)!.slide, -.5);
    expect(slide.lookAt(500)!.alpha, 1);
  });

  test('pictures spread over the whole recitation, films left as long', () {
    const film = OwnClip.film('f.mp4', lengthMs: 6000);
    final spread = spreadClips(const [a, film, b], 60000);
    expect(spread.map((clip) => clip.ms), [27000, 6000, 27000]);
    expect(spreadClips(const [a, b], 100).first.ms, OwnClip.pictureRange.$1);
  });

  test('what was kept before changes and timed texts opens as it was', () {
    final old = a.toJson()..remove('enter');
    expect(OwnClip.fromJson(old)!.enter, VideoTransition.cut);
    expect(OwnClip.fromJson(a.toJson()), a);
    const text = VideoText(text: 'x');
    expect(text.timed, isFalse);
    final timed = text.during(2000, null);
    expect(VideoText.fromJson(timed.toJson()), timed);
    expect(VideoText.fromJson(text.toJson()), text);
  });
}
