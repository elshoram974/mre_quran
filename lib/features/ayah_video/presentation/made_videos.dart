import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../application/ayah_video_providers.dart';
import '../domain/made_video.dart';
import '../domain/video_shape.dart';
import 'video_viewer_page.dart';
import 'video_words.dart';

/// Which ayahs [video] is of.
String madeVideoName(BuildContext context, WidgetRef ref, MadeVideo video) {
  final metadata = ref.watch(quranMetadataProvider).value;
  return metadata == null
      ? ''
      : videoRangeText(context, ref, metadata, video.design.range);
}

/// Where the editor opens on [video].
String madeVideoLocation(MadeVideo video) => ayahVideoLocation(
  editionId: video.design.editionId,
  range: video.design.range,
  madeId: video.id,
);

/// The still of a made video.
class MadeVideoStill extends StatelessWidget {
  /// Creates the still of [video], cut to [shape].
  const MadeVideoStill(this.video, {super.key, this.shape = VideoShape.tall});

  /// The video.
  final MadeVideo video;

  /// The shape it is cut to.
  final VideoShape shape;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
    child: AspectRatio(
      aspectRatio: shape.aspectRatio,
      child: Image.file(
        File(video.still),
        fit: BoxFit.cover,
        cacheHeight:
            (AppTokens.photoStripHeight *
                    MediaQuery.devicePixelRatioOf(context))
                .round(),
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) =>
            const ColoredBox(color: AppPalette.videoShade),
      ),
    ),
  );
}

/// The videos made before, side by side, the newest first.
class MadeVideosStrip extends ConsumerWidget {
  /// Creates the strip of [videos].
  const MadeVideosStrip({super.key, required this.videos});

  /// What it shows.
  final List<MadeVideo> videos;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox(
    height: AppTokens.photoStripHeight,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: videos.length,
      separatorBuilder: (_, _) => const SizedBox(width: AppTokens.spaceSmall),
      itemBuilder: (context, i) => Semantics(
        button: true,
        label: madeVideoName(context, ref, videos[i]),
        child: GestureDetector(
          key: ValueKey('made-${videos[i].id}'),
          onTap: () => watchVideos(context, madeId: videos[i].id),
          child: Stack(
            children: [
              MadeVideoStill(videos[i], shape: videos[i].design.shape),
              if (videos[i].favourite)
                const PositionedDirectional(
                  top: AppTokens.spaceHairline,
                  start: AppTokens.spaceHairline,
                  child: Icon(
                    Icons.star_rounded,
                    color: AppPalette.videoInk,
                    size: AppTokens.iconSmall,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The videos begun and not made, side by side; pressed, one is taken up
/// again, and held, it can be thrown away.
class VideoDraftsStrip extends ConsumerWidget {
  /// Creates the strip of [drafts].
  const VideoDraftsStrip({super.key, required this.drafts});

  /// What it shows.
  final List<VideoDraft> drafts;

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    VideoDraft draft,
  ) async {
    final l10n = context.l10n;
    final notifier = ref.read(videoDraftsProvider.notifier);
    final sure = await AppConfirmSheet.show(
      context: context,
      title: l10n.videoDraftDeleteTitle,
      message: l10n.videoDraftDeleteMessage,
      confirmLabel: l10n.videoDelete,
      cancelLabel: l10n.videoStop,
      icon: Icons.delete_outline,
      destructive: true,
    );
    if (sure) await notifier.delete(draft.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metadata = ref.watch(quranMetadataProvider).value;
    return SizedBox(
      height: AppTokens.photoStripHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: drafts.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppTokens.spaceSmall),
        itemBuilder: (context, i) {
          final VideoDraft(:id, :design, :still) = drafts[i];
          return Semantics(
            button: true,
            label: metadata == null
                ? ''
                : videoRangeText(context, ref, metadata, design.range),
            child: GestureDetector(
              key: ValueKey('draft-$id'),
              onTap: () => context.pushReplacement(
                ayahVideoLocation(
                  editionId: design.editionId,
                  range: design.range,
                  madeId: id,
                ),
              ),
              onLongPress: () => _delete(context, ref, drafts[i]),
              child: AspectRatio(
                aspectRatio: design.shape.aspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
                  child: Image.file(
                    File(still),
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: AppPalette.videoShade,
                      child: Icon(
                        Icons.edit_outlined,
                        color: AppPalette.videoInk,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
