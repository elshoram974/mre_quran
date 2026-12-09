import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/playlists_providers.dart';
import '../application/recitation_controller.dart';
import '../data/reciters_catalogue.dart';
import '../domain/playlist.dart';
import '../domain/reciter.dart';
import 'listen_choices.dart';
import 'listen_range_sheet.dart';
import 'listen_repeat.dart';
import 'playlist_actions.dart';
import 'playlist_words.dart';

/// One playlist: its name (a tap renames it), big «تشغيل» and «عشوائي»
/// buttons, how many times to repeat the list, and the passages as rows to
/// play from, to reorder (by dragging the handle, or by the move actions a
/// screen reader or keyboard offers), to give another reciter and to remove.
/// The passage being heard is marked, however the playlist was started.
class PlaylistDetailPage extends ConsumerStatefulWidget {
  /// Creates the page of the playlist [playlistId].
  const PlaylistDetailPage({super.key, required this.playlistId});

  /// The playlist shown.
  final String playlistId;

  @override
  ConsumerState<PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends ConsumerState<PlaylistDetailPage> {
  ListenRepeat _repeat = const ListenRepeat.times(1);

  void _play({bool shuffle = false, int start = 0}) => ref
      .read(recitationControllerProvider.notifier)
      .playPlaylist(
        widget.playlistId,
        startEntry: start,
        shuffle: shuffle,
        repeat: _repeat.queueCount,
      );

  /// Set once a delete is confirmed: the page is on its way out and shows
  /// nothing instead of «not found» while the playlist goes.
  bool _leaving = false;

  /// Goes back to where the page was opened from; a deep link, with nothing
  /// to go back to, lands on the Listen tab.
  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoute.listen.path);
    }
  }

  Future<void> _addPassage(Playlist playlist) async {
    final metadata = await ref.read(quranMetadataProvider.future);
    if (!mounted) return;
    final notifier = ref.read(playlistsProvider.notifier);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = context.l10n;
    final navigator = Navigator.of(context, rootNavigator: true);
    await showListenRangeSheet(
      context,
      metadata.surahs.first,
      onAddToPlaylist: (from, to) async {
        // The range sheet is the top route of the root navigator.
        navigator.pop();
        final added = await guardPlaylist(
          messenger,
          l10n,
          () => notifier.addEntry(playlist.id, from: from, to: to),
        );
        if (added == null) return;
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            AppSnackBar(
              l10n.playlistAdded(playlist.name),
              action: SnackBarAction(
                label: l10n.undo,
                onPressed: () => unawaited(
                  guardPlaylist(
                    messenger,
                    l10n,
                    () => notifier.removeEntry(playlist.id, added.id),
                  ),
                ),
              ),
            ),
          );
      },
    );
  }

  Future<void> _move(Playlist playlist, int oldIndex, int newIndex) {
    final notifier = ref.read(playlistsProvider.notifier);
    final messenger = ScaffoldMessenger.maybeOf(context);
    return guardPlaylist(
      messenger,
      context.l10n,
      () => notifier.moveEntry(playlist.id, oldIndex, newIndex),
    );
  }

  Future<void> _remove(Playlist playlist, int index) async {
    final notifier = ref.read(playlistsProvider.notifier);
    final entry = playlist.entries[index];
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final removed = await guardPlaylist(messenger, l10n, () async {
      await notifier.removeEntry(playlist.id, entry.id);
      return true;
    });
    if (removed != true) return;
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        AppSnackBar(
          l10n.playlistEntryRemoved,
          action: SnackBarAction(
            label: l10n.undo,
            // The same entry, with its id, back at its place, in one change.
            onPressed: () => unawaited(
              guardPlaylist(
                messenger,
                l10n,
                () => notifier.insertEntry(playlist.id, index, entry),
              ),
            ),
          ),
        ),
      );
  }

  Future<void> _chooseReciter(Playlist playlist, PlaylistEntry entry) async {
    final notifier = ref.read(playlistsProvider.notifier);
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final chosen = await AppSheet.show<_ReciterChoice>(
      context: context,
      expandable: true,
      builder: (_) => _ReciterSheet(current: entry.reciterId),
    );
    if (chosen == null) return;
    await guardPlaylist(
      messenger,
      l10n,
      () => notifier.setEntryReciter(playlist.id, entry.id, chosen.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final playlist = ref.watch(playlistProvider(widget.playlistId));
    final loading = ref.watch(playlistsProvider).isLoading;
    if (playlist == null) {
      return AppPageScaffold(
        title: l10n.playlistsTitle,
        loading: loading,
        body: loading || _leaving
            ? const SizedBox.shrink()
            : EmptyState(
                icon: Icons.queue_music_rounded,
                title: l10n.playlistNotFound,
                message: '',
              ),
      );
    }
    final padding = pagePadding(context);
    final words = PlaylistWords.watch(context, ref);
    final entries = playlist.entries;
    return AppPageScaffold(
      title: playlist.name,
      body: ContentContainer(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
                padding.start,
                padding.top,
                padding.end,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: _Header(
                  playlist: playlist,
                  repeat: _repeat,
                  onRepeat: (r) => setState(() => _repeat = r),
                  onPlay: () => _play(),
                  onShuffle: () => _play(shuffle: true),
                  onAdd: () => _addPassage(playlist),
                  onLeaving: () {
                    setState(() => _leaving = true);
                    _leave();
                  },
                ),
              ),
            ),
            if (entries.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.queue_music_rounded,
                  title: l10n.playlistDetailEmptyTitle,
                  message: l10n.playlistDetailEmptyMessage,
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  padding.start,
                  AppTokens.spaceMedium,
                  padding.end,
                  padding.bottom,
                ),
                sliver: SliverReorderableList(
                  itemCount: entries.length,
                  // `to` is the final index; the notifier wants the slot
                  // before the move.
                  onReorderItem: (from, to) =>
                      _move(playlist, from, to > from ? to + 1 : to),
                  proxyDecorator: (child, _, _) =>
                      Material(type: MaterialType.transparency, child: child),
                  itemBuilder: (context, i) => _EntryRow(
                    key: ValueKey(entries[i].id),
                    index: i,
                    count: entries.length,
                    playlistId: playlist.id,
                    entry: entries[i],
                    title: words.range(entries[i]),
                    reciter: words.reciter(entries[i]),
                    onPlay: () => _play(start: i),
                    onUp: () => _move(playlist, i, i - 1),
                    onDown: () => _move(playlist, i, i + 2),
                    onReciter: () => _chooseReciter(playlist, entries[i]),
                    onRemove: () => _remove(playlist, i),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.playlist,
    required this.repeat,
    required this.onRepeat,
    required this.onPlay,
    required this.onShuffle,
    required this.onAdd,
    required this.onLeaving,
  });

  final Playlist playlist;
  final ListenRepeat repeat;
  final ValueChanged<ListenRepeat> onRepeat;
  final VoidCallback onPlay;
  final VoidCallback onShuffle;
  final VoidCallback onAdd;
  final VoidCallback onLeaving;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final display = ref.watch(displayDigitsFormatterProvider);
    final words = PlaylistWords.watch(context, ref);
    final empty = playlist.entries.isEmpty;
    final big = FilledButton.styleFrom(
      minimumSize: const Size(0, AppTokens.playButton),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: '${playlist.name}, ${l10n.playlistRename}',
          excludeSemantics: true,
          onTap: () => renamePlaylist(context, ref, playlist),
          child: InkWell(
            key: const ValueKey('playlist-title'),
            borderRadius: BorderRadius.circular(AppTokens.radiusField),
            onTap: () => renamePlaylist(context, ref, playlist),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      playlist.name,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceSmall),
                  const Icon(Icons.edit_outlined),
                ],
              ),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                words.passages(playlist),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            PlaylistMenuButton(
              playlist: playlist,
              onConfirmedDelete: onLeaving,
            ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        if (!empty) ...[
          Wrap(
            spacing: AppTokens.spaceSmall,
            runSpacing: AppTokens.spaceSmall,
            children: [
              FilledButton.icon(
                key: const ValueKey('playlist-play'),
                style: big,
                onPressed: onPlay,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(l10n.playlistPlay),
              ),
              FilledButton.tonalIcon(
                key: const ValueKey('playlist-shuffle'),
                style: big,
                onPressed: onShuffle,
                icon: const Icon(Icons.shuffle_rounded),
                label: Text(l10n.playlistShuffle),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          Text(l10n.playlistRepeatTitle, style: theme.textTheme.labelLarge),
          const SizedBox(height: AppTokens.spaceSmall),
          ListenChoices<ListenRepeat>(
            value: repeat,
            onChanged: onRepeat,
            choices: [
              for (final r in ListenRepeat.queueChoices)
                r.choice(l10n, display),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMedium),
        ],
        OutlinedButton.icon(
          key: const ValueKey('playlist-add-passage'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, AppTokens.minTarget),
          ),
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.playlistAddPassage),
        ),
      ],
    );
  }
}

enum _EntryMenu { reciter, remove }

class _EntryRow extends ConsumerWidget {
  const _EntryRow({
    super.key,
    required this.index,
    required this.count,
    required this.playlistId,
    required this.entry,
    required this.title,
    required this.reciter,
    required this.onPlay,
    required this.onUp,
    required this.onDown,
    required this.onReciter,
    required this.onRemove,
  });

  final int index;
  final int count;
  final String playlistId;
  final PlaylistEntry entry;
  final String title;
  final String reciter;
  final VoidCallback onPlay;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onReciter;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    // Live: follows the player, however the playlist was started.
    final playing = ref.watch(
      recitationControllerProvider.select(
        (s) =>
            s.isActive &&
            s.queue.playlistId == playlistId &&
            s.entryId == entry.id,
      ),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppTokens.spaceSmall),
      child: Semantics(
        container: true,
        selected: playing,
        customSemanticsActions: {
          if (index > 0)
            CustomSemanticsAction(label: l10n.playlistMoveUp): onUp,
          if (index < count - 1)
            CustomSemanticsAction(label: l10n.playlistMoveDown): onDown,
        },
        child: AppTileCard(
          title: title,
          subtitle: playing ? '$reciter · ${l10n.listenNowPlaying}' : reciter,
          leading: AppIconBadge(
            playing ? Icons.graphic_eq_rounded : Icons.menu_book_outlined,
            emphasized: playing,
          ),
          onTap: onPlay,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: l10n.playlistPlayFrom(title),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(AppTokens.minTarget),
                  foregroundColor: playing ? scheme.primary : null,
                ),
                onPressed: onPlay,
                icon: const Icon(Icons.play_arrow_rounded),
              ),
              PopupMenuButton<_EntryMenu>(
                tooltip: l10n.playlistMore(title),
                onSelected: (action) => switch (action) {
                  _EntryMenu.reciter => onReciter(),
                  _EntryMenu.remove => onRemove(),
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: _EntryMenu.reciter,
                    child: Text(l10n.playlistChangeReciter),
                  ),
                  PopupMenuItem(
                    value: _EntryMenu.remove,
                    child: Text(l10n.playlistRemoveEntry),
                  ),
                ],
              ),
              ReorderableDragStartListener(
                index: index,
                child: Semantics(
                  label: l10n.playlistDragHandle,
                  child: const SizedBox.square(
                    dimension: AppTokens.minTarget,
                    child: Icon(Icons.drag_handle_rounded),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the reciter sheet answers: [id] null is the current reciter.
typedef _ReciterChoice = ({String? id});

class _ReciterSheet extends StatelessWidget {
  const _ReciterSheet({required this.current});

  final String? current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    Widget row(String? id, String name) => ListTile(
      minTileHeight: AppTokens.minTarget + AppTokens.spaceMedium,
      selected: id == current,
      title: Text(name),
      trailing: id == current ? const Icon(Icons.check_circle_rounded) : null,
      onTap: () => Navigator.of(context).pop<_ReciterChoice>((id: id)),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        0,
        AppTokens.gutterCompact,
        AppTokens.spaceLarge,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.playlistReciterTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          row(null, l10n.playlistCurrentReciter),
          for (final Reciter r in RecitersCatalogue.all)
            row(r.id, r.name(language)),
        ],
      ),
    );
  }
}
