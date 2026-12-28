import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/video_shape.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';

void main() {
  const design = AyahVideoDesign(
    editionId: 'hafs-kfqc',
    range: AyahRange(AyahRef(1, 1), AyahRef(1, 7)),
    reciterId: 'a',
    scene: OfferedScene('clouds'),
  );

  test("a video's own corners are square until the person rounds them", () {
    expect(design.framing.cut, isFalse);
    expect(design.framing.corner, 0);
    final round = design.copyWith(edge: .1);
    expect(round.framing.cut, isTrue);
    expect(AyahVideoDesign.fromJson(round.toJson()), round);
    expect(round.asSet().framing.cut, isFalse);
  });

  test('a video kept before corners could be cut stays square', () {
    final old = design.toJson()..remove('edge');
    expect(AyahVideoDesign.fromJson(old)!.framing.corner, 0);
  });

  test("a frame keeps its own corners, apart from the video's", () {
    final framed = design.copyWith(border: VideoBorder.glass, edge: .1);
    expect(framed.framing.corner, VideoFrames.corner);
    expect(framed.framing.cut, isFalse);
  });
}
