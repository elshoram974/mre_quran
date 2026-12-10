import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_providers.dart';
import 'add_to_playlist_sheet.dart';
import 'download_flow.dart';

/// The surahs picked on the Listen page to add to a playlist together, or
/// null when the page is not picking. Picking starts with a long press on a
/// row and ends when «إلغاء» is pressed, the last row is unpicked, or the
/// surahs are added.
final listenSelectionProvider = NotifierProvider<ListenSelection, Set<int>?>(
  ListenSelection.new,
);

/// Holds the surahs picked on the Listen page.
class ListenSelection extends Notifier<Set<int>?> {
  @override
  Set<int>? build() => null;

  /// Starts picking with [surah] picked.
  void start(int surah) => state = {surah};

  /// Picks [surah], or unpicks it; unpicking the last one ends picking.
  void toggle(int surah) {
    final held = state;
    if (held == null) return;
    final next = {...held};
    if (!next.remove(surah)) next.add(surah);
    state = next.isEmpty ? null : next;
  }

  /// Ends picking.
  void clear() => state = null;
}

/// The bar that floats over the top of the Listen page while surahs are
/// picked: how many, «أضف إلى قائمة» and «إلغاء».
class ListenSelectionBar extends ConsumerWidget {
  /// Creates the bar.
  const ListenSelectionBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = ref.watch(listenSelectionProvider);
    if (picked == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    Future<void> add() async {
      final metadata = ref.read(quranMetadataProvider).value;
      if (metadata == null) return;
      final notifier = ref.read(listenSelectionProvider.notifier);
      final surahs = picked.toList()..sort();
      await showAddRunsToPlaylistSheet(
        context,
        runs: [
          for (final n in surahs)
            (
              from: AyahRef(n, 1),
              to: AyahRef(n, metadata.surahs[n - 1].ayahCount),
            ),
        ],
      );
      notifier.clear();
    }

    void download() {
      final metadata = ref.read(quranMetadataProvider).value;
      if (metadata == null) return;
      final reciter = ref.read(currentReciterProvider);
      final container = ProviderScope.containerOf(context);
      final root = Navigator.of(context).context;
      final surahs = picked.toList()..sort();
      ref.read(listenSelectionProvider.notifier).clear();
      startDownload(root, container, [
        for (final n in surahs)
          (
            reciter: reciter,
            span: (
              from: AyahRef(n, 1),
              to: AyahRef(n, metadata.surahs[n - 1].ayahCount),
            ),
          ),
      ]);
    }

    return Semantics(
      container: true,
      liveRegion: true,
      child: AppCard(
        key: const ValueKey('listen-selection-bar'),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppTokens.cardPadding,
          vertical: AppTokens.spaceSmall,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            Text(
              l10n.playlistSelectedCount(digits(picked.length)),
              style: theme.textTheme.titleMedium,
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppTokens.spaceSmall,
              children: [
                if (ref.watch(featuresProvider).has(AppFeature.playlists))
                  FilledButton.icon(
                    key: const ValueKey('listen-selection-add'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, AppTokens.minTarget),
                    ),
                    onPressed: add,
                    icon: const Icon(Icons.playlist_add_rounded),
                    label: Text(l10n.listenSpanAddToPlaylist),
                  ),
                if (ref
                    .watch(featuresProvider)
                    .has(AppFeature.recitationDownloads))
                  OutlinedButton.icon(
                    key: const ValueKey('listen-selection-download'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, AppTokens.minTarget),
                    ),
                    onPressed: download,
                    icon: const Icon(Icons.download_rounded),
                    label: Text(l10n.dlDownload),
                  ),
                TextButton(
                  key: const ValueKey('listen-selection-cancel'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, AppTokens.minTarget),
                  ),
                  onPressed: ref.read(listenSelectionProvider.notifier).clear,
                  child: Text(l10n.playlistCancel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
