import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../ayah_video/application/ayah_video_providers.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_storage_providers.dart';
import 'recitation_storage_controls.dart';
import 'recitation_storage_format.dart';
import 'recitation_storage_summary.dart';

/// What recitation keeps on the phone: the space used in all, and the way to
/// each kind of it, on a page of its own: what was downloaded, what was only
/// listened to, and the videos.
class RecitationStoragePage extends ConsumerWidget {
  /// Creates the page.
  const RecitationStoragePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final split = ref.watch(savedSplitProvider);
    final listened = ref.watch(listenedBytesProvider);
    final padding = pagePadding(context);
    final Widget body;
    if (split.hasError && !split.hasValue) {
      body = ListView(
        padding: padding,
        children: [
          SizedBox(
            height: AppTokens.emptyStateHeight,
            child: EmptyState(
              icon: Icons.error_outline,
              title: l10n.recStorageError,
              message: '',
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(savedSplitProvider),
            ),
          ),
        ],
      );
    } else if ((split.value, listened.value) case (final data?, final bytes?)) {
      // Its own context: the indicator drops from below the floating iOS bar.
      body = Builder(
        builder: (context) => RefreshIndicator(
          edgeOffset: MediaQuery.paddingOf(context).top,
          onRefresh: () {
            ref.invalidate(heardRecordingsProvider);
            return ref.refresh(savedSplitProvider.future);
          },
          child: _Content(
            downloaded: data.downloaded,
            listened: bytes,
            padding: padding,
          ),
        ),
      );
    } else {
      body = ListView(padding: padding, children: const [_Skeleton()]);
    }
    return AppPageScaffold(
      title: l10n.recStorageTitle,
      body: ContentContainer(child: body),
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content({
    required this.downloaded,
    required this.listened,
    required this.padding,
  });

  final int downloaded;
  final int listened;
  final EdgeInsetsDirectional padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final downloads = ref
        .watch(featuresProvider)
        .has(AppFeature.recitationDownloads);
    final videos = ref.watch(hasVideoStorageProvider);
    final videoBytes =
        (ref.watch(madeVideosProvider).value ?? const []).fold<int>(
          0,
          (sum, video) => sum + video.bytes,
        ) +
        (ref.watch(downloadedBackgroundsProvider).value?.bytes ?? 0);
    final total = downloaded + listened;
    String size(int bytes) => formatStorageSize(l10n, bytes, digits);
    void open(AppRoute route) => GoRouter.maybeOf(context)?.push(route.path);
    return ListView(
      padding: padding,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        if (total > 0)
          RecitationStorageSummary(downloaded: downloaded, listened: listened)
        else if (!videos)
          SizedBox(
            height: AppTokens.emptyStateHeight,
            child: EmptyState(
              icon: Icons.library_music_outlined,
              title: l10n.recStorageEmptyTitle,
              message: l10n.recStorageEmptyMessage,
            ),
          ),
        const SizedBox(height: AppTokens.spaceMedium),
        if (downloads) ...[
          AppTileCard(
            key: const ValueKey('recStorageDownloads'),
            icon: Icons.download_for_offline_outlined,
            title: l10n.dlTitle,
            subtitle: l10n.recStorageDownloaded(size(downloaded)),
            onTap: () => open(AppRoute.listenDownloads),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
        ],
        AppTileCard(
          key: const ValueKey('recStorageListened'),
          icon: Icons.history_rounded,
          title: l10n.recHeardTitle,
          subtitle: l10n.recHeardHint(size(listened)),
          onTap: () => open(AppRoute.recitationStorageListened),
        ),
        if (videos) ...[
          const SizedBox(height: AppTokens.spaceSmall),
          AppTileCard(
            key: const ValueKey('recStorageVideos'),
            icon: Icons.movie_outlined,
            title: l10n.videoStorageTitle,
            subtitle: l10n.recStorageVideos(size(videoBytes)),
            onTap: () => open(AppRoute.recitationStorageVideos),
          ),
        ],
        if (total > 0) ...[
          const SizedBox(height: AppTokens.spaceSection),
          AppSectionHeader(title: l10n.recStorageDangerTitle),
          RecitationStorageDeleteAll(bytes: total),
        ],
      ],
    );
  }
}

/// Rows in the shape of the cards while the saved files are counted.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => AppLate(
    child: AppShimmer(
      child: Column(
        children: [
          for (var i = 0; i < 4; i++) ...[
            const SkeletonBox(
              height: AppTokens.skeletonTile,
              radius: AppTokens.radiusCard,
            ),
            const SizedBox(height: AppTokens.spaceSmall),
          ],
        ],
      ),
    ),
  );
}
