import 'package:mre_quran/features/ayah_video/domain/video_filter.dart';

import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/video_shape.dart';
import 'package:mre_quran/features/ayah_video/domain/video_timeline.dart';
import 'package:mre_quran/features/ayah_video/presentation/video_art.dart';
import 'package:mre_quran/features/ayah_video/presentation/video_framed.dart';

import '../../helpers/quran_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => loadQuranFonts(mushafScript: true, uiFont: true));

  final words = 'هُوَ ٱلَّذِي يُرِيكُمُ ٱلۡبَرۡقَ خَوۡفٗا وَطَمَعٗا وَيُنشِئُ ٱلسَّحَابَ ٱلثِّقَالَ\u00A0ﰋ'
      .split(' ');
  VideoArt art({
    VideoTimeline? timeline,
    VideoFraming? framing,
    double place = 0,
  }) => VideoArt(
    place: place,
    textScale: framing == null ? 1 : AyahVideoDesign.textScales.$2,
    framing:
        framing ??
        (
          shape: VideoShape.tall,
          border: VideoBorder.none,
          inner: VideoFrames.inner,
          corner: .045,
          colour: VideoFrames.colour,
          filter: VideoFilter.none,
          adjust: noAdjust,
        ),
    timeline:
        timeline ??
        VideoTimeline(
          words: words,
          starts: const [600, 1020, 1910, 3060, 3870, 4690, 6280, 8450, 9610],
          parts: const [],
          totalMs: 11500,
          ayahStarts: const {0},
        ),
    fontFamily: 'KfgqpcHafs',
    caption: (
      title: 'سورة الرعد',
      reciter: 'المنشاوي',
      ownText: 'محمد',
      app: 'مصحفي',
    ),
  );

  Future<ui.Image> decoded(Uint8List png) async =>
      (await (await ui.instantiateImageCodec(png)).getNextFrame()).image;

  test(
    'every letter lies in its line, begins where the last ends, in time',
    () async {
      final video = art();
      var lines = 0;
      var before = -1.0;
      await for (final line in video.lineImages()) {
        lines++;
        final image = await decoded(line.png);
        expect(
          line.left + image.width / 2,
          closeTo(VideoShape.tall.width / 2, 2),
        );
        for (var i = 0; i < line.cells.length; i += 5) {
          final [left, top, right, bottom, at] = line.cells.sublist(i, i + 5);
          expect(left, greaterThanOrEqualTo(0));
          expect(top, greaterThanOrEqualTo(0));
          expect(right, lessThanOrEqualTo(image.width));
          expect(bottom, lessThanOrEqualTo(image.height));
          expect(right, greaterThanOrEqualTo(left));
          expect(at, greaterThanOrEqualTo(before));
          before = at;
        }
        expect(line.cells.last, lessThan(line.endMs));
      }
      expect(lines, 3);
      video.dispose();
    },
  );

  test('standing at either end it is not dark, playing it is', () async {
    final video = art();
    Future<int> middle(double nowMs, {required bool dimmed}) async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder)
        ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
      video.paint(canvas, const ui.Size(90, 160), nowMs, dimmed: dimmed);
      final image = await recorder.endRecording().toImage(90, 160);
      final pixels = (await image.toByteData())!;
      // Near the edge, where no word is written.
      return pixels.getUint8((80 * 90 + 1) * 4);
    }

    for (final nowMs in [0.0, 11500.0]) {
      expect(await middle(nowMs, dimmed: true), 0);
      expect(await middle(nowMs, dimmed: false), greaterThan(100));
    }
    video.dispose();
  });

  test('at their largest, words keep inside every shape and border', () async {
    for (final shape in VideoShape.values) {
      for (final (border, place) in [
        for (final border in VideoBorder.values)
          for (final place in const [-1.0, 0.0, 1.0]) (border, place),
      ]) {
        final framing = (
          shape: shape,
          border: border,
          inner: VideoFrames.inners.$1,
          corner: .045,
          colour: VideoFrames.colour,
          filter: VideoFilter.none,
          adjust: noAdjust,
        );
        final video = art(framing: framing, place: place);
        final room = framedRoom(
          ui.Size(shape.width.toDouble(), shape.height.toDouble()),
          framing,
        );
        await for (final line in video.lineImages()) {
          final cells = line.cells;
          final why = '$framing $place';
          expect(line.top, greaterThanOrEqualTo(room.top - 33), reason: why);
          for (var i = 0; i < cells.length; i += 5) {
            expect(line.left + cells[i], greaterThan(room.left), reason: why);
            expect(line.left + cells[i + 2], lessThan(room.right), reason: why);
            expect(line.top + cells[i + 3], lessThan(room.bottom), reason: why);
          }
        }
        final still = await decoded(await video.stillImage());
        expect((still.width, still.height), (shape.width, shape.height));
        video.dispose();
      }
    }
  });

  test('the words are moved up and down, and nowhere else', () async {
    Future<List<(double, double)>> at(double place) async {
      final video = art(place: place);
      final lines = [
        await for (final line in video.lineImages()) (line.left, line.top),
      ];
      video.dispose();
      return lines;
    }

    final up = await at(-1), set = await at(0), down = await at(1);
    // Clear of the edge at the top.
    expect(up.first.$2, greaterThan(20));
    for (var i = 0; i < set.length; i++) {
      expect(up[i].$1, set[i].$1);
      expect(down[i].$1, set[i].$1);
      expect(up[i].$2, lessThan(set[i].$2));
      expect(down[i].$2, greaterThan(set[i].$2));
    }
  });

  test('what stays is as large as the video', () async {
    final video = art();
    final still = await decoded(await video.stillImage());
    expect(
      (still.width, still.height),
      (VideoShape.tall.width, VideoShape.tall.height),
    );
    video.dispose();
  });

  test('the preview shows what has been heard, and no more', () async {
    final video = art();
    Future<int> inkAt(double ms) async {
      final recorder = ui.PictureRecorder();
      video.paint(ui.Canvas(recorder), const ui.Size(360, 640), ms);
      final image = await recorder.endRecording().toImage(360, 640);
      final data = (await image.toByteData())!;
      var ink = 0;
      for (var i = 360 * 4 * 150; i < 360 * 4 * 480; i += 4) {
        if (data.getUint8(i) > 200) ink++;
      }
      return ink;
    }

    final nothing = await inkAt(450);
    final some = await inkAt(3000);
    final all = await inkAt(10800);
    expect(nothing, 0);
    expect(some, greaterThan(50));
    expect(all, greaterThan(some * 2));
    expect(await inkAt(11500), 0);
    video.dispose();
  });
}
