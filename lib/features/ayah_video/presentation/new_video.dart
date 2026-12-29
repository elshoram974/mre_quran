import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/quran_colors.dart';
import '../../mushaf/application/reading_position_provider.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../settings/application/settings_provider.dart';
import '../application/video_editor.dart';
import '../domain/ayah_video.dart';
import 'video_mushaf.dart';

/// Opens a new video on the first ayah of the page being read, over the
/// background [backgroundId] when one was picked, or on the Mushaf's own page
/// with [mushaf].
Future<void> openNewAyahVideo(
  BuildContext context, {
  String? backgroundId,
  bool mushaf = false,
}) async {
  final router = GoRouter.of(context);
  // The container outlives whatever asked, which may be gone by the time the
  // text is read.
  final read = ProviderScope.containerOf(context, listen: false).read;
  final next = read(nextVideoSceneProvider.notifier);
  // Its colours are the screen's as it stands now.
  final scene = mushaf
      ? mushafSceneOf(
          QuranColors.of(context),
          read(settingsProvider).value?.surahFrame,
        )
      : backgroundId == null
      ? null
      : OfferedScene(backgroundId);
  final edition = read(printedEditionProvider).id;
  final page = read(readingPositionProvider).value ?? 1;
  final text = await read(quranTextProvider.future);
  next.pick(scene);
  await router.push(
    ayahVideoLocation(
      editionId: edition,
      range: AyahRange.single(text.metadata.ayahsOnPage(page).first),
    ),
  );
  next.pick(null);
}
