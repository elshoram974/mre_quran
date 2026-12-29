import 'package:mre_quran/features/ayah_video/application/video_editor.dart';
import 'package:mre_quran/features/ayah_video/domain/video_filter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/video_shape.dart';
import 'package:mre_quran/features/ayah_video/presentation/video_preview.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';

import '../../helpers/ayah_video_app.dart';
import '../../helpers/quran_fonts.dart';

void main() {
  setUpAll(() => loadQuranFonts(mushafScript: true, uiFont: true));

  test('a design saved before these choices opens as it was', () {
    const old = AyahVideoDesign(
      editionId: 'hafs',
      range: AyahRange(AyahRef(1, 1), AyahRef(1, 2)),
      reciterId: 'alafasy',
      scene: OfferedScene('stars'),
    );
    final json = old.toJson()
      ..remove('borderColour')
      ..remove('wordsPlace');
    expect(AyahVideoDesign.fromJson(json), old);
  });

  test('the colours are one matrix, the filter first and then the turns', () {
    expect(videoColourMatrix(VideoFilter.none, noAdjust), isNull);
    expect(
      videoColourMatrix(VideoFilter.warm, noAdjust),
      VideoFilter.warm.matrix,
    );
    // All colour taken away is the same grey in each of the three.
    final grey = videoColourMatrix(VideoFilter.none, (
      brightness: 0,
      contrast: 0,
      saturation: -1,
    ))!;
    expect(grey.sublist(0, 4), grey.sublist(4, 8));
    expect(grey.sublist(0, 3), VideoFilter.mono.matrix.sublist(0, 3));
    // Lifted: what is added grows, and nothing else changes.
    final lifted = videoColourMatrix(VideoFilter.none, (
      brightness: .8,
      contrast: 0,
      saturation: 0,
    ))!;
    expect(lifted[3], closeTo(.2, 1e-9));
    expect(lifted[0], closeTo(1, 1e-9));
  });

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
            // Square as set, with a border or without.
            corner: 0,
            colour: VideoFrames.colour,
            filter: VideoFilter.none,
            adjust: noAdjust,
          ));
          expect(tester.takeException(), isNull);
        }
      }
      // A colour of one's own, mixed, and the words moved.
      for (final key in ['videoColourHue', 'videoColourLight']) {
        final slider = find.byKey(ValueKey(key));
        await tester.ensureVisible(slider);
        await tester.pump();
        await tester.drag(slider, const Offset(40, 0));
        await app.settle(3);
      }
      expect(app.design.borderColour, isNot(VideoFrames.colour));
      final words = find.byKey(const ValueKey('videoWordsPlace'));
      await tester.ensureVisible(words);
      await tester.pump();
      await tester.drag(words, const Offset(60, 0));
      await app.settle(3);
      expect(app.design.wordsPlace, isNot(0));
      // The background's own changes are with the backgrounds.
      await press(find.text(locale == 'ar' ? 'الخلفية' : 'Background'));
      await press(find.text(locale == 'ar' ? 'تعديل' : 'Adjust'));
      for (final key in [
        'videoBrightness',
        'videoContrast',
        'videoSaturation',
      ]) {
        final slider = find.byKey(ValueKey(key));
        await tester.ensureVisible(slider);
        await tester.pump();
        await tester.drag(slider, Offset(locale == 'ar' ? -60 : 60, 0));
        await app.settle(3);
      }
      expect(app.design.adjust.brightness, greaterThan(0));
      expect(app.design.adjust.contrast, greaterThan(0));
      expect(app.design.adjust.saturation, greaterThan(0));
      for (final filter in VideoFilter.values.reversed) {
        await press(find.byKey(ValueKey('videoFilter-${filter.name}')));
        expect(app.design.filter, filter);
      }
      await press(find.byKey(const ValueKey('videoFilter-warm')));
      // The background enlarged, then moved by hand; the film is not opened
      // again for it.
      final zoom = find.byKey(const ValueKey('videoZoom'));
      await tester.ensureVisible(zoom);
      await tester.pump();
      await tester.drag(zoom, Offset(locale == 'ar' ? -60 : 60, 0));
      await app.settle(3);
      final enlarged = app.design.scene.viewOf(0);
      expect(enlarged.zoom, greaterThan(1));
      final opened = app.exporter.loops.length;
      await tester.drag(
        find.byKey(const ValueKey('videoMove')),
        const Offset(30, 30),
      );
      await app.settle(3);
      expect(app.design.scene.viewOf(0), isNot(enlarged));
      expect(app.design.scene.viewOf(0).zoom, enlarged.zoom);
      expect(app.exporter.loops.length, opened);
      expect(tester.takeException(), isNull);
      expect(AyahVideoDesign.fromJson(app.design.toJson()), app.design);
      await press(find.byKey(const ValueKey('videoBackgroundReset')));
      expect(app.design.adjust, noAdjust);
      expect(app.design.filter, VideoFilter.none);
      expect(app.design.scene, start.scene);
      await press(find.text(locale == 'ar' ? 'الشكل' : 'Style'));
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

  testWidgets('the whole-screen button leaves the words their top', (
    tester,
  ) async {
    final app = await pumpAyahVideo(tester);
    final full = find.byKey(const ValueKey('videoFull'));
    final top = tester.getRect(full).top;
    app.container
        .read(videoEditorProvider(app.start).notifier)
        .change((d) => d.copyWith(wordsPlace: -1));
    await app.settle();
    await app.until(() => tester.getRect(full).top > top);
  });
}
