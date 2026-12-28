import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/video_shape.dart';
import 'package:mre_quran/features/ayah_video/presentation/video_preview.dart';

import '../../helpers/ayah_video_app.dart';
import '../../helpers/quran_fonts.dart';

void main() {
  setUpAll(() => loadQuranFonts(mushafScript: true, uiFont: true));

  for (final (name, size, locale, dark, scale) in [
    ('compact Arabic, large text', const Size(360, 640), 'ar', false, 2.0),
    ('English, dark', const Size(390, 844), 'en', true, 1.0),
    ('expanded', const Size(1280, 800), 'ar', false, 1.0),
  ]) {
    testWidgets('shape, border and the way back: $name', (tester) async {
      final app = await pumpAyahVideo(
        tester,
        size: size,
        locale: Locale(locale),
        dark: dark,
        textScale: scale,
      );
      Future<void> press(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await app.settle(6);
      }

      final start = app.design;
      expect(start.shape, VideoShape.tall);
      expect(start.border, VideoBorder.none);
      await press(find.text(locale == 'ar' ? 'الشكل' : 'Style'));
      expect(find.byKey(const ValueKey('videoLookReset')), findsNothing);
      for (final shape in VideoShape.values.reversed) {
        await press(find.byKey(ValueKey('videoShape-${shape.name}')));
        for (final border in VideoBorder.values) {
          await press(find.byKey(ValueKey('videoBorder-${border.name}')));
          expect(app.design.framing, (
            shape: shape,
            border: border,
            inner: VideoFrames.inner,
          ));
          expect(tester.takeException(), isNull);
        }
      }
      expect(AyahVideoDesign.fromJson(app.design.toJson()), app.design);
      await press(find.byKey(const ValueKey('videoLookReset')));
      expect(app.design, start);
    });

    testWidgets('the same preview takes the whole screen: $name', (
      tester,
    ) async {
      final app = await pumpAyahVideo(
        tester,
        size: size,
        locale: Locale(locale),
        dark: dark,
        textScale: scale,
      );
      final before = tester.state(find.byType(VideoPreview));
      final small = tester.getSize(find.byType(VideoPreview)).height;
      // The background is unpacked first, however long that takes here.
      await app.until(() => app.exporter.loops.isNotEmpty);
      final loops = app.exporter.loops.length;
      await tester.tap(find.byKey(const ValueKey('videoFull')));
      await app.settle(6);
      expect(tester.state(find.byType(VideoPreview)), same(before));
      expect(tester.getSize(find.byType(VideoPreview)).height, size.height);
      expect(size.height, greaterThan(small));
      expect(app.exporter.loops, hasLength(loops));
      // The phone's back button gives the editor back, and does not leave it.
      await tester.binding.handlePopRoute();
      await app.settle(6);
      expect(find.byKey(const ValueKey('videoShare')), findsOneWidget);
      expect(tester.state(find.byType(VideoPreview)), same(before));
      expect(tester.takeException(), isNull);
    });
  }
}
