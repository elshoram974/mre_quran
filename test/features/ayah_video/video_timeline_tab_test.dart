import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/ayah_video/application/video_editor.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/own_clip.dart';
import 'package:mre_quran/features/ayah_video/domain/video_schedule.dart';
import 'package:mre_quran/features/ayah_video/domain/video_text.dart';

import '../../helpers/ayah_video_app.dart';
import '../../helpers/quran_fonts.dart';

const _clips = [
  OwnClip.picture('a.jpg', ms: 3000),
  OwnClip.picture('b.jpg', ms: 3000),
  OwnClip.picture('c.jpg', ms: 3000),
];

void main() {
  setUpAll(() => loadQuranFonts(mushafScript: true, uiFont: true));

  for (final (name, size, locale, dark, scale) in [
    ('compact Arabic, large text', const Size(360, 640), 'ar', false, 2.0),
    ('English, dark', const Size(390, 844), 'en', true, 1.0),
    ('expanded', const Size(1280, 800), 'ar', false, 1.0),
  ]) {
    testWidgets('the timeline changes what is in the video: $name', (
      tester,
    ) async {
      final app = await pumpAyahVideo(
        tester,
        size: size,
        locale: Locale(locale),
        dark: dark,
        textScale: scale,
      );
      final editor = app.container.read(
        videoEditorProvider(app.start).notifier,
      );
      editor.change(
        (d) => d.copyWith(
          scene: const OwnScene(_clips),
          texts: const [VideoText(text: 'دعاء')],
        ),
      );
      await app.settle(6);
      final tab = find.text(locale == 'ar' ? 'المونتاج' : 'Timeline');
      await tester.ensureVisible(tab);
      await tester.pump();
      await tester.tap(tab);
      await app.settle(6);
      final strip = find.byKey(const ValueKey('timelineStrip'));
      await app.until(() => strip.evaluate().isNotEmpty);
      expect(tester.takeException(), isNull);

      List<OwnClip> clips() => (app.design.scene as OwnScene).clips;
      Future<void> see(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pump();
      }

      // The way time runs in this language.
      final forward = locale == 'ar' ? -1.0 : 1.0;

      // Changes made at once are taken back as one; this is another.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 700)),
      );

      // The first picture made longer by its end.
      final trim = find.byKey(const ValueKey('timelineTrim-0'));
      await see(trim);
      await tester.drag(trim, Offset(40 * forward, 0));
      await app.settle(3);
      expect(clips().first.ms, greaterThan(3000));

      // And back.
      final undo = find.byKey(const ValueKey('timelineUndo'));
      await see(undo);
      await tester.tap(undo);
      await app.settle(3);
      expect(clips().first.ms, 3000);

      // The words given a later start.
      final from = find.byKey(const ValueKey('timelineTextFrom-0'));
      await see(from);
      await tester.drag(from, Offset(60 * forward, 0));
      await app.settle(3);
      expect(app.design.texts.single.fromMs, greaterThan(0));

      // Every joint through black.
      final joint = find.byKey(const ValueKey('timelineJoint-1'));
      await see(joint);
      await tester.tap(joint);
      await app.settle(6);
      await tester.tap(find.byKey(const ValueKey('transition-black')));
      await app.settle(3);
      final all = find.byKey(const ValueKey('transitionAll'));
      await see(all);
      await tester.tap(all);
      await app.settle(6);
      expect(clips().map((c) => c.enter), everyElement(VideoTransition.black));

      // The strip dragged moves the video in time.
      final before = app.design;
      await see(strip);
      await tester.drag(strip, Offset(-120 * forward, 0));
      await app.settle(3);
      expect(app.design, before);
      expect(tester.takeException(), isNull);
    });
  }
}
