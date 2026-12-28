import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/assets/app_assets.dart';
import '../../../core/widgets/app_action_strip.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../recitation/presentation/recitation_storage_format.dart';
import '../../settings/application/digits_provider.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../../mushaf/application/reading_position_provider.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../application/ayah_video_providers.dart';
import '../application/video_editor.dart';
import '../domain/made_video.dart';
import '../domain/video_background.dart';
import '../domain/video_shape.dart';
import 'video_background_tab.dart';
import 'video_viewer_page.dart';
import 'video_words.dart';

/// Which ayahs [video] is of.
String _nameOf(BuildContext context, WidgetRef ref, MadeVideo video) {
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

class _Still extends StatelessWidget {
  const _Still(this.video, {this.shape = VideoShape.tall});

  final MadeVideo video;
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
        label: _nameOf(context, ref, videos[i]),
        child: GestureDetector(
          key: ValueKey('made-${videos[i].id}'),
          onTap: () => watchVideos(context, madeId: videos[i].id),
          child: Stack(
            children: [
              _Still(videos[i], shape: videos[i].design.shape),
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
            trailing: video.favourite ? const Icon(Icons.star_rounded) : null,
            onTap: () => watchVideos(context, madeId: video.id),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
        ],
        const _SavedBackgrounds(),
      ],
    );
  }
}

/// Each background that was downloaded, to be watched, used or deleted, and
/// the way to the rest of them.
class _SavedBackgrounds extends ConsumerWidget {
  const _SavedBackgrounds();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final all = ref.watch(videoBackgroundsProvider).value ?? const [];
    final saved = ref.watch(downloadedBackgroundsProvider).value;
    final here = [
      for (final background in all)
        if (saved?.ids.contains(background.id) ?? false) background,
    ];
    if (here.isEmpty) return const SizedBox.shrink();
    String nameOf(VideoBackground background) => l10n.videoBackgroundName(
      context.sectionName(background.section),
      digits(
        '${all.where((b) => b.section == background.section).toList().indexOf(background) + 1}',
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppTokens.spaceMedium),
        AppSectionHeader(
          title: l10n.videoBackgroundsSaved,
          subtitle: l10n.videoBackgroundsHint(
            formatStorageSize(l10n, saved!.bytes, digits),
          ),
        ),
        for (final background in here) ...[
          AppTileCard(
            key: ValueKey('videoBackgroundSaved-${background.id}'),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
              child: Image.asset(
                AppAssets.videoStill(background.id),
                width: AppTokens.skeletonTile,
                height: AppTokens.skeletonTile,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) =>
                    const AppIconBadge(Icons.landscape_outlined),
              ),
            ),
            title: nameOf(background),
            subtitle: formatStorageSize(l10n, background.bytes, digits),
            onTap: () => _choices(context, ref, background, nameOf(background)),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
        ],
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppTokens.spaceSmall,
          children: [
            TextButton.icon(
              key: const ValueKey('videoBackgroundsAll'),
              onPressed: () async {
                final id = await showVideoBackgrounds(context, chosen: null);
                if (id != null && context.mounted) {
                  await _use(context, ref, id);
                }
              },
              icon: const Icon(Icons.landscape_outlined),
              label: Text(l10n.videoAllBackgrounds),
            ),
            TextButton.icon(
              key: const ValueKey('videoBackgroundsDelete'),
              onPressed: () async {
                final notifier = ref.read(
                  downloadedBackgroundsProvider.notifier,
                );
                if (await _sure(context, l10n.videoBackgroundsDeleteTitle)) {
                  await notifier.deleteAll();
                }
              },
              icon: const Icon(Icons.delete_sweep_outlined),
              label: Text(l10n.videoBackgroundsDelete),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _choices(
    BuildContext context,
    WidgetRef ref,
    VideoBackground background,
    String name,
  ) async {
    final l10n = context.l10n;
    final chosen = await AppSheet.show<_Choice>(
      context: context,
      builder: (sheet) {
        AppStripAction action(IconData icon, String label, _Choice choice) =>
            AppStripAction(
              icon: icon,
              label: label,
              onTap: () => Navigator.of(sheet).pop(choice),
            );
        return Padding(
          padding: const EdgeInsetsDirectional.all(AppTokens.gutterCompact),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppTokens.spaceMedium,
            children: [
              AppSheetTitle(name, icon: Icons.landscape_outlined),
              AppActionStrip(
                actions: [
                  action(
                    Icons.play_circle_outline_rounded,
                    l10n.videoBackgroundWatch,
                    _Choice.watch,
                  ),
                  action(
                    Icons.check_rounded,
                    l10n.videoUseBackground,
                    _Choice.use,
                  ),
                  action(
                    Icons.delete_outline,
                    l10n.videoDelete,
                    _Choice.delete,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    if (chosen == null || !context.mounted) return;
    switch (chosen) {
      case _Choice.watch:
        final taken = await watchVideos(context, backgroundId: background.id);
        if (taken != null && context.mounted) {
          await _use(context, ref, taken);
        }
      case _Choice.use:
        await _use(context, ref, background.id);
      case _Choice.delete:
        final notifier = ref.read(downloadedBackgroundsProvider.notifier);
        if (await _sure(context, l10n.videoBackgroundDeleteTitle)) {
          await notifier.delete(background);
        }
    }
  }

  Future<bool> _sure(BuildContext context, String title) {
    final l10n = context.l10n;
    return AppConfirmSheet.show(
      context: context,
      title: title,
      message: l10n.videoBackgroundsDeleteMessage,
      confirmLabel: l10n.videoDelete,
      cancelLabel: l10n.videoStop,
      icon: Icons.delete_outline,
      destructive: true,
    );
  }

  /// Opens a video of the page being read, over the background [id].
  Future<void> _use(BuildContext context, WidgetRef ref, String id) async {
    final router = GoRouter.of(context);
    final next = ref.read(nextVideoBackgroundProvider.notifier);
    final edition = ref.read(printedEditionProvider).id;
    final page = ref.read(readingPositionProvider).value ?? 1;
    final text = await ref.read(quranTextProvider.future);
    next.pick(id);
    await router.push(
      ayahVideoLocation(
        editionId: edition,
        range: AyahRange.single(text.metadata.ayahsOnPage(page).first),
      ),
    );
    next.pick(null);
  }
}

enum _Choice { watch, use, delete }
