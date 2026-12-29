import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/selection/picked_provider.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_selection.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_providers.dart';
import '../application/recitation_storage_providers.dart';
import '../domain/download_groups.dart';
import 'add_to_playlist_sheet.dart';
import 'recitation_storage_controls.dart';
import 'recitation_storage_heard_surahs.dart';
import 'recitation_storage_summary.dart';
import 'saved_group.dart';

/// «ما استمعت إليه»: what was kept only because it was listened to, by
/// reciter, apart from what was downloaded; with whether it is kept at all,
/// the cap on it, and its delete.
class RecitationListenedPage extends ConsumerWidget {
  /// Creates the page.
  const RecitationListenedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    // Tells the player of a new limit or choice made here, also when Listen,
    // which starts it, was never opened.
    ref.watch(recitationStorageKeeperProvider);
    final async = ref.watch(listenedSurahsProvider);
    final surahs = async.value ?? const <ListenedSurah>[];
    final bytes = ref.watch(listenedBytesProvider).value ?? 0;
    final groups = groupInMushafOrder(
      surahs,
      keysOf: (s) => [s.reciterId],
      at: (s) => AyahRef(s.surah, 1),
    );
    final picked = ref.watch(pickedProvider(listenedPick));
    final picks = ref.read(pickedProvider(listenedPick).notifier);
    final picking = picked != null && surahs.isNotEmpty;
    final padding = pagePadding(context);
    final keep = ref.watch(
      recitationPrefsProvider.select((p) => p.value?.keepHeard ?? true),
    );
    return AppPageScaffold(
      title: l10n.recHeardTitle,
      loading: async.isLoading && !async.hasValue,
      body: ContentContainer(
        child: AppSelectionArea(
          picking: picking,
          onLeave: picks.clear,
          padding: padding,
          bar: (_) => _Bar(surahs: surahs, picked: picked ?? const {}),
          child: ListView(
            padding: padding.add(
              EdgeInsetsDirectional.only(
                bottom: picking ? AppTokens.selectionBarRoom : 0,
              ),
            ),
            children: [
              if (bytes > 0) ...[
                RecitationStorageHeard(bytes: bytes),
                const SizedBox(height: AppTokens.spaceMedium),
              ],
              const RecitationStorageKeep(),
              const SizedBox(height: AppTokens.spaceMedium),
              const RecitationStorageLimit(),
              if (bytes > 0) ...[
                const SizedBox(height: AppTokens.spaceMedium),
                const RecitationStorageClean(),
              ],
              if (async.hasError && !async.hasValue)
                SizedBox(
                  height: AppTokens.emptyStateHeight,
                  child: EmptyState(
                    icon: Icons.error_outline,
                    title: l10n.recStorageError,
                    message: '',
                    actionLabel: l10n.retry,
                    onAction: () => ref.invalidate(listenedSurahsProvider),
                  ),
                )
              else if (async.hasValue && surahs.isEmpty && bytes == 0)
                SizedBox(
                  height: AppTokens.emptyStateHeight,
                  child: EmptyState(
                    icon: Icons.library_music_outlined,
                    title: l10n.recStorageEmptyTitle,
                    message: keep
                        ? l10n.recStorageEmptyMessage
                        : l10n.recKeepOff,
                  ),
                ),
              // Last, so that what is above stays in reach: there can be
              // thousands.
              if (surahs.isNotEmpty) ...[
                const SizedBox(height: AppTokens.spaceSection),
                Row(
                  children: [
                    Expanded(
                      child: AppSectionHeader(title: l10n.recListenedSurahs),
                    ),
                    AppSelectButton(
                      key: const ValueKey('recHeard-select'),
                      picking: picking,
                      onStart: picks.start,
                      onStop: picks.clear,
                    ),
                  ],
                ),
                for (final MapEntry(key: id, value: rows)
                    in groups.entries) ...[
                  _group(context, ref, id, rows, picked, digits),
                  const SizedBox(height: AppTokens.spaceSmall),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _group(
    BuildContext context,
    WidgetRef ref,
    String id,
    List<ListenedSurah> rows,
    Set<String>? picked,
    String Function(String) digits,
  ) {
    final l10n = context.l10n;
    final picks = ref.read(pickedProvider(listenedPick).notifier);
    final keys = [for (final s in rows) listenedKey(s.reciterId, s.surah)];
    final n = keys.where((k) => picked?.contains(k) ?? false).length;
    void all() => picks.toggleAll(keys);
    return SavedGroup(
      key: ValueKey('recHeardOf-$id'),
      icon: Icons.record_voice_over_rounded,
      title: reciterNameOf(context, id),
      detail: [
        l10n.savedCount(rows.length, digits('${rows.length}')),
        // Some may be folded away: how many are picked is said.
        if (n > 0) l10n.playlistSelectedCount(digits('$n')),
      ].join(' · '),
      count: rows.length,
      rowAt: (i) => RecitationStorageHeardSurah(rows[i]),
      trailing: picked == null
          ? null
          : IconButton(
              key: ValueKey('recHeard-pick-$id'),
              tooltip: l10n.selectAll,
              isSelected: n == keys.length,
              icon: AppPickMark(picked: n == keys.length),
              onPressed: all,
            ),
      onOpen: picked == null ? null : all,
    );
  }
}

/// The bar over the foot while surahs are picked.
class _Bar extends ConsumerWidget {
  const _Bar({required this.surahs, required this.picked});

  final List<ListenedSurah> surahs;
  final Set<String> picked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final picks = ref.read(pickedProvider(listenedPick).notifier);
    // What went since it was picked is not counted.
    final chosen = [
      for (final s in surahs)
        if (picked.contains(listenedKey(s.reciterId, s.surah))) s,
    ];
    return AppSelectionBar(
      key: const ValueKey('recHeard-selection-bar'),
      title: l10n.playlistSelectedCount(digits(chosen.length)),
      onCancel: picks.clear,
      onSelectAll: () => picks.toggleAll([
        for (final s in surahs) listenedKey(s.reciterId, s.surah),
      ]),
      actions: [
        if (ref.watch(featuresProvider).has(AppFeature.playlists))
          AppSelectionAction(
            key: const ValueKey('recHeard-selection-add'),
            icon: Icons.playlist_add_rounded,
            label: l10n.listenSpanAddToPlaylist,
            onPressed: chosen.isEmpty ? null : () => _add(context, ref, chosen),
          ),
        AppSelectionAction(
          key: const ValueKey('recHeard-selection-delete'),
          icon: Icons.delete_outline_rounded,
          label: l10n.recStorageDeleteConfirm,
          destructive: true,
          onPressed: chosen.isEmpty
              ? null
              : () => _delete(context, ref, chosen),
        ),
      ],
    );
  }

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    List<ListenedSurah> chosen,
  ) async {
    final actions = ref.read(recitationStorageActionsProvider);
    final picks = ref.read(pickedProvider(listenedPick).notifier);
    // In the Mushaf's order, not the order they were picked in.
    final ordered = [...chosen]..sort((a, b) => a.surah.compareTo(b.surah));
    final runs = <PlaylistRun>[];
    for (final surah in ordered) {
      for (final run in await actions.runsOfListened(surah)) {
        runs.add((from: run.from, to: run.to, reciterId: surah.reciterId));
      }
    }
    if (!context.mounted || runs.isEmpty) return;
    final navigator = Navigator.of(context).context;
    await showAddRunsToPlaylistSheet(navigator, runs: runs);
    picks.clear();
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    List<ListenedSurah> chosen,
  ) async {
    final l10n = context.l10n;
    final digits = ref.read(digitsFormatterProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final container = ProviderScope.containerOf(context);
    final sure = await AppConfirmSheet.show(
      context: context,
      title: l10n.deletePickedTitle(digits(chosen.length)),
      message: l10n.recHeardClearMessage,
      confirmLabel: l10n.recStorageDeleteConfirm,
      cancelLabel: l10n.recStorageCancel,
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!sure) return;
    // The player keeps hold of what it plays: that is left, and said.
    final playing = container.read(playingReciterIdsProvider);
    final free = [
      for (final s in chosen)
        if (!playing.contains(s.reciterId)) s,
    ];
    if (free.length < chosen.length) {
      messenger?.showSnackBar(AppSnackBar(l10n.recHeardInUse));
    }
    container.read(pickedProvider(listenedPick).notifier).clear();
    try {
      await container
          .read(recitationStorageActionsProvider)
          .forgetListened(free);
    } on Object {
      messenger?.showSnackBar(AppSnackBar(l10n.recStorageDeleteFailed));
    }
  }
}
