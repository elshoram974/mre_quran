import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/application/video_editor.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/video_filter.dart';
import 'package:mre_quran/features/ayah_video/domain/video_shape.dart';
import 'package:mre_quran/features/ayah_video/domain/video_text.dart';
import 'package:mre_quran/features/ayah_video/domain/video_timeline.dart';
import 'package:mre_quran/features/ayah_video/presentation/video_art.dart';
import 'package:mre_quran/features/ayah_video/presentation/video_framed.dart';

import '../../helpers/ayah_video_app.dart';

VideoArt _art(
  List<VideoText> texts, [
  VideoShape shape = VideoShape.tall,
  VideoBorder border = VideoBorder.none,
]) => VideoArt(
  texts: texts,
  framing: (
    shape: shape,
    border: border,
    inner: VideoFrames.inners.$1,
    corner: .045,
    colour: VideoFrames.colour,
    filter: VideoFilter.none,
    adjust: noAdjust,
  ),
  timeline: const VideoTimeline(
    words: ['a', 'b'],
    starts: [100, 900],
    parts: [],
    totalMs: 3000,
    ayahStarts: {0},
  ),
  fontFamily: 'KfgqpcHafs',
  caption: (title: 'x', reciter: null, ownText: null, app: null),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a text is kept with its video, and an older video has none', () {
    const text = VideoText(
      text: 'سبحان الله',
      x: .2,
      y: .8,
      size: 2,
      font: VideoFont.ruqaa,
      bold: true,
      shadow: VideoTextShadow.box,
      colour: 0xFF000000,
    );
    expect(VideoText.fromJson(text.toJson()), text);
    final design = AyahVideoDesign.fromJson({
      'edition': 'hafs',
      'from': [1, 1],
      'to': [1, 2],
      'reciter': 'r',
      'scene': const OfferedScene('sea').toJson(),
      'firstWord': 0,
      'showReciter': true,
      'ownText': '',
    })!;
    expect(design.texts, isEmpty);
    final written = design.copyWith(texts: [text]);
    expect(AyahVideoDesign.fromJson(written.toJson()), written);
    // The look goes back; what the person wrote stays.
    expect(written.asSet().texts, [text]);
  });

  test('a text stays whole inside every shape and border', () {
    for (final shape in VideoShape.values) {
      for (final border in VideoBorder.values) {
        final canvas = Size(360, 360 / shape.aspectRatio);
        // Drawn at half the video's pixels, as the art lays it.
        final half = Size(shape.width / 2, shape.height / 2);
        final drawn = framedRoom(
          half,
          _art(const [], shape, border).framing,
        ).outerRect;
        final by = canvas.width / half.width;
        final room = Rect.fromLTRB(
          drawn.left * by,
          drawn.top * by,
          drawn.right * by,
          drawn.bottom * by,
        );
        for (final at in const [0.0, 1.0]) {
          final art = _art(
            [VideoText(text: 'محمد Mohammed 12', x: at, y: at, size: 3)],
            shape,
            border,
          );
          final rect = art.textRect(0, canvas)!;
          final why = '$shape $border $at';
          expect(rect.left, greaterThanOrEqualTo(room.left), reason: why);
          expect(rect.right, lessThanOrEqualTo(room.right), reason: why);
          expect(rect.top, greaterThanOrEqualTo(room.top), reason: why);
          expect(rect.bottom, lessThanOrEqualTo(room.bottom), reason: why);
          art.dispose();
        }
      }
    }
  });

  test(
    'a finger finds a text and carries it; the copy for the film has it',
    () {
      const canvas = Size(360, 640);
      final art = _art(const [VideoText(text: 'one', y: .2), VideoText()]);
      final at = art.textRect(0, canvas)!.center;
      expect(art.textAt(at, canvas), 0);
      expect(art.textAt(const Offset(10, 600), canvas), isNull);
      // Nothing written takes no finger.
      expect(art.textRect(1, canvas), isNull);
      final moved = art.moved(
        0,
        art.written.value.first,
        const Offset(0, 100),
        canvas,
      );
      art.write([moved, art.written.value.last]);
      expect(art.textRect(0, canvas)!.center.dy, closeTo(at.dy + 100, 1));
      final copy = art.copy();
      expect(copy.written.value, art.written.value);
      expect(copy.textRect(0, canvas), art.textRect(0, canvas));
      copy.dispose();
      art.dispose();
    },
  );

  testWidgets('a text is written, styled, carried and removed', (tester) async {
    final app = await pumpAyahVideo(tester);
    app.container
        .read(videoEditorProvider(app.start).notifier)
        .change(
          (d) => d.copyWith(texts: const [VideoText(text: 'hello', y: .2)]),
        );
    await app.settle();
    final preview = find.byKey(const ValueKey('videoMove'));
    final canvas = tester.getRect(preview);
    Offset textAt() =>
        canvas.topLeft + Offset(canvas.width / 2, canvas.height * .2);
    // A tap on it opens it.
    await tester.tapAt(textAt());
    await app.settle();
    expect(find.byKey(const ValueKey('videoTextWords')), findsOneWidget);
    // Carried down, and nothing behind it moves.
    final scene = app.design.scene;
    await tester.dragFrom(textAt(), Offset(0, canvas.height * .4));
    await app.settle();
    expect(app.design.texts.single.y, greaterThan(.4));
    expect(app.design.scene, scene);
    Future<void> press(String key) async {
      final chip = find.byKey(ValueKey(key));
      await tester.ensureVisible(chip);
      await tester.pump();
      await tester.tap(chip);
      await app.settle();
    }

    await press('videoFont-cairo');
    await press('videoShadow-strong');
    await press('videoTextColour-1');
    await press('videoBold');
    final text = app.design.texts.single;
    expect(text.font, VideoFont.cairo);
    expect(text.shadow, VideoTextShadow.strong);
    expect(text.colour, isNot(0xFFFFFFFF));
    expect(text.bold, isTrue);
    await press('videoTextAdd');
    expect(app.design.texts, hasLength(2));
    await press('videoTextRemove');
    expect(app.design.texts.single.text, 'hello');
    expect(tester.takeException(), isNull);
  });

  test('a tilt is kept, and held to what is offered', () {
    const text = VideoText(text: 'x');
    final tilted = text.copyWith(angle: 30, font: VideoFont.rakkas);
    expect(VideoText.fromJson(tilted.toJson()), tilted);
    expect(tilted.during(0, 2000).angle, 30);
    expect(text.copyWith(angle: 90).angle, VideoText.tilt);
    expect(text.toJson(), isNot(contains('angle')));
  });
}
