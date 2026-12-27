import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/sharing/sharer.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_action_strip.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../recitation/data/reciters_catalogue.dart';
import '../../recitation/presentation/recitation_storage_format.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_video_providers.dart';
import '../domain/made_video.dart';
import 'video_words.dart';

/// Which ayahs [video] is of.
String _nameOf(BuildContext context, WidgetRef ref, MadeVideo video) {
  final metadata = ref.watch(quranMetadataProvider).value;
  return metadata == null
      ? ''
      : videoRangeText(context, ref, metadata, video.design.range);
}

/// Opens what can be done with a video made before: share it, change it, or
/// delete it.
Future<void> showMadeVideo(BuildContext context, MadeVideo video) =>
    AppSheet.show<void>(
      context: context,
      builder: (_) => _MadeVideoSheet(video),
    );

class _MadeVideoSheet extends ConsumerWidget {
  const _MadeVideoSheet(this.video);

  final MadeVideo video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final supported = ref.watch(videoSupportedProvider).value ?? false;
    final reciter = RecitersCatalogue.byId(video.design.reciterId);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        0,
        AppTokens.gutterCompact,
        AppTokens.sheetEndPadding,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTokens.spaceMedium,
        children: [
          AppSheetTitle(
            _nameOf(context, ref, video),
            icon: Icons.movie_outlined,
            subtitle: [
              ?reciter?.name(l10n.localeName),
              videoClock(ref, video.length),
              formatStorageSize(l10n, video.bytes, digits),
            ].join(' · '),
          ),
          Center(
            child: SizedBox(
              height: AppTokens.photoStripHeight,
              child: _Still(video),
            ),
          ),
          AppActionStrip(
            actions: [
              AppStripAction(
                icon: Icons.share_outlined,
                label: l10n.videoReshare,
                onTap: () {
                  final sharer = ref.read(sharerProvider);
                  Navigator.of(context).pop();
                  unawaited(sharer.shareVideo(video.path));
                },
              ),
              if (supported)
                AppStripAction(
                  icon: Icons.tune_rounded,
                  label: l10n.videoEdit,
                  onTap: () {
                    final router = GoRouter.of(context);
                    Navigator.of(context).pop();
                    unawaited(router.push(madeVideoLocation(video)));
                  },
                ),
              AppStripAction(
                icon: Icons.delete_outline,
                label: l10n.videoDelete,
                onTap: () async {
                  final videos = ref.read(madeVideosProvider.notifier);
                  final sure = await AppConfirmSheet.show(
                    context: context,
                    title: l10n.videoDeleteTitle,
                    message: l10n.videoDeleteMessage,
                    confirmLabel: l10n.videoDelete,
                    cancelLabel: l10n.videoStop,
                    icon: Icons.delete_outline,
                    destructive: true,
                  );
                  if (!sure) return;
                  await videos.delete(video.id);
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Where the editor opens on [video].
String madeVideoLocation(MadeVideo video) => ayahVideoLocation(
  editionId: video.design.editionId,
  range: video.design.range,
  madeId: video.id,
);

class _Still extends StatelessWidget {
  const _Still(this.video);

  final MadeVideo video;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
    child: AspectRatio(
      aspectRatio: 9 / 16,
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
        label: _nameOf(context, ref, videos[i]),
        child: GestureDetector(
          key: ValueKey('made-${videos[i].id}'),
          onTap: () => showMadeVideo(context, videos[i]),
          child: _Still(videos[i]),
        ),
      ),
    ),
  );
}

/// What the ayah videos take on the phone, for the storage page: each video,
/// and the backgrounds that were downloaded. Nothing when there is neither.
class VideoStorageSection extends ConsumerWidget {
  /// Creates the section.
  const VideoStorageSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final made = ref.watch(madeVideosProvider).value ?? const [];
    final backgrounds = ref.watch(downloadedBackgroundsProvider).value;
    final bytes = backgrounds?.bytes ?? 0;
    if (!ref.watch(hasVideoStorageProvider)) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppTokens.spaceSection),
        AppSectionHeader(title: l10n.videoStorageTitle),
        for (final video in made) ...[
          AppTileCard(
            key: ValueKey('videoSaved-${video.id}'),
            leading: SizedBox(
              height: AppTokens.skeletonTile,
              child: _Still(video),
            ),
            title: _nameOf(context, ref, video),
            subtitle: [
              videoClock(ref, video.length),
              formatStorageSize(l10n, video.bytes, digits),
            ].join(' · '),
            onTap: () => showMadeVideo(context, video),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
        ],
        if (bytes > 0)
          AppTileCard(
            key: const ValueKey('videoBackgroundsSaved'),
            icon: Icons.landscape_outlined,
            title: l10n.videoBackgroundsSaved,
            subtitle: l10n.videoBackgroundsHint(
              formatStorageSize(l10n, bytes, digits),
            ),
            trailing: IconButton(
              tooltip: l10n.videoBackgroundsDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final notifier = ref.read(
                  downloadedBackgroundsProvider.notifier,
                );
                final sure = await AppConfirmSheet.show(
                  context: context,
                  title: l10n.videoBackgroundsDeleteTitle,
                  message: l10n.videoBackgroundsDeleteMessage,
                  confirmLabel: l10n.videoDelete,
                  cancelLabel: l10n.videoStop,
                  icon: Icons.delete_outline,
                  destructive: true,
                );
                if (sure) await notifier.deleteAll();
              },
            ),
          ),
      ],
    );
  }
}
