import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_fold_header.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/empty_state.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/downloads_providers.dart';
import '../application/playlist_index_provider.dart';
import '../application/playlists_providers.dart';
import '../domain/audio_download.dart';
import '../domain/download_groups.dart';
import 'download_card.dart';
import 'new_download_sheet.dart';
import 'recitation_reciter_storage_sheet.dart';

/// What the person downloaded (D-268): what is still coming first, then what is
/// on the phone, under the name of its reciter or of the playlists it is in,
/// and narrowed to surahs, juz or ayahs. New downloads start here.
class DownloadsPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const DownloadsPage({super.key});

  @override
  ConsumerState<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends ConsumerState<DownloadsPage> {
  _Shown _shown = _Shown.all;

  /// The groups folded away.
  final _folded = <String>{};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(downloadsProvider);
    final state = async.value;
    final entries = state?.entries ?? const <DownloadEntry>[];
    final coming = <DownloadEntry>[];
    final saved = <DownloadEntry>[];
    for (final entry in entries) {
      (state!.statusOf(entry) == DownloadStatus.saved ? saved : coming).add(
        entry,
      );
    }
    // In the order they are fetched: the one at hand, then the oldest.
    int rank(DownloadEntry e) => state!.statusOf(e).index;
    coming.sort((a, b) {
      final by = rank(a).compareTo(rank(b));
      return by != 0 ? by : a.createdAt.compareTo(b.createdAt);
    });
    return AppPageScaffold(
      title: l10n.dlTitle,
      loading: async.isLoading && state == null,
      body: ContentContainer(
        child: ListView(
          padding: pagePadding(context),
          children: [
            FilledButton.icon(
              key: const ValueKey('dl-new'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(AppTokens.playButton),
              ),
              onPressed: () => showNewDownloadSheet(context),
              icon: const Icon(Icons.download_rounded),
              label: Text(l10n.dlNew),
            ),
            if (state != null && entries.isEmpty)
              SizedBox(
                height: AppTokens.emptyStateHeight,
                child: EmptyState(
                  icon: Icons.download_for_offline_outlined,
                  title: l10n.dlEmptyTitle,
                  message: l10n.dlEmptyMessage,
                ),
              ),
            if (coming.isNotEmpty) ...[
              const SizedBox(height: AppTokens.spaceMedium),
              AppSectionHeader(title: l10n.dlComing),
              Text(
                l10n.dlBackgroundNote,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSmall),
              for (final entry in coming) ...[
                DownloadCard(
                  key: ValueKey(entry.id),
                  entry: entry,
                  status: state!.statusOf(entry),
                  progress: state.progress[entry.id],
                ),
                const SizedBox(height: AppTokens.spaceSmall),
              ],
            ],
            if (saved.isNotEmpty) ..._saved(saved),
          ],
        ),
      ),
    );
  }

  List<Widget> _saved(List<DownloadEntry> saved) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final metadata = ref.watch(quranMetadataProvider).value;
    final playlists = ref.watch(featuresProvider).has(AppFeature.playlists);
    final index = ref.watch(playlistIndexProvider);
    List<String> playlistsOf(DownloadEntry e) => [
      if (playlists)
        for (final p in index.holding(e.reciterId, e.from, e.to)) p.id,
    ];
    bool fits(_Shown shown, DownloadEntry e) => switch (shown) {
      _Shown.all => true,
      _Shown.playlists => playlistsOf(e).isNotEmpty,
      _ =>
        metadata != null &&
            downloadKind(metadata, (from: e.from, to: e.to)) == shown.kind,
    };
    // Only what narrows the list: a choice with nothing in it, or with all of
    // it when it groups by nothing new, is not offered.
    final choices = [
      _Shown.all,
      for (final shown in _Shown.values.skip(1))
        if (saved.where((e) => fits(shown, e)).length case final n
            when n > 0 && (n < saved.length || shown == _Shown.playlists))
          shown,
    ];
    final shown = choices.contains(_shown) ? _shown : _Shown.all;
    final byPlaylist = shown == _Shown.playlists;
    final groups = groupInMushafOrder(
      saved.where((e) => fits(shown, e)),
      keysOf: (e) => byPlaylist ? playlistsOf(e) : [e.reciterId],
      at: (e) => e.from,
    );
    return [
      const SizedBox(height: AppTokens.spaceMedium),
      AppSectionHeader(title: l10n.dlOnPhone),
      if (choices.length > 1) ...[
        Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            for (final choice in choices)
              ChoiceChip(
                key: ValueKey('dl-show-${choice.name}'),
                label: Text(switch (choice) {
                  _Shown.all => l10n.dlShowAll,
                  _Shown.surahs => l10n.dlShowSurahs,
                  _Shown.juz => l10n.dlShowJuz,
                  _Shown.ayahs => l10n.dlShowAyahs,
                  _Shown.playlists => l10n.dlShowPlaylists,
                }),
                selected: choice == shown,
                onSelected: (_) => setState(() => _shown = choice),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceMedium),
      ],
      for (final MapEntry(key: id, value: rows) in groups.entries) ...[
        AppFoldHeader(
          key: ValueKey('dl-group-$id'),
          title: byPlaylist
              ? ref.watch(playlistProvider(id))?.name ?? ''
              : reciterNameOf(context, id),
          count: digits('${rows.length}'),
          open: !_folded.contains(id),
          onToggle: () => setState(() {
            if (!_folded.remove(id)) _folded.add(id);
          }),
        ),
        const SizedBox(height: AppTokens.spaceSmall),
        if (!_folded.contains(id))
          for (final entry in rows) ...[
            SavedDownloadRow(
              key: ValueKey(byPlaylist ? '$id/${entry.id}' : entry.id),
              entry: entry,
              inPlaylist: byPlaylist,
            ),
            const SizedBox(height: AppTokens.spaceSmall),
          ],
      ],
    ];
  }
}

/// Which of what is on the phone is shown.
enum _Shown {
  all(null),
  surahs(DownloadKind.surahs),
  juz(DownloadKind.juz),
  ayahs(DownloadKind.ayahs),
  playlists(null);

  const _Shown(this.kind);

  final DownloadKind? kind;
}
