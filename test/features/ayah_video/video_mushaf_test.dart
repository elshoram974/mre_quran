import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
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
import 'package:mre_quran/features/ayah_video/presentation/video_mushaf.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/data/svg_page_store.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/mushaf/domain/svg_manifest.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';
import 'package:mre_quran/features/tools/domain/tools_feature.dart';
import 'package:mre_quran/features/tools/presentation/tools_feature_view.dart';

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

  test('an ayah over two pages is lit on each for its share of the time', () {
    const spans = [
      (ref: AyahRef(4, 43), startMs: 0, endMs: 1000),
      (ref: AyahRef(4, 44), startMs: 1000, endMs: 5000),
    ];
    expect(
      pageSpans(spans, {
        const AyahRef(4, 43): [(page: 85, share: 1)],
        const AyahRef(4, 44): [(page: 85, share: 30), (page: 86, share: 10)],
      }),
      const [
        (span: (ref: AyahRef(4, 43), startMs: 0, endMs: 1000), page: 85),
        (span: (ref: AyahRef(4, 44), startMs: 1000, endMs: 4000), page: 85),
        (span: (ref: AyahRef(4, 44), startMs: 4000, endMs: 5000), page: 86),
      ],
    );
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
        range: const AyahRange(AyahRef(2, 14), AyahRef(2, 15)),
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
    // The second ayah runs over both pages: lit on one, then on the other.
    final [first, before, after, third, fourth] = job.layers;
    expect(before.time.startMs, first.time.endMs);
    expect(after.time.startMs, before.time.endMs);
    expect(after.time.endMs, job.totalMs);
    expect(third.time.startMs, 0);
    expect(fourth.time.startMs, third.time.endMs);
    expect(third.time.endMs, after.time.startMs);
    expect(fourth.time.endMs, job.totalMs);
  });

  testWidgets('it plays on its page, the film behind given up', (tester) async {
    final root = Directory.systemTemp.createTempSync('mushaf_pages');
    addTearDown(() => root.deleteSync(recursive: true));
    final app = await pumpAyahVideo(
      tester,
      range: const AyahRange(AyahRef(2, 14), AyahRef(2, 15)),
      overrides: [_pages(root, FakePageServer())],
    );
    final editor = app.container.read(videoEditorProvider(app.start).notifier);
    final film = app.design.scene;
    app.exporter.textures = true;
    editor.change((d) => d.copyWith(scene: _scene));
    await app.settle();
    editor.change((d) => d.copyWith(scene: film));
    await app.until(() => app.exporter.loops.isNotEmpty);
    final opened = app.exporter.loops.length;
    editor.change((d) => d.copyWith(scene: _scene));
    await _ready(app);
    expect(app.exporter.closed, contains(opened));
    expect(app.exporter.loops, hasLength(opened));

    await tester.tap(find.byKey(const ValueKey('videoPlay')));
    await tester.pump();
    app.sound.positionMs = 5000;
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(app.sound.playing, isTrue);
    expect(find.byKey(const ValueKey('videoLoading')), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('videoAt'))).data,
      '٠:٠٥',
    );
    expect(tester.takeException(), isNull);
    await app.sound.pause();
    await tester.pump();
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
    await _wait(app, () => failed.evaluate().isNotEmpty);
    expect(failed, findsOneWidget);
    expect(tester.widget<FilledButton>(share).onPressed, isNull);

    server.offline = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await _ready(app);
    expect(failed, findsNothing);
    expect(tester.widget<FilledButton>(share).onPressed, isNotNull);

    // Once on the phone the pages need no connection.
    server.offline = true;
    final asked = server.requests.length;
    app.container.invalidate(videoMushafProvider);
    await tester.pump();
    await _ready(app);
    expect(failed, findsNothing);
    expect(server.requests.length, asked);
  });

  testWidgets('its own tile in the tools opens on the page', (tester) async {
    final root = Directory.systemTemp.createTempSync('mushaf_pages');
    addTearDown(() => root.deleteSync(recursive: true));
    final app = await pumpAyahVideo(
      tester,
      overrides: [_pages(root, FakePageServer())],
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => ToolsFeature.mushafVideo.open(context),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    final share = find.byKey(const ValueKey('videoShare'));
    await _wait(app, () => share.evaluate().isNotEmpty);
    await _ready(app);
    expect(app.design.scene, isA<MushafScene>());
    // Gone once it is closed: the next video is over a background again.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await app.settle();
    expect(app.container.read(nextVideoSceneProvider), isNull);
  });
}

/// The pages served from the fixtures into [root]. Each holds its own ayahs,
/// as the real ones do: the third the fixture's, to 2:16; the fourth from 2:16
/// on, so that ayah runs over both; the others none of this surah.
Override _pages(Directory root, FakePageServer server) {
  final fourth = fixtureJson.replaceAllMapped(
    RegExp(r'"ayahNumber":\s*(\d+)'),
    (m) => '"ayahNumber": ${int.parse(m[1]!) + 10}',
  );
  final elsewhere = fixtureJson.replaceAll(
    RegExp(r'"surahNumber":\s*2\b'),
    '"surahNumber": 3',
  );
  String json(int page) => switch (page) {
    3 => fixtureJson,
    4 => fourth,
    _ => elsewhere,
  };
  final base = fixtureManifest(pages: 604);
  final manifest = SvgManifest(
    edition: base.edition,
    base: base.base,
    packedBytes: base.packedBytes,
    archives: base.archives,
    pages: [
      for (final (i, page) in base.pages.indexed)
        (
          svgSha256: page.svgSha256,
          jsonSha256: sha256.convert(utf8.encode(json(i + 1))).toString(),
          bytes: page.bytes,
        ),
    ],
  );
  return svgPageStoreProvider.overrideWith(
    (ref, edition) => SvgPageStore(
      root: () async => Directory('${root.path}/${edition.id}'),
      manifest: () async => manifest,
      fetch: (uri) async {
        final bytes = await server.fetch(uri);
        final name = uri.pathSegments.last;
        return name.endsWith('.json')
            ? bytesOf(json(int.parse(name.split('.').first)))
            : bytes;
      },
    ),
  );
}

/// Waits for the video to be ready to make: each page is read on a thread of
/// its own, which takes a while.
Future<void> _ready(AyahVideoHarness app) => _wait(
  app,
  () =>
      app.tester
          .widget<FilledButton>(find.byKey(const ValueKey('videoShare')))
          .onPressed !=
      null,
);

/// Waits for [done] well past one turn of the harness's waiting.
Future<void> _wait(AyahVideoHarness app, bool Function() done) async {
  // Once at least: what was just changed has not been drawn yet.
  var turns = 0;
  do {
    await app.until(done);
  } while (!done() && ++turns < 6);
}

/// Makes the video and gives what the phone was asked for.
Future<VideoJob> _made(AyahVideoHarness app) async {
  final share = find.byKey(const ValueKey('videoShare'));
  await _ready(app);
  await app.tester.tap(share);
  for (var i = 0; i < 5 && app.sharer.videos.isEmpty; i++) {
    await app.until(() => app.sharer.videos.isNotEmpty);
  }
  return app.exporter.jobs.single;
}
