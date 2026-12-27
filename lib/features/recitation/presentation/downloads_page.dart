import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_group_card.dart';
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
import 'download_rows.dart';
import 'new_download_sheet.dart';
import 'playlist_actions.dart';
import 'recitation_reciter_storage_sheet.dart';
import 'recitation_storage_format.dart';
import 'saved_group.dart';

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
            if (coming.isNotEmpty) ..._coming(state!, coming),
            if (saved.isNotEmpty) ..._saved(saved),
          ],
        ),
      ),
    );
  }

  List<Widget> _coming(DownloadsState state, List<DownloadEntry> coming) {
    final l10n = context.l10n;
    final notifier = ref.read(downloadsProvider.notifier);
    final going = coming.any(
      (e) => switch (state.statusOf(e)) {
        DownloadStatus.downloading || DownloadStatus.waiting => true,
        _ => false,
      },
    );
    return [
      const SizedBox(height: AppTokens.spaceMedium),
      Row(
        children: [
          Expanded(child: AppSectionHeader(title: l10n.dlComing)),
          // One has its own button.
          if (coming.length > 1)
            TextButton(
              key: const ValueKey('dl-all'),
              onPressed: going ? notifier.pauseAll : notifier.resumeAll,
              child: Text(going ? l10n.dlPauseAll : l10n.dlResumeAll),
            ),
        ],
      ),
      AppGroupCard(
        children: [
          for (final entry in coming)
            ComingDownloadRow(
              key: ValueKey(entry.id),
              entry: entry,
              status: state.statusOf(entry),
              progress: state.progress[entry.id],
            ),
        ],
      ),
      if (going) ...[
        const SizedBox(height: AppTokens.spaceSmall),
        Text(
          l10n.dlBackgroundNote,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    ];
  }

  /// How many [entries] are, and what they take when it is known and is not
  /// said again by the only one.
  String _amount(List<DownloadEntry> entries) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final bytes = entries.length < 2 ? 0 : downloadedBytes(ref, entries) ?? 0;
    return [
      l10n.savedCount(entries.length, digits('${entries.length}')),
      if (bytes > 0) formatStorageSize(l10n, bytes, digits),
    ].join(' · ');
  }

  Future<void> _deleteAll(String name, List<DownloadEntry> entries) async {
    final l10n = context.l10n;
    final notifier = ref.read(downloadsProvider.notifier);
    final sure = await AppConfirmSheet.show(
      context: context,
      title: l10n.dlDeleteTitle(name),
      message: l10n.dlDeleteAllMessage,
      confirmLabel: l10n.dlDeleteAll,
      cancelLabel: l10n.dlCancel,
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!sure) return;
    for (final entry in entries) {
      await notifier.remove(entry.id);
    }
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
    final choices = {
      _Shown.all: saved.length,
      for (final shown in _Shown.values.skip(1))
        if (saved.where((e) => fits(shown, e)).length case final n
            when n > 0 && (n < saved.length || shown == _Shown.playlists))
          shown: n,
    };
    final shown = choices.containsKey(_shown) ? _shown : _Shown.all;
    final byPlaylist = shown == _Shown.playlists;
    final groups = groupInMushafOrder(
      saved.where((e) => fits(shown, e)),
      keysOf: (e) => byPlaylist ? playlistsOf(e) : [e.reciterId],
      at: (e) => e.from,
    );
    return [
      const SizedBox(height: AppTokens.spaceMedium),
      AppSectionHeader(
        title: l10n.dlOnPhone,
        subtitle: groups.length > 1 ? _amount(saved) : null,
      ),
      if (choices.length > 1) ...[
        // One line, that scrolls when it must.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: AppTokens.spaceSmall,
            children: [
              for (final MapEntry(key: choice, value: count) in choices.entries)
                ChoiceChip(
                  key: ValueKey('dl-show-${choice.name}'),
                  label: Text(
                    '${switch (choice) {
                      _Shown.all => l10n.dlShowAll,
                      _Shown.surahs => l10n.dlShowSurahs,
                      _Shown.juz => l10n.dlShowJuz,
                      _Shown.ayahs => l10n.dlShowAyahs,
                      _Shown.playlists => l10n.dlShowPlaylists,
                    }} ${digits('$count')}',
                  ),
                  selected: choice == shown,
                  onSelected: (_) => setState(() => _shown = choice),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceSmall),
      ],
      for (final MapEntry(key: id, value: rows) in groups.entries) ...[
        if (byPlaylist)
          SavedGroup(
            key: ValueKey('dl-group-$id'),
            icon: Icons.queue_music_rounded,
            title: ref.watch(playlistProvider(id))?.name ?? '',
            detail: _amount(rows),
            count: rows.length,
            rowAt: (i) => SavedDownloadRow(
              key: ValueKey('$id/${rows[i].id}'),
              entry: rows[i],
              inPlaylist: true,
            ),
            trailing: const AppForwardChevron(),
            onOpen: () => openPlaylist(context, id),
          )
        else
          SavedGroup(
            key: ValueKey('dl-group-$id'),
            icon: Icons.record_voice_over_rounded,
            title: reciterNameOf(context, id),
            detail: _amount(rows),
            count: rows.length,
            rowAt: (i) =>
                SavedDownloadRow(key: ValueKey(rows[i].id), entry: rows[i]),
            // A lone one has its own menu, and what is narrowed is not all.
            trailing: rows.length < 2 || shown != _Shown.all
                ? null
                : IconButton(
                    key: ValueKey('dl-delete-$id'),
                    tooltip: l10n.dlDeleteAll,
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () =>
                        _deleteAll(reciterNameOf(context, id), rows),
                  ),
          ),
        const SizedBox(height: AppTokens.spaceMedium),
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
