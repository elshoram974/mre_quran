import 'package:mre_quran/features/ayah_video/domain/video_filter.dart';

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/own_clip.dart';
import 'package:mre_quran/features/ayah_video/domain/video_shape.dart';
import 'package:mre_quran/features/ayah_video/domain/video_view.dart';
import 'package:mre_quran/features/ayah_video/presentation/video_framed.dart';

/// A wide picture of four colours, a corner each, so any move or enlargement
/// shows.
Future<ui.Image> _corners() {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (final (i, colour) in [
    const Color(0xFFFF0000),
    const Color(0xFF00FF00),
    const Color(0xFF0000FF),
    const Color(0xFFFFFF00),
  ].indexed) {
    canvas.drawRect(
      Rect.fromLTWH(i.isOdd ? 200 : 0, i > 1 ? 100 : 0, 200, 100),
      Paint()..color = colour,
    );
  }
  return recorder.endRecording().toImage(400, 200);
}

Future<List<int>> _bytes(ui.Image image) async =>
    (await image.toByteData())!.buffer.asUint8List();

void main() {
  const view = VideoView(zoom: 2, x: -.5, y: 1);

  test('a view is kept with its clip and its background', () {
    const clip = OwnClip.film('a.mp4', lengthMs: 9000, view: view);
    for (final same in [
      clip.at('b.mp4'),
      clip.cut(1000, 5000),
      clip.staying(3000),
      OwnClip.fromJson(clip.toJson())!,
    ]) {
      expect(same.view, view);
    }
    for (final VideoScene scene in [
      const OfferedScene('stars').viewed(0, view),
      const OwnScene([clip, OwnClip.picture('c.jpg')]).viewed(0, view),
    ]) {
      expect(VideoScene.fromJson(scene.toJson()), scene);
      expect(scene.viewOf(0), view);
    }
    expect(
      VideoScene.fromJson(const {'background': 'stars'}),
      const OfferedScene('stars'),
    );
    expect(VideoView.fromJson('rubbish'), const VideoView());
    expect(VideoView.fromJson(const [9, -3, 2]).zoom, VideoView.most);
  });

  testWidgets('the preview shows what the cover paints', (tester) async {
    tester.view
      ..physicalSize = const Size(180, 320)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final image = (await tester.runAsync(_corners))!;
    for (final border in [
      VideoBorder.none,
      VideoBorder.whole,
      VideoBorder.custom,
      VideoBorder.green,
    ]) {
      for (final (seen, filter) in const [
        (VideoView(), VideoFilter.none),
        (view, VideoFilter.vivid),
        (VideoView(zoom: 3, x: 1), VideoFilter.mono),
      ]) {
        final framing = (
          shape: VideoShape.tall,
          border: border,
          inner: .8,
          corner: .045,
          colour: VideoFrames.colour,
          filter: filter,
          adjust: noAdjust,
        );
        final key = GlobalKey();
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.rtl,
            child: RepaintBoundary(
              key: key,
              child: VideoFramed(
                framing: framing,
                view: seen,
                child: RawImage(image: image),
              ),
            ),
          ),
        );
        await tester.runAsync(() async {
          final shown = await _bytes(
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(),
          );
          final recorder = ui.PictureRecorder();
          paintFramed(
            Canvas(recorder),
            const Size(180, 320),
            image,
            framing,
            seen,
          );
          final painted = await _bytes(
            await recorder.endRecording().toImage(180, 320),
          );
          // Off only along the edges, where the two round differently.
          var off = 0;
          for (var i = 0; i < shown.length; i += 4) {
            if ((shown[i] - painted[i]).abs() > 40 ||
                (shown[i + 1] - painted[i + 1]).abs() > 40 ||
                (shown[i + 2] - painted[i + 2]).abs() > 40) {
              off++;
            }
          }
          expect(
            off,
            lessThan(shown.length / 4 * .03),
            reason: '$border $seen $filter',
          );
        });
      }
    }
  });
}
