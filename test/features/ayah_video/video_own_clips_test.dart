import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/ayah_video/application/video_editor.dart';
import 'package:mre_quran/features/ayah_video/data/own_scene_picker.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/own_clip.dart';
import 'package:mre_quran/features/ayah_video/domain/video_sound.dart';

import '../../helpers/ayah_video_app.dart';
import '../../helpers/quran_fonts.dart';

const _picture = OwnClip.picture('a.jpg');
const _film = OwnClip.film('b.mp4', lengthMs: 8000);

void main() {
  for (final (name, left) in [
    ('the film shown is taken out', [_picture]),
    (
      'its file is changed',
      [_picture, const OwnClip.film('c.mp4', lengthMs: 8000)],
    ),
  ]) {
    testWidgets('the preview lets go of a film when $name', (tester) async {
      final app = await pumpAyahVideo(tester);
      app.exporter.textures = true;
      final editor = app.container.read(
        videoEditorProvider(app.start).notifier,
      );
      editor.change(
        (d) => d.copyWith(scene: const OwnScene([_picture, _film])),
      );
      await app.settle();
      // Moved into the film, so it is the clip shown.
      final slider = find.byWidgetPredicate(
        (widget) => widget is Slider && widget.key == null,
      );
      await app.until(
        () => tester.widgetList<Slider>(slider).first.onChanged != null,
      );
      final whole = tester.widgetList<Slider>(slider).first.max;
      tester.widgetList<Slider>(slider).first.onChanged!(whole * .5);
      final shown = app.design.scene as OwnScene;
      await app.until(() => app.exporter.loops.contains(_film.path));
      expect(shown.indexAt(whole * .5), 1);
      final opened = app.exporter.loops.length;
      editor.change((d) => d.copyWith(scene: OwnScene(left)));
      await app.settle();
      // Its texture is given up, or given over to the next file, which the
      // phone does as it opens it.
      if (left.length == 1) expect(app.exporter.closed, contains(opened));
      if (left.length > 1) {
        expect(app.exporter.loops.length, greaterThan(opened));
        expect(app.exporter.loops.last, 'c.mp4');
      }
    });
  }

  setUpAll(() => loadQuranFonts(mushafScript: true, uiFont: true));

  test('clips go round in their order, each for its own time', () {
    final scene = OwnScene([_picture, _film.cut(2000, 5000)]);
    expect(scene.roundMs, 8000);
    expect([0, 4999, 5000, 7999, 8000, 13000].map(scene.indexAt), [
      0,
      0,
      1,
      1,
      0,
      1,
    ]);
    expect(VideoScene.fromJson(scene.toJson()), scene);
    expect(VideoScene.fromJson({'own': <Object?>[]}), isNull);
  });

  testWidgets('made of their own, it is made once and shared twice', (
    tester,
  ) async {
    final folder = Directory.systemTemp.createTempSync('own_clips');
    addTearDown(() => folder.deleteSync(recursive: true));
    final film = File('${folder.path}/mine.mp4')..writeAsBytesSync([1]);
    final app = await pumpAyahVideo(tester);
    app.container
        .read(videoEditorProvider(app.start).notifier)
        .change(
          (design) => design.copyWith(
            scene: OwnScene([
              OwnClip.film(film.path, lengthMs: 8000, startMs: 2000),
            ]),
          ),
        );
    final share = find.byKey(const ValueKey('videoShare'));
    for (final times in [1, 2]) {
      await app.until(
        () => tester.widget<FilledButton>(share).onPressed != null,
      );
      await tester.tap(share);
      await app.until(() => app.sharer.videos.length == times);
      expect(app.sharer.videos, hasLength(times));
    }
    final scene = app.exporter.jobs.single.scenes.single;
    expect((scene.path, scene.startMs, scene.endMs), (film.path, 2000, 8000));
  });

  for (final (name, size, locale, scale) in [
    ('compact Arabic', const Size(360, 640), 'ar', 2.0),
    ('English', const Size(390, 844), 'en', 1.0),
    ('expanded', const Size(1280, 800), 'ar', 1.0),
  ]) {
    testWidgets('several are added, cut, moved and removed: $name', (
      tester,
    ) async {
      final asked = <int>[];
      final app = await pumpAyahVideo(
        tester,
        size: size,
        locale: Locale(locale),
        textScale: scale,
        overrides: [
          ownClipPickerProvider.overrideWithValue((most) async {
            asked.add(most);
            return (clips: [_picture, _film], unread: 0);
          }),
        ],
      );
      List<OwnClip> clips() => (app.design.scene as OwnScene).clips;
      Future<void> press(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await app.settle();
      }

      await press(find.text(locale == 'ar' ? 'الخلفية' : 'Background'));
      await press(find.byKey(const ValueKey('videoOwn')));
      expect(clips(), [_picture, _film]);
      await press(find.byKey(const ValueKey('videoClipAdd')));
      expect(clips(), hasLength(4));
      expect(asked, [OwnClip.most, OwnClip.most - 2]);

      await press(find.byKey(const ValueKey('videoClip-1')));
      // Cut from its start.
      final slider = find.byKey(const ValueKey('videoClipCut'));
      final box = tester.getRect(slider);
      final rtl = locale == 'ar';
      final from = Offset(rtl ? box.right - 24 : box.left + 24, box.center.dy);
      await tester.dragFrom(from, Offset((rtl ? -1 : 1) * box.width / 4, 0));
      await app.settle();
      expect(clips()[1].startMs, greaterThan(0));
      expect(clips()[1].endMs, 8000);

      // Its sound is off until asked for, and stays low.
      Navigator.of(tester.element(slider)).pop();
      await app.settle();
      await press(find.text(locale == 'ar' ? 'الصوت' : 'Sound'));
      expect(app.design.filmSound, 0);
      final level = find.byKey(const ValueKey('videoFilmSound'));
      await tester.ensureVisible(level);
      await tester.pump();
      await tester.tap(level);
      await app.settle();
      expect(app.design.filmSound, greaterThan(0));
      final film = app.sound.film;
      if (film != null) {
        expect(film.gain, lessThanOrEqualTo(VideoSound.filmMost));
      }
      await press(find.text(locale == 'ar' ? 'الخلفية' : 'Background'));
      await press(find.byKey(const ValueKey('videoClip-1')));

      final cut = clips()[1];
      await press(find.byKey(const ValueKey('videoClipEarlier')));
      expect(clips().first, cut);
      await press(find.byKey(const ValueKey('videoClipRemove')));
      expect(clips(), [_picture, _picture, _film]);
      expect(tester.takeException(), isNull);

      // All taken out: a background of the app's comes back.
      for (var i = 0; i < 3; i++) {
        await press(find.byKey(const ValueKey('videoClip-0')));
        await press(find.byKey(const ValueKey('videoClipRemove')));
      }
      expect(app.design.scene, isA<OfferedScene>());
    });
  }
}
