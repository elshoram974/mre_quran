import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_graphics/vector_graphics.dart' show PictureInfo, vg;

import '../../mushaf/application/svg_page_providers.dart';
import '../../mushaf/domain/mushaf_edition.dart';
import '../../mushaf/domain/svg_page.dart';
import '../../mushaf/presentation/mushaf_paint.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../application/video_maker.dart';
import '../domain/ayah_video.dart';
import '../domain/mushaf_video.dart';

/// One printed page, read and ready to draw.
typedef MushafSheet = ({
  SvgPagePicture page,
  PictureInfo ink,
  PictureInfo marks,
});

/// The pages a Mushaf video goes through.
typedef MushafPages = ({
  Map<int, MushafSheet> sheets,

  /// The page each ayah of the video is on.
  Map<AyahRef, int> pageOf,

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
      final pageOf = {
        for (final ayah in AyahOrder.of(texts).refs(key.range))
          ayah: texts.pageOf(ayah),
      };
      final sheets = <int, MushafSheet>{};
      for (final number in pageOf.values.toSet()) {
        final page = await store.page(number);
        sheets[number] = (
          page: page,
          ink: await vg.loadPicture(CompiledLayer(page.ink), null),
          marks: await vg.loadPicture(CompiledLayer(page.marks), null),
        );
      }
      return (
        sheets: sheets,
        pageOf: pageOf,
        paper: await _paper((await folder()).path, key.paper),
      );
    }, retry: (_, _) => null);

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
