import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/application/video_parts.dart';
import 'package:mre_quran/features/ayah_video/data/video_exporter.dart';
import 'package:mre_quran/features/ayah_video/domain/own_clip.dart';
import 'package:mre_quran/features/ayah_video/domain/video_schedule.dart';
import 'package:mre_quran/features/ayah_video/domain/video_filter.dart';
import 'package:mre_quran/features/ayah_video/domain/video_shape.dart';
import 'package:mre_quran/features/ayah_video/domain/video_sound.dart';
import 'package:mre_quran/features/ayah_video/domain/video_timeline.dart';
import 'package:mre_quran/features/ayah_video/domain/video_view.dart';

const _timeline = VideoTimeline(
  words: ['a', 'b', 'c', 'd', 'e', 'f'],
  starts: [60, 8000, 14000, 22000, 31000, 39000],
  parts: [(path: 'v.mp3', startMs: 1000, endMs: 46000)],
  totalMs: 45000,
  ayahStarts: {0, 2, 4},
);

void main() {
  test('parts end with an ayah, and none is longer than asked', () {
    final parts = videoParts(_timeline, 20000);
    expect(parts, [
      (fromMs: 0, toMs: 13960),
      (fromMs: 13960, toMs: 30960),
      (fromMs: 30960, toMs: 45000),
    ]);
    for (final part in videoParts(_timeline, 10000)) {
      expect(part.toMs - part.fromMs, lessThanOrEqualTo(10000));
    }
    expect(videoParts(_timeline, 90000), [(fromMs: 0, toMs: 45000)]);
  });

  test('a part has its own words, voice and clips, from its own start', () {
    const clips = [
      OwnClip.picture('a.jpg', ms: 10000),
      OwnClip.film('b.mp4', lengthMs: 40000, endMs: 20000, speed: 2),
    ];
    const view = VideoView();
    final job = (
      scenes: const <SceneClip>[
        (
          path: 'a.jpg',
          isImage: true,
          startMs: 0,
          endMs: 10000,
          view: view,
          speed: 1,
        ),
        (
          path: 'b.mp4',
          isImage: false,
          startMs: 0,
          endMs: 20000,
          view: view,
          speed: 2,
        ),
      ],
      framing: (
        shape: VideoShape.values.first,
        border: VideoBorder.none,
        inner: 0.0,
        corner: 0.0,
        colour: 0,
        filter: VideoFilter.values.first,
        adjust: noAdjust,
      ),
      borderColour: null,
      still: 's.png',
      lines: <VideoLinePicture>[
        (
          picture: '1',
          left: 0,
          top: 0,
          endMs: 14000,
          cells: Float64List.fromList([0, 0, 1, 1, 60]),
        ),
        (
          picture: '2',
          left: 0,
          top: 0,
          endMs: 45000,
          cells: Float64List.fromList([0, 0, 1, 1, 22000]),
        ),
      ],
      layers: const <VideoLayer>[
        (
          picture: 'x',
          colour: null,
          time: LayerTime(startMs: 10000, endMs: 20000, inMs: 500, outMs: 500),
          above: true,
        ),
      ],
      voices: _timeline.parts,
      sounds: const <NatureSound>[],
      filmGain: 0.0,
      totalMs: 45000,
      output: 'o.mp4',
    );
    final part = videoPartOf(
      job,
      (fromMs: 14000, toMs: 30000),
      clips: clips,
      output: 'p.mp4',
    );
    expect(part.totalMs, 16000);
    expect(part.output, 'p.mp4');
    expect(part.voices, [(path: 'v.mp3', startMs: 15000, endMs: 31000)]);
    expect(part.lines.single.picture, '2');
    expect(part.lines.single.endMs, 16000);
    expect(part.lines.single.cells.last, 8000);
    expect(part.layers.single.time.startMs, 0);
    expect(part.layers.single.time.endMs, 6000);
    expect(part.layers.single.time.inMs, 0);
    // The film's turn runs from 10 to 20 s, at twice its speed; then the
    // picture again.
    expect(part.scenes.first.path, 'b.mp4');
    expect(part.scenes.first.startMs, 8000);
    expect(part.scenes.first.endMs, 20000);
    expect(part.scenes[1].path, 'a.jpg');
    expect(part.scenes[1].endMs, 10000);
  });
}
