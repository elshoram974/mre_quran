import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/selection/picked_provider.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_action_strip.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_selection.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../recitation/presentation/recitation_storage_format.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_video_providers.dart';
import '../domain/made_video.dart';
import '../domain/video_background.dart';
import 'made_videos.dart';
import 'new_video.dart';
import 'video_background_tab.dart';
import 'video_viewer_page.dart';
import 'video_words.dart';

/// The page the videos are picked on (`pickedProvider`).
const String savedVideosPick = 'videos';

String _videoKey(MadeVideo video) => 'video/${video.id}';

String _backgroundKey(VideoBackground background) =>
    'background/${background.id}';

/// What the ayah videos keep on the phone: each video that was made, and the
/// backgrounds that were downloaded, to be watched, used or deleted.
class SavedVideosPage extends ConsumerWidget {
  /// Creates the page.
  const SavedVideosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final async = ref.watch(madeVideosProvider);
    final made = async.value ?? const <MadeVideo>[];
    final all = ref.watch(videoBackgroundsProvider).value ?? const [];
    final saved = ref.watch(downloadedBackgroundsProvider).value;
    final here = [
      for (final background in all)
        if (saved?.ids.contains(background.id) ?? false) background,
    ];
    final picked = ref.watch(pickedProvider(savedVideosPick));
    final picks = ref.read(pickedProvider(savedVideosPick).notifier);
    final picking = picked != null && (made.isNotEmpty || here.isNotEmpty);
    final padding = pagePadding(context);
    String nameOf(VideoBackground background) => l10n.videoBackgroundName(
      context.sectionName(background.section),
      digits(
        '${all.where((b) => b.section == background.section).toList().indexOf(background) + 1}',
      ),
    );
    Widget? mark(String key) =>
        picked == null ? null : AppPickMark(picked: picked.contains(key));
    Widget selectButton() => AppSelectButton(
      key: const ValueKey('videos-select'),
      picking: picking,
      onStart: picks.start,
      onStop: picks.clear,
    );
    return AppPageScaffold(
      title: l10n.videoStorageTitle,
      loading: async.isLoading && !async.hasValue,
      body: ContentContainer(
        child: AppSelectionArea(
          picking: picking,
          onLeave: picks.clear,
          padding: padding,
          bar: (_) =>
              _Bar(videos: made, backgrounds: here, picked: picked ?? const {}),
          child: ListView(
            padding: padding.add(
              EdgeInsetsDirectional.only(
                bottom: picking ? AppTokens.selectionBarRoom : 0,
              ),
            ),
            children: [
              if (async.hasValue && made.isEmpty && here.isEmpty)
                SizedBox(
                  height: AppTokens.emptyStateHeight,
                  child: EmptyState(
                    icon: Icons.movie_outlined,
                    title: l10n.videosEmptyTitle,
                    message: '',
                  ),
                ),
              if (made.isNotEmpty) ...[
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: selectButton(),
                ),
                for (final video in made) ...[
                  AppTileCard(
                    key: ValueKey('videoSaved-${video.id}'),
                    leading: SizedBox(
                      height: AppTokens.skeletonTile,
                      child: MadeVideoStill(video),
                    ),
                    title: madeVideoName(context, ref, video),
                    subtitle: [
                      videoClock(ref, video.length),
                      formatStorageSize(l10n, video.bytes, digits),
                    ].join(' · '),
                    trailing:
                        mark(_videoKey(video)) ??
                        (video.favourite
                            ? const Icon(Icons.star_rounded)
                            : null),
                    onTap: picking
                        ? () => picks.toggle(_videoKey(video))
                        : () => watchVideos(context, madeId: video.id),
                    onLongPress: picking
                        ? null
                        : () => picks.start(_videoKey(video)),
                  ),
                  const SizedBox(height: AppTokens.spaceSmall),
                ],
              ],
              if (here.isNotEmpty) ...[
                const SizedBox(height: AppTokens.spaceMedium),
                Row(
                  children: [
                    Expanded(
                      child: AppSectionHeader(
                        title: l10n.videoBackgroundsSaved,
                        subtitle: l10n.videoBackgroundsHint(
                          formatStorageSize(l10n, saved!.bytes, digits),
                        ),
                      ),
                    ),
                    if (made.isEmpty) selectButton(),
                  ],
                ),
                for (final background in here) ...[
                  AppTileCard(
                    key: ValueKey('videoBackgroundSaved-${background.id}'),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppTokens.radiusBadge,
                      ),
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
                    trailing: mark(_backgroundKey(background)),
                    onTap: picking
                        ? () => picks.toggle(_backgroundKey(background))
                        : () => _choices(
                            context,
                            ref,
                            background,
                            nameOf(background),
                          ),
                    onLongPress: picking
                        ? null
                        : () => picks.start(_backgroundKey(background)),
                  ),
                  const SizedBox(height: AppTokens.spaceSmall),
                ],
              ],
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('videoBackgroundsAll'),
                  onPressed: () async {
                    final id = await showVideoBackgrounds(
                      context,
                      chosen: null,
                    );
                    if (id != null && context.mounted) {
                      await openNewAyahVideo(context, backgroundId: id);
                    }
                  },
                  icon: const Icon(Icons.landscape_outlined),
                  label: Text(l10n.videoAllBackgrounds),
                ),
              ),
            ],
          ),
        ),
      ),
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
          await openNewAyahVideo(context, backgroundId: taken);
        }
      case _Choice.use:
        await openNewAyahVideo(context, backgroundId: background.id);
      case _Choice.delete:
        final notifier = ref.read(downloadedBackgroundsProvider.notifier);
        final sure = await AppConfirmSheet.show(
          context: context,
          title: l10n.videoBackgroundDeleteTitle,
          message: l10n.videoBackgroundsDeleteMessage,
          confirmLabel: l10n.videoDelete,
          cancelLabel: l10n.videoStop,
          icon: Icons.delete_outline,
          destructive: true,
        );
        if (sure) await notifier.delete(background);
    }
  }
}

enum _Choice { watch, use, delete }

/// The bar over the foot while videos and backgrounds are picked.
class _Bar extends ConsumerWidget {
  const _Bar({
    required this.videos,
    required this.backgrounds,
    required this.picked,
  });

  final List<MadeVideo> videos;
  final List<VideoBackground> backgrounds;
  final Set<String> picked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final picks = ref.read(pickedProvider(savedVideosPick).notifier);
    // What went since it was picked is not counted.
    final chosenVideos = [
      for (final v in videos)
        if (picked.contains(_videoKey(v))) v,
    ];
    final chosenBackgrounds = [
      for (final b in backgrounds)
        if (picked.contains(_backgroundKey(b))) b,
    ];
    final count = chosenVideos.length + chosenBackgrounds.length;
    return AppSelectionBar(
      key: const ValueKey('videos-selection-bar'),
      title: l10n.playlistSelectedCount(digits(count)),
      onCancel: picks.clear,
      onSelectAll: () => picks.toggleAll([
        for (final v in videos) _videoKey(v),
        for (final b in backgrounds) _backgroundKey(b),
      ]),
      actions: [
        AppSelectionAction(
          key: const ValueKey('videos-selection-delete'),
          icon: Icons.delete_outline_rounded,
          label: l10n.videoDelete,
          destructive: true,
          onPressed: count == 0
              ? null
              : () => _delete(context, ref, chosenVideos, chosenBackgrounds),
        ),
      ],
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    List<MadeVideo> chosenVideos,
    List<VideoBackground> chosenBackgrounds,
  ) async {
    final l10n = context.l10n;
    final digits = ref.read(digitsFormatterProvider);
    final display = ref.read(displayDigitsFormatterProvider);
    final container = ProviderScope.containerOf(context);
    final bytes =
        chosenVideos.fold<int>(0, (sum, v) => sum + v.bytes) +
        chosenBackgrounds.fold<int>(0, (sum, b) => sum + b.bytes);
    final sure = await AppConfirmSheet.show(
      context: context,
      title: l10n.deletePickedTitle(
        digits(chosenVideos.length + chosenBackgrounds.length),
      ),
      message: l10n.recStorageDeleteSurahMessage(
        formatStorageSize(l10n, bytes, display),
      ),
      confirmLabel: l10n.videoDelete,
      cancelLabel: l10n.videoStop,
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!sure) return;
    container.read(pickedProvider(savedVideosPick).notifier).clear();
    if (chosenBackgrounds.isNotEmpty) {
      await container
          .read(downloadedBackgroundsProvider.notifier)
          .deleteMany(chosenBackgrounds);
    }
    if (chosenVideos.isNotEmpty) {
      await container.read(madeVideosProvider.notifier).deleteMany([
        for (final v in chosenVideos) v.id,
      ]);
    }
  }
}
