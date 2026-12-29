import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_selection.dart';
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
              reciterId: null,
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
    final none = picked.isEmpty;
    return AppSelectionBar(
      key: const ValueKey('listen-selection-bar'),
      title: l10n.playlistSelectedCount(digits(picked.length)),
      cancelKey: const ValueKey('listen-selection-cancel'),
      onCancel: ref.read(listenSelectionProvider.notifier).clear,
      actions: [
        if (features.has(AppFeature.playlists))
          AppSelectionAction(
            key: const ValueKey('listen-selection-add'),
            icon: Icons.playlist_add_rounded,
            label: l10n.listenSpanAddToPlaylist,
            onPressed: none ? null : add,
          ),
        if (features.has(AppFeature.recitationDownloads))
          AppSelectionAction(
            key: const ValueKey('listen-selection-download'),
            icon: Icons.download_rounded,
            label: l10n.dlDownload,
            onPressed: none ? null : download,
          ),
      ],
    );
  }
}
