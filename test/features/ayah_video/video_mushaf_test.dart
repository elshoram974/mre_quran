import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/ayah_video/application/video_editor.dart';
import 'package:mre_quran/features/ayah_video/application/video_parts.dart';
import 'package:mre_quran/features/ayah_video/data/video_exporter.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/mushaf_video.dart';
import 'package:mre_quran/features/ayah_video/domain/video_filter.dart';
import 'package:mre_quran/features/ayah_video/domain/video_shape.dart';
import 'package:mre_quran/features/ayah_video/domain/video_timeline.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';

import '../../helpers/ayah_video_app.dart';
import '../../helpers/quran_fonts.dart';
import '../../helpers/svg_page_fixtures.dart';

const _scene = MushafScene(
  paper: 0xfff5f1e6,
  ink: 0xff222222,
  accent: 0xff805b10,
  highlight: 0x2e805b10,
  frame: 'cartouche',
);

void main() {
  setUpAll(() => loadQuranFonts(mushafScript: true, uiFont: true));

  test('each ayah is lit until the next, over the whole video', () {
    const timeline = VideoTimeline(
      words: ['a', 'b', 'c', 'd'],
      starts: [80, 900, 2000, 3100],
      parts: [],
      totalMs: 5000,
      ayahStarts: {2, 0},
    );
    const refs = [AyahRef(2, 6), AyahRef(2, 7), AyahRef(2, 8)];
    expect(ayahSpans(timeline, refs), const [
      (ref: AyahRef(2, 6), startMs: 0, endMs: 2000),
      // The third has not come yet: the second lasts to the end so far.
      (ref: AyahRef(2, 7), startMs: 2000, endMs: 5000),
    ]);
  });

  test('the scene is kept with its colours', () {
    expect(VideoScene.fromJson(_scene.toJson()), _scene);
    const other = MushafScene(
      paper: 0xff161b26,
      ink: 0xffeeeeee,
      accent: 0xffd9b56a,
      highlight: 0x47d9b56a,
      frame: 'cartouche',
    );
    expect(other, isNot(_scene));
  });

  for (final (name, size, locale, dark) in [
    ('compact Arabic', const Size(360, 640), 'ar', false),
    ('English, dark', const Size(390, 844), 'en', true),
    ('expanded', const Size(1280, 800), 'ar', false),
  ]) {
    testWidgets('the page itself is made into the video: $name', (
      tester,
    ) async {
      final root = Directory.systemTemp.createTempSync('mushaf_pages');
      addTearDown(() => root.deleteSync(recursive: true));
      final server = FakePageServer();
      final app = await pumpAyahVideo(
        tester,
        size: size,
        locale: Locale(locale),
        dark: dark,
        range: const AyahRange(AyahRef(2, 15), AyahRef(2, 16)),
        overrides: [_pages(root, server)],
      );
      final tile = find.byKey(const ValueKey('videoMushaf'));
      await tester.ensureVisible(tile);
      await tester.pump();
      await tester.tap(tile);
      await app.settle(20);
      final chosen = app.design.scene as MushafScene;
      expect(chosen.paper, isNot(chosen.ink));
      // Nothing of a printed page is framed, tinted or adjusted.
      expect(app.design.seenFraming.border, VideoBorder.none);
      expect(app.design.seenFraming.filter, VideoFilter.none);
      expect(find.text(locale == 'ar' ? 'تعديل' : 'Adjust'), findsNothing);
      expect(tester.takeException(), isNull);

      final job = await _made(app);
      expect(job.lines, isEmpty);
      expect(job.scenes.single.isImage, isTrue);
      expect(job.borderColour, isNull);
      // The wash of each ayah, then the one page they are both on.
      final [first, second, page] = job.layers;
      expect(job.layers.every((layer) => !layer.above), isTrue);
      expect(first.time.startMs, 0);
      expect(second.time.startMs, first.time.endMs);
      expect(second.time.endMs, job.totalMs);
      expect((page.time.startMs, page.time.endMs), (0, job.totalMs));

      // Cut into parts, each keeps what is lit and shown during it.
      final part = videoPartOf(
        job,
        (fromMs: second.time.startMs, toMs: job.totalMs),
        clips: const [],
        output: 'part.mp4',
      );
      expect(part.layers, hasLength(2));
      expect(part.layers.first.time.startMs, 0);
    });
  }

  testWidgets('the page turns with the recitation, in another reading too', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('mushaf_pages');
    addTearDown(() => root.deleteSync(recursive: true));
    final app = await pumpAyahVideo(
      tester,
      range: const AyahRange(AyahRef(2, 16), AyahRef(2, 17)),
      overrides: [_pages(root, FakePageServer())],
    );
    final editor = app.container.read(videoEditorProvider(app.start).notifier);
    unawaited(editor.read(MushafEditions.warsh.id));
    await app.until(() => app.design.editionId == MushafEditions.warsh.id);
    editor.change((d) => d.copyWith(scene: _scene));
    await app.settle(20);
    expect(app.design.editionId, MushafEditions.warsh.id);
    final job = await _made(app);
    // Both pages, one after the other, after what is lit on them.
    final pages = job.layers.sublist(job.layers.length - 2);
    expect(pages.first.time.startMs, 0);
    expect(pages.last.time.startMs, pages.first.time.endMs);
    expect(pages.last.time.endMs, job.totalMs);
  });

  testWidgets('without the page no video is made, and it can be tried again', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('mushaf_pages');
    addTearDown(() => root.deleteSync(recursive: true));
    final server = FakePageServer()..offline = true;
    final app = await pumpAyahVideo(
      tester,
      range: const AyahRange.single(AyahRef(2, 15)),
      overrides: [_pages(root, server)],
    );
    app.container
        .read(videoEditorProvider(app.start).notifier)
        .change((d) => d.copyWith(scene: _scene));
    final share = find.byKey(const ValueKey('videoShare'));
    final failed = find.textContaining('تعذّر تحميل صفحات المصحف');
    await app.until(() => failed.evaluate().isNotEmpty);
    expect(failed, findsOneWidget);
    expect(tester.widget<FilledButton>(share).onPressed, isNull);

    server.offline = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await app.until(() => tester.widget<FilledButton>(share).onPressed != null);
    expect(failed, findsNothing);
    expect(tester.widget<FilledButton>(share).onPressed, isNotNull);
  });
}

/// The pages served from the fixtures into [root].
Override _pages(Directory root, FakePageServer server) =>
    svgPageStoreProvider.overrideWith(
      (ref, edition) => SvgPageStore(
        root: () async => Directory('${root.path}/${edition.id}'),
        manifest: () async => fixtureManifest(pages: 604),
        fetch: server.fetch,
      ),
    );

/// Makes the video and gives what the phone was asked for.
Future<VideoJob> _made(AyahVideoHarness app) async {
  final share = find.byKey(const ValueKey('videoShare'));
  await app.until(
    () => app.tester.widget<FilledButton>(share).onPressed != null,
  );
  await app.tester.tap(share);
  for (var i = 0; i < 5 && app.sharer.videos.isEmpty; i++) {
    await app.until(() => app.sharer.videos.isNotEmpty);
  }
  return app.exporter.jobs.single;
}
