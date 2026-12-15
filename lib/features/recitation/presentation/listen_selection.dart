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

/// The surahs picked on the Listen page to add to a playlist or download
/// together, or null when the page is not picking. Picking starts with «تحديد»
/// or a long press on a row, and ends when it is cancelled or the surahs are
/// used.
final listenSelectionProvider = NotifierProvider<ListenSelection, Set<int>?>(
  ListenSelection.new,
);

/// Holds the surahs picked on the Listen page.
class ListenSelection extends Notifier<Set<int>?> {
  @override
  Set<int>? build() => null;

  /// Starts picking, with [surah] picked when given.
  void start([int? surah]) => state = {?surah};

  /// Picks [surah], or unpicks it.
  void toggle(int surah) {
    final held = state;
    if (held == null) return;
    final next = {...held};
    if (!next.remove(surah)) next.add(surah);
    state = next;
  }

  /// Ends picking.
  void clear() => state = null;
}

/// The bar that floats at the bottom of the Listen page while surahs are
/// picked: how many, «أضف إلى قائمة», «تحميل» and a way out.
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

    final features = ref.watch(featuresProvider);
    final style = FilledButton.styleFrom(
      minimumSize: const Size(0, AppTokens.minTarget),
    );
    final none = picked.isEmpty;
    return Semantics(
      container: true,
      liveRegion: true,
      child: AppCard(
        key: const ValueKey('listen-selection-bar'),
        padding: const EdgeInsetsDirectional.all(AppTokens.spaceSmall),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  key: const ValueKey('listen-selection-cancel'),
                  tooltip: l10n.playlistCancel,
                  onPressed: ref.read(listenSelectionProvider.notifier).clear,
                  icon: const Icon(Icons.close_rounded),
                ),
                const SizedBox(width: AppTokens.spaceSmall),
                Expanded(
                  child: Text(
                    l10n.playlistSelectedCount(digits(picked.length)),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            Row(
              spacing: AppTokens.spaceSmall,
              children: [
                if (features.has(AppFeature.playlists))
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey('listen-selection-add'),
                      style: style,
                      onPressed: none ? null : add,
                      icon: const Icon(Icons.playlist_add_rounded),
                      label: Text(l10n.listenSpanAddToPlaylist),
                    ),
                  ),
                if (features.has(AppFeature.recitationDownloads))
                  Expanded(
                    child: FilledButton.tonalIcon(
                      key: const ValueKey('listen-selection-download'),
                      style: style,
                      onPressed: none ? null : download,
                      icon: const Icon(Icons.download_rounded),
                      label: Text(l10n.dlDownload),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
