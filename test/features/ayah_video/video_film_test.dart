import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/ayah_video/presentation/video_film.dart';

void main() {
  testWidgets('a film kept on its side is turned to stand in its own size', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Center(
        child: VideoFilm((texture: 1, width: 90, height: 160, turns: 1)),
      ),
    );
    expect(tester.getSize(find.byType(VideoFilm)), const Size(90, 160));
    // What the phone draws is as wide as the film is high.
    expect(
      tester.renderObject<RenderBox>(find.byType(Texture)).size,
      const Size(160, 90),
    );
    expect(tester.getRect(find.byType(Texture)).size, const Size(90, 160));
  });
}
