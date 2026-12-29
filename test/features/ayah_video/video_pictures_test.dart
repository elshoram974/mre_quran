import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/ayah_video/application/video_editor.dart';
import 'package:mre_quran/features/ayah_video/data/made_videos_store.dart';
import 'package:mre_quran/features/ayah_video/data/own_scene_picker.dart';
import 'package:mre_quran/features/ayah_video/domain/video_text.dart';

import '../../helpers/ayah_video_app.dart';
import '../../helpers/quran_fonts.dart';

/// A picture twice as wide as it is tall.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAACgAAAAUCAYAAAD/Rn+7AAAAMElEQVR4nO3OsQ0AAAjDsJ7O'
  '5+UKFIYM3p1O+lnogEGDdMCgQTpg0CAdMGiQDhi8toT2yioiEGpUAAAAAElFTkSuQmCC',
);

void main() {
  setUpAll(() => loadQuranFonts(mushafScript: true, uiFont: true));

  test('a picture is kept as it is put, and its size has its own range', () {
    const picture = VideoText(picture: 'a.png', y: .4, angle: 10);
    expect(VideoText.fromJson(picture.toJson()), picture);
    expect(picture.copyWith(size: 0).size, VideoText.pictureSizes.$1);
    expect(picture.copyWith(size: .3).picture, 'a.png');
    expect(picture.during(1000, 5000).picture, 'a.png');
    expect(const VideoText(text: 'x').copyWith(size: 0).size, .6);
  });

  for (final (name, size, locale, dark, scale) in [
    ('compact Arabic, large text', const Size(360, 640), 'ar', false, 2.0),
    ('English, dark', const Size(390, 844), 'en', true, 1.0),
    ('expanded', const Size(1280, 800), 'ar', false, 1.0),
  ]) {
    testWidgets('a picture is put over the video and made into it: $name', (
      tester,
    ) async {
      final folder = Directory.systemTemp.createTempSync('video_picture');
      addTearDown(() => folder.deleteSync(recursive: true));
      final file = File('${folder.path}/mine.png')..writeAsBytesSync(_png);
      final app = await pumpAyahVideo(
        tester,
        size: size,
        locale: Locale(locale),
        dark: dark,
        textScale: scale,
        folder: folder,
        overrides: [
          videoPicturePickerProvider.overrideWithValue(() async => file.path),
        ],
      );
      Future<void> press(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await app.settle(8);
      }

      await press(find.text(locale == 'ar' ? 'الكتابة' : 'Writing'));
      await press(find.byKey(const ValueKey('videoPictureAdd')));
      expect(app.design.texts.single.picture, file.path);
      // Words have no font to choose here.
      expect(find.byKey(const ValueKey('videoTextWords')), findsNothing);
      expect(find.byKey(const ValueKey('videoBold')), findsNothing);
      expect(tester.takeException(), isNull);

      // Put at the very bottom it still stops over what the video is of.
      app.container
          .read(videoEditorProvider(app.start).notifier)
          .change(
            (d) => d.copyWith(texts: [d.texts.single.copyWith(y: 1, size: 9)]),
          );
      await app.settle(8);
      final share = find.byKey(const ValueKey('videoShare'));
      await app.until(
        () => tester.widget<FilledButton>(share).onPressed != null,
      );
      await tester.tap(share);
      await app.until(() => app.sharer.videos.isNotEmpty);
      final job = app.exporter.jobs.single;
      final layer = job.layers.single;
      expect(layer.above, isTrue);
      expect(layer.picture, isNotNull);
      expect((layer.time.startMs, layer.time.endMs), (0, job.totalMs));
      expect((layer.time.inMs, layer.time.outMs), (0, 0));

      // The video keeps its own copy, and finds it once the first is gone.
      file.deleteSync();
      final made = await tester.runAsync(
        () => MadeVideosStore(directory: () async => folder).all(),
      );
      final kept = made!.single.design.texts.single.picture!;
      expect(kept, isNot(file.path));
      expect(File(kept).existsSync(), isTrue);
    });
  }
}
