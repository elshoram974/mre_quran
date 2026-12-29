import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_graphics/vector_graphics.dart' show PictureInfo, vg;

import '../../../core/theme/quran_colors.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../../mushaf/domain/svg_page.dart';
import '../../mushaf/presentation/mushaf_paint.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/domain/app_settings.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../application/video_maker.dart';
import '../domain/ayah_video.dart';
import '../domain/mushaf_video.dart';

/// The Mushaf's own page as what a video shows, in [colors] and with the surah
/// frame [frame]: kept with the video, so it is made the same again.
MushafScene mushafSceneOf(QuranColors colors, SurahFrameStyle? frame) =>
    MushafScene(
      paper: colors.paper.toARGB32(),
      ink: colors.ink.toARGB32(),
      accent: colors.ayahNumber.toARGB32(),
      highlight: colors.highlight.toARGB32(),
      frame: (frame ?? SurahFrameStyle.cartouche).name,
    );

/// One printed page, read and ready to draw.
typedef MushafSheet = ({
  SvgPagePicture page,
  PictureInfo ink,
  PictureInfo marks,
});

/// The pages a Mushaf video goes through.
typedef MushafPages = ({
  Map<int, MushafSheet> sheets,

  /// The page or pages each ayah of the video is printed on.
  Map<AyahRef, List<AyahPlace>> places,

  /// A picture of the paper alone, which the phone lays everything over.
  String paper,
});

/// What a video of the Mushaf draws: its colours, its pages with the words of
/// their margins, and when each ayah is heard.
typedef VideoMushaf = ({
  MushafScene scene,
  Map<int, MushafSheet> sheets,
  Map<int, ({String surah, String juz, String number})> margins,
  List<({AyahSpan span, int page})> spans,
});

/// Which pages: of which reading, for which ayahs, on which paper.
typedef MushafPagesKey = ({String editionId, AyahRange range, int paper});

/// The pages of a Mushaf video, downloaded on first use.
final videoMushafProvider = FutureProvider.autoDispose
    .family<MushafPages, MushafPagesKey>((ref, key) async {
      final edition = MushafEditions.byId(key.editionId)!;
      final store = ref.watch(svgPageStoreProvider(edition));
      final folder = ref.watch(videoWorkFolderProvider);
      final texts = (await ref.watch(editionTextsProvider(edition).future))!;
      final read = <int, SvgPagePicture>{};
      Future<SvgPagePicture> printed(int number) async =>
          read[number] ??= await store.page(number);
      final places = <AyahRef, List<AyahPlace>>{};
      for (final ayah in AyahOrder.of(texts).refs(key.range)) {
        places[ayah] = await _placesOf(
          ayah,
          expected: texts.pageOf(ayah),
          pageCount: texts.metadata.pageCount,
          read: printed,
        );
      }
      final sheets = <int, MushafSheet>{};
      for (final number in {
        for (final on in places.values)
          for (final place in on) place.page,
      }) {
        final page = await printed(number);
        sheets[number] = (
          page: page,
          ink: await vg.loadPicture(CompiledLayer(page.ink), null),
          marks: await vg.loadPicture(CompiledLayer(page.marks), null),
        );
      }
      return (
        sheets: sheets,
        places: places,
        paper: await _paper((await folder()).path, key.paper),
      );
    }, retry: (_, _) => null);

/// The page or pages [ayah] is printed on, by the outlines drawn on them:
/// [expected], the page the text gives, is one off for a few ayahs, and a few
/// run over two pages.
Future<List<AyahPlace>> _placesOf(
  AyahRef ayah, {
  required int expected,
  required int pageCount,
  required Future<SvgPagePicture> Function(int number) read,
}) async {
  final regions = <int, AyahRegion>{};
  Future<void> look(int number) async {
    if (number < 1 || number > pageCount) return;
    final region = (await read(number)).layout.regionOf(ayah);
    if (region != null) regions[number] = region;
  }

  await look(expected);
  if (regions.isEmpty) {
    await look(expected - 1);
    await look(expected + 1);
  }
  // One that begins or ends its page may run over to the one beside it.
  for (final number in [...regions.keys]) {
    final all = (await read(number)).layout.regions;
    try {
      if (all.first.ref == ayah) await look(number - 1);
      if (all.last.ref == ayah) await look(number + 1);
    } on Exception {
      // The page it is known to be on is enough to light it.
    }
  }
  if (regions.isEmpty) return [(page: expected, share: 1)];
  return [
    for (final number in regions.keys.toList()..sort())
      (page: number, share: regions[number]!.area),
  ];
}

/// A small picture all of [colour], kept in [folder].
Future<String> _paper(String folder, int colour) async {
  final file = File('$folder/mushaf_paper/${colour.toRadixString(16)}.png');
  if (await file.exists()) return file.path;
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(ui.Color(colour), ui.BlendMode.src);
  final picture = recorder.endRecording();
  final image = await picture.toImage(72, 128);
  picture.dispose();
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  await file.parent.create(recursive: true);
  await file.writeAsBytes(data!.buffer.asUint8List());
  return file.path;
}
