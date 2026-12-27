import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_fold_header.dart';
import '../../../core/widgets/app_late.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_providers.dart';
import '../application/recitation_storage_providers.dart';
import '../domain/download_groups.dart';
import 'recitation_reciter_storage_sheet.dart';
import 'recitation_storage_controls.dart';
import 'recitation_storage_heard_surahs.dart';
import 'recitation_storage_summary.dart';

/// What recitation keeps on the phone: the space used in all, by reading and
/// by reciter, with the delete of each and the cap on the space.
class RecitationStoragePage extends ConsumerWidget {
  /// Creates the page.
  const RecitationStoragePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final storage = ref.watch(recitationStorageProvider);
    final padding = pagePadding(context);
    final Widget body;
    if (storage.hasError && !storage.hasValue) {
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
              onAction: () => ref.invalidate(recitationStorageProvider),
            ),
          ),
        ],
      );
    } else if (storage.value case final data?) {
      // Its own context: the indicator drops from below the floating iOS bar.
      body = Builder(
        builder: (context) => RefreshIndicator(
          edgeOffset: MediaQuery.paddingOf(context).top,
          onRefresh: () {
            ref.invalidate(heardRecordingsProvider);
            return ref.refresh(recitationStorageProvider.future);
          },
          child: _Content(storage: data, padding: padding),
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

class _Content extends ConsumerStatefulWidget {
  const _Content({required this.storage, required this.padding});

  final RecitationStorage storage;
  final EdgeInsetsDirectional padding;

  @override
  ConsumerState<_Content> createState() => _ContentState();
}

class _ContentState extends ConsumerState<_Content> {
  /// The reciters of what was heard that were opened or folded by hand; the
  /// last heard is open and the rest folded.
  final _open = <String, bool>{};

  @override
  Widget build(BuildContext context) {
    final _Content(:storage, :padding) = widget;
    final l10n = context.l10n;
    final playing = ref.watch(playingReciterIdsProvider);
    final readings = storage.readingIds;
    final heard = ref.watch(heardBytesProvider).value ?? 0;
    // Tells the player of a new limit or choice made here, also when Listen,
    // which starts it, was never opened.
    ref.watch(recitationStorageKeeperProvider);
    final surahs = groupInMushafOrder(
      ref.watch(heardSurahsProvider).value ?? const <HeardSurah>[],
      keysOf: (surah) => [surah.reciterId],
      at: (surah) => AyahRef(surah.surah, 1),
    );
    final digits = ref.watch(displayDigitsFormatterProvider);
    bool open(String id) => _open[id] ?? id == surahs.keys.first;
    final empty = storage.isEmpty && heard == 0;
    return ListView(
      padding: padding,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        if (empty)
          SizedBox(
            height: AppTokens.emptyStateHeight,
            child: EmptyState(
              icon: Icons.library_music_outlined,
              title: l10n.recStorageEmptyTitle,
              message:
                  ref.watch(
                    recitationPrefsProvider.select(
                      (prefs) => prefs.value?.keepHeard ?? true,
                    ),
                  )
                  ? l10n.recStorageEmptyMessage
                  : l10n.recKeepOff,
            ),
          )
        else ...[
          RecitationStorageSummary(storage: storage, heard: heard),
          for (final reading in readings) ...[
            const SizedBox(height: AppTokens.spaceSection),
            AppSectionHeader(title: readingName(context, reading)),
            for (final reciter in storage.ofReading(reading)) ...[
              ReciterStorageTile(
                key: ValueKey(reciter.reciterId),
                reciter: reciter,
                playing: playing.contains(reciter.reciterId),
              ),
              const SizedBox(height: AppTokens.spaceSmall),
            ],
          ],
        ],
        const SizedBox(height: AppTokens.spaceMedium),
        AppTileCard(
          key: const ValueKey('recStorageDownloads'),
          icon: Icons.download_for_offline_outlined,
          title: l10n.dlTitle,
          subtitle: l10n.dlStorageHint,
          onTap: () =>
              GoRouter.maybeOf(context)?.push(AppRoute.listenDownloads.path),
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        const RecitationStorageKeep(),
        const SizedBox(height: AppTokens.spaceMedium),
        const RecitationStorageLimit(),
        if (!empty) ...[
          const SizedBox(height: AppTokens.spaceMedium),
          const RecitationStorageClean(),
          const SizedBox(height: AppTokens.spaceSection),
          AppSectionHeader(title: l10n.recStorageDangerTitle),
          RecitationStorageDeleteAll(storage: storage, heard: heard),
        ],
        // Last, so that what is above stays in reach: there can be thousands.
        if (heard > 0) ...[
          const SizedBox(height: AppTokens.spaceSection),
          RecitationStorageHeard(bytes: heard),
          for (final MapEntry(key: id, value: rows) in surahs.entries) ...[
            const SizedBox(height: AppTokens.spaceSmall),
            AppFoldHeader(
              key: ValueKey('recHeardOf-$id'),
              title: reciterNameOf(context, id),
              count: digits('${rows.length}'),
              open: open(id),
              onToggle: () => setState(() => _open[id] = !open(id)),
            ),
            if (open(id))
              for (final surah in rows) RecitationStorageHeardSurah(surah),
          ],
        ],
      ],
    );
  }
}

/// Rows in the shape of the cards while the saved files are counted: how many
/// readings there are is not known until they are.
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
