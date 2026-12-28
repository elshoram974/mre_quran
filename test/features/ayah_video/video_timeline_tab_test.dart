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
      final chosen = find.byKey(const ValueKey('timelineClip-0'));
      await see(chosen);
      await tester.tap(chosen);
      await app.settle(3);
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

  testWidgets('an end drawn out slowly by a finger is kept', (tester) async {
    final app = await pumpAyahVideo(tester, size: const Size(412, 915));
    app.container
        .read(videoEditorProvider(app.start).notifier)
        .change((d) => d.copyWith(scene: const OwnScene(_clips)));
    await app.settle(6);
    await tester.tap(find.text('المونتاج'));
    await app.settle(6);
    final strip = find.byKey(const ValueKey('timelineStrip'));
    await app.until(() => strip.evaluate().isNotEmpty);
    int first() => (app.design.scene as OwnScene).clips.first.ms;
    final chosen = find.byKey(const ValueKey('timelineClip-0'));
    await tester.ensureVisible(chosen);
    await tester.tap(chosen);
    await app.settle(3);

    // Longer, past where the clips' round changes, then shorter again.
    for (final (by, longer) in [(-50.0, true), (40.0, false)]) {
      final trim = find.byKey(const ValueKey('timelineTrim-0'));
      await tester.ensureVisible(trim);
      await app.settle(3);
      final before = first();
      await tester.timedDrag(trim, Offset(by, 0), const Duration(seconds: 2));
      await app.settle(6);
      expect(first(), longer ? greaterThan(before) : lessThan(before));
    }

    // Nothing is left held: the strip still goes where the video goes.
    final scroll = tester.widget<SingleChildScrollView>(strip).controller!;
    final at = scroll.offset;
    await tester.tap(find.byKey(const ValueKey('videoBack')));
    await app.settle(3);
    expect(scroll.offset, isNot(closeTo(at, 1)));
  });

  for (final (name, locale) in [('Arabic', 'ar'), ('English', 'en')]) {
    testWidgets('a film is cut by either end once chosen: $name', (
      tester,
    ) async {
      final app = await pumpAyahVideo(tester, locale: Locale(locale));
      app.container
          .read(videoEditorProvider(app.start).notifier)
          .change(
            (d) => d.copyWith(
              scene: const OwnScene([
                OwnClip.film('b.mp4', lengthMs: 8000),
                OwnClip.picture('a.jpg', ms: 3000),
              ]),
            ),
          );
      await app.settle(6);
      await tester.tap(find.text(locale == 'ar' ? 'المونتاج' : 'Timeline'));
      await app.settle(6);
      final strip = find.byKey(const ValueKey('timelineStrip'));
      await app.until(() => strip.evaluate().isNotEmpty);
      final clip = find.byKey(const ValueKey('timelineClip-0'));
      await tester.ensureVisible(clip);
      await tester.tap(clip);
      await app.settle(3);
      OwnClip film() => (app.design.scene as OwnScene).clips.first;
      final forward = locale == 'ar' ? -1.0 : 1.0;
      final start = find.byKey(const ValueKey('timelineStart-0'));
      // The tap took the line into the clip; its start is scrolled back to.
      await tester.ensureVisible(start);
      await app.settle(3);
      expect(tester.getSize(start).width, greaterThanOrEqualTo(44));
      await tester.drag(start, Offset(60 * forward, 0));
      await app.settle(3);
      expect(film().startMs, greaterThan(300));
      expect(film().endMs, 8000);
      final startMs = film().startMs;
      final end = find.byKey(const ValueKey('timelineTrim-0'));
      // The clip is wider than the screen: its end is scrolled to.
      await tester.ensureVisible(end);
      await app.settle(3);
      await tester.drag(end, Offset(-40 * forward, 0));
      await app.settle(3);
      expect(film().endMs, lessThan(8000));
      expect(film().startMs, startMs);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (name, locale) in [('Arabic', 'ar'), ('English', 'en')]) {
    testWidgets('a tap moves the line, which stops at the middle: $name', (
      tester,
    ) async {
      final app = await pumpAyahVideo(tester, locale: Locale(locale));
      app.container
          .read(videoEditorProvider(app.start).notifier)
          .change((d) => d.copyWith(scene: const OwnScene(_clips)));
      await app.settle(6);
      final tab = find.text(locale == 'ar' ? 'المونتاج' : 'Timeline');
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await app.settle(6);
      final strip = find.byKey(const ValueKey('timelineStrip'));
      await app.until(() => strip.evaluate().isNotEmpty);
      await tester.ensureVisible(strip);
      await app.settle(3);
      final box = tester.getRect(strip);
      final rtl = locale == 'ar';
      // How far from the start something is.
      double from(double x) => rtl ? box.right - x : x - box.left;
      Offset point(double along) =>
          Offset(rtl ? box.right - along : box.left + along, box.top + 8);
      double line() =>
          from(tester.getCenter(find.byKey(const ValueKey('timelineLine'))).dx);
      final scroll = tester.widget<SingleChildScrollView>(strip).controller!;

      // Before the middle: the line goes there and nothing else moves.
      scroll.jumpTo(0);
      await app.settle(3);
      final before = scroll.offset;
      await tester.tapAt(point(100));
      await app.settle(3);
      expect(scroll.offset, before);
      expect(line(), closeTo(100, 1));

      // Past it: the line comes back to the middle, over the same moment.
      await tester.tapAt(point(box.width - 40));
      await app.settle(3);
      expect(line(), closeTo(box.width / 2, 1));
      expect(scroll.offset, closeTo(before + box.width / 2 - 40, 1));
      expect(tester.takeException(), isNull);
    });
  }

  for (final (name, locale) in [('Arabic', 'ar'), ('English', 'en')]) {
    testWidgets('two fingers widen and narrow the timeline: $name', (
      tester,
    ) async {
      final app = await pumpAyahVideo(tester, locale: Locale(locale));
      app.container
          .read(videoEditorProvider(app.start).notifier)
          .change((d) => d.copyWith(scene: const OwnScene(_clips)));
      await app.settle(6);
      final tab = find.text(locale == 'ar' ? 'المونتاج' : 'Timeline');
      await tester.ensureVisible(tab);
      await tester.pump();
      await tester.tap(tab);
      await app.settle(6);
      final strip = find.byKey(const ValueKey('timelineStrip'));
      await app.until(() => strip.evaluate().isNotEmpty);
      await tester.ensureVisible(strip);
      await tester.pump();
      final first = find.byKey(const ValueKey('timelineClip-0'));
      final before = tester.getSize(first).width;
      final middle = tester.getCenter(strip);

      Future<void> pinch(double from, double to) async {
        final left = await tester.startGesture(middle - Offset(from, 0));
        final right = await tester.startGesture(middle + Offset(from, 0));
        for (var i = 1; i <= 4; i++) {
          final apart = from + (to - from) * i / 4;
          await left.moveTo(middle - Offset(apart, 0));
          await right.moveTo(middle + Offset(apart, 0));
          await tester.pump();
        }
        await left.up();
        await right.up();
        await app.settle(3);
      }

      await pinch(40, 80);
      expect(tester.getSize(first).width, closeTo(before * 2, 4));
      await pinch(80, 40);
      expect(tester.getSize(first).width, closeTo(before, 4));
      // Nothing was moved or cut by the fingers.
      expect((app.design.scene as OwnScene).clips, _clips);
      expect(tester.takeException(), isNull);
    });
  }
}
