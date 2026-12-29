import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/clock_text.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_progress_ring.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/downloads_providers.dart';
import '../application/playlist_length_provider.dart';
import '../application/playlist_memory_provider.dart';
import '../application/playlists_providers.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../data/reciters_catalogue.dart';
import '../domain/playlist.dart';
import '../domain/reciter.dart';
import 'add_to_playlist_sheet.dart';
import 'download_flow.dart';
import 'listen_choices.dart';
import 'listen_range_sheet.dart';
import 'listen_repeat.dart';
import 'playlist_actions.dart';
import 'playlist_playing.dart';
import 'playlist_reciter.dart';
import 'playlist_words.dart';
import 'span_download_button.dart';

/// One playlist: its name (a tap renames it) with its menu, how many passages
/// it has and whether they are all on the phone, a big «تشغيل» button beside
/// the «عشوائي» switch, how many times to repeat the list, and the passages as rows to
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
  /// From the passage [start]; without one, from the start of the order it is
  /// heard in.
  void _play({int? start}) => ref
      .read(recitationControllerProvider.notifier)
      .playPlaylist(widget.playlistId, startEntry: start);

  /// The passage at [index]: played from its start, or, being the one heard,
  /// paused and gone on with.
  void _playEntry(PlaylistEntry entry, int index) {
    final state = ref.read(recitationControllerProvider);
    final heard =
        state.isActive &&
        state.queue.playlistId == widget.playlistId &&
        state.entryId == entry.id;
    if (!heard) return _play(start: index);
    if (state.status == RecitationStatus.loading) return;
    ref
        .read(recitationControllerProvider.notifier)
        .togglePlaylist(widget.playlistId);
  }

  /// Puts the passage in another playlist too, in the voice it has here.
  Future<void> _copy(PlaylistEntry entry) => showAddToPlaylistSheet(
    context,
    from: entry.from,
    to: entry.to,
    reciterId: entry.reciterId,
    except: widget.playlistId,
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
    await showListenRangeSheet(
      context,
      metadata.surahs.first,
      mode: ListenRangeMode.add,
      playlistId: playlist.id,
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
    final chosen = await showPlaylistReciterSheet(
      context,
      current: entry.reciterId,
      allowCurrent: true,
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
    final length = ref.watch(playlistLengthProvider(playlist.id)).value;
    return AppPageScaffold(
      // The playlist's own name heads the page, where a tap renames it.
      title: l10n.playlistsTitle,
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
                  onFromStart: () => _play(),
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
                child: Padding(
                  padding: EdgeInsetsDirectional.only(bottom: padding.bottom),
                  child: EmptyState(
                    icon: Icons.queue_music_rounded,
                    title: l10n.playlistDetailEmptyTitle,
                    message: l10n.playlistDetailEmptyMessage,
                  ),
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
                    length: length?.entries[entries[i].id],
                    onPlay: () => _playEntry(entries[i], i),
                    onCopy: () => _copy(entries[i]),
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
    required this.onFromStart,
    required this.onAdd,
    required this.onLeaving,
  });

  final Playlist playlist;
  final VoidCallback onFromStart;
  final VoidCallback onAdd;
  final VoidCallback onLeaving;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final display = ref.watch(displayDigitsFormatterProvider);
    final words = PlaylistWords.watch(context, ref);
    final empty = playlist.entries.isEmpty;
    final status = watchPlaylistStatus(ref, playlist.id);
    final playing = status == RecitationStatus.playing;
    final loading = status == RecitationStatus.loading;
    final place = ref.watch(playlistPlaceProvider(playlist.id));
    final shuffled = ref.watch(playlistShuffleProvider(playlist.id));
    void toggleShuffle() => ref
        .read(recitationControllerProvider.notifier)
        .setPlaylistShuffle(playlist.id, shuffle: !shuffled);
    final big = FilledButton.styleFrom(
      minimumSize: const Size(0, AppTokens.playButton),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: '${playlist.name}, ${l10n.playlistRename}',
                excludeSemantics: true,
                onTap: () => renamePlaylist(context, ref, playlist),
                child: InkWell(
                  key: const ValueKey('playlist-title'),
                  borderRadius: BorderRadius.circular(AppTokens.radiusField),
                  onTap: () => renamePlaylist(context, ref, playlist),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppTokens.minTarget,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        playlist.name,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            PlaylistMenuButton(
              playlist: playlist,
              onConfirmedDelete: onLeaving,
            ),
          ],
        ),
        _Summary(playlist: playlist, passages: words.passages(playlist)),
        if (status == null && place != null) ...[
          const SizedBox(height: AppTokens.spaceTiny),
          Text(
            l10n.playlistLeftAt(words.place(place)),
            key: const ValueKey('playlist-place'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ],
        const SizedBox(height: AppTokens.spaceMedium),
        if (!empty) ...[
          Row(
            spacing: AppTokens.spaceSmall,
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('playlist-play'),
                  style: big,
                  onPressed: loading
                      ? null
                      : () => ref
                            .read(recitationControllerProvider.notifier)
                            .togglePlaylist(playlist.id),
                  icon: loading
                      ? const PlaylistSpinner()
                      : Icon(
                          playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                  label: Text(
                    playing
                        ? l10n.recBarPause
                        : status != null || place != null
                        ? l10n.playlistResume
                        : l10n.playlistPlay,
                  ),
                ),
              ),
              // One passage has no order to shuffle.
              if (playlist.entries.length > 1)
                Expanded(
                  // A switch: filled and checked while the list is shuffled.
                  child: MergeSemantics(
                    child: Semantics(
                      toggled: shuffled,
                      child: shuffled
                          ? FilledButton.icon(
                              key: const ValueKey('playlist-shuffle'),
                              style: big,
                              onPressed: toggleShuffle,
                              icon: const Icon(Icons.check_rounded),
                              label: Text(l10n.playlistShuffle),
                            )
                          : OutlinedButton.icon(
                              key: const ValueKey('playlist-shuffle'),
                              style: big,
                              onPressed: toggleShuffle,
                              icon: const Icon(Icons.shuffle_rounded),
                              label: Text(l10n.playlistShuffle),
                            ),
                    ),
                  ),
                ),
            ],
          ),
          // The big button goes on from the place, so starting over is apart.
          if (status != null || place != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('playlist-from-start'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, AppTokens.minTarget),
                ),
                onPressed: onFromStart,
                icon: const Icon(Icons.replay_rounded),
                label: Text(l10n.playlistFromStart),
              ),
            )
          else
            const SizedBox(height: AppTokens.spaceMedium),
          Text(l10n.playlistRepeatTitle, style: theme.textTheme.labelLarge),
          const SizedBox(height: AppTokens.spaceSmall),
          ListenChoices<ListenRepeat>(
            value: ListenRepeat.ofQueue(
              ref.watch(playlistRepeatProvider(playlist.id)),
            ),
            // Kept for this playlist, and heard at once while it plays.
            onChanged: (r) => status == null
                ? ref
                      .read(playlistMemoriesProvider.notifier)
                      .setRepeat(playlist.id, r.queueCount)
                : ref
                      .read(recitationControllerProvider.notifier)
                      .setQueueRepeat(r.queueCount),
            choices: [
              for (final r in ListenRepeat.queueChoices)
                r.choice(l10n, display),
            ],
          ),
          _PlaylistDownload(playlist: playlist),
          const SizedBox(height: AppTokens.spaceMedium),
        ],
        Row(
          spacing: AppTokens.spaceSmall,
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                key: const ValueKey('playlist-add-surahs'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, AppTokens.minTarget),
                ),
                onPressed: () => addSurahsToPlaylist(context, ref, playlist.id),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.playlistAddSurahs),
              ),
            ),
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('playlist-add-passage'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, AppTokens.minTarget),
                ),
                onPressed: onAdd,
                icon: const Icon(Icons.short_text_rounded),
                label: Text(l10n.playlistAddPassage),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

enum _EntryMenu { reciter, copy, remove }

class _EntryRow extends ConsumerWidget {
  const _EntryRow({
    super.key,
    required this.index,
    required this.count,
    required this.playlistId,
    required this.entry,
    required this.title,
    required this.reciter,
    required this.length,
    required this.onPlay,
    required this.onCopy,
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

  /// How long it is, once known.
  final Duration? length;
  final VoidCallback onPlay;
  final VoidCallback onCopy;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onReciter;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // Live: follows the player, however the playlist was started.
    final status = ref.watch(
      recitationControllerProvider.select(
        (s) =>
            s.isActive &&
                s.queue.playlistId == playlistId &&
                s.entryId == entry.id
            ? s.status
            : null,
      ),
    );
    final heard = status != null;
    final digits = ref.watch(displayDigitsFormatterProvider);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppTokens.spaceSmall),
      child: Semantics(
        container: true,
        selected: heard,
        customSemanticsActions: {
          if (index > 0)
            CustomSemanticsAction(label: l10n.playlistMoveUp): onUp,
          if (index < count - 1)
            CustomSemanticsAction(label: l10n.playlistMoveDown): onDown,
        },
        child: AppTileCard(
          title: title,
          subtitle: [
            reciter,
            [
              if (length case final length?) digits(clockText(length)),
              if (heard)
                status == RecitationStatus.paused
                    ? l10n.playlistPaused
                    : l10n.listenNowPlaying,
            ].join(' · '),
          ].where((line) => line.isNotEmpty).join('\n'),
          leading: AppIconBadge(switch (status) {
            null => Icons.menu_book_outlined,
            // What a tap on the row does.
            RecitationStatus.playing => Icons.pause_rounded,
            RecitationStatus.loading => Icons.graphic_eq_rounded,
            _ => Icons.play_arrow_rounded,
          }, emphasized: heard),
          onTap: onPlay,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SpanDownloadButton(
                reciter: _voiceOf(entry, ref.watch(currentReciterProvider)),
                from: entry.from,
                to: entry.to,
                name: title,
              ),
              PopupMenuButton<_EntryMenu>(
                tooltip: l10n.playlistMore(title),
                onSelected: (action) => switch (action) {
                  _EntryMenu.reciter => onReciter(),
                  _EntryMenu.copy => onCopy(),
                  _EntryMenu.remove => onRemove(),
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: _EntryMenu.reciter,
                    child: Text(l10n.playlistChangeReciter),
                  ),
                  PopupMenuItem(
                    value: _EntryMenu.copy,
                    child: Text(l10n.playlistCopyEntry),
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

/// «٣ مقاطع», how long they are together, and that the playlist is on the phone once all of it is.
class _Summary extends ConsumerWidget {
  const _Summary({required this.playlist, required this.passages});

  final Playlist playlist;
  final String passages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final length = ref.watch(playlistLengthProvider(playlist.id)).value;
    return Wrap(
      spacing: AppTokens.spaceMedium,
      runSpacing: AppTokens.spaceHairline,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(passages, style: style),
        if (length != null)
          Text(
            l10n.playlistLength(
              length.estimated
                  ? l10n.playerTotalEstimated(digits(clockText(length.total)))
                  : digits(clockText(length.total)),
            ),
            key: const ValueKey('playlist-length'),
            style: style,
          ),
        if (_allSaved(ref, playlist))
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppTokens.spaceTiny,
            children: [
              Icon(
                Icons.offline_pin_rounded,
                size: AppTokens.iconInButton,
                color: theme.colorScheme.primary,
              ),
              Flexible(child: Text(context.l10n.dlPlaylistSaved, style: style)),
            ],
          ),
      ],
    );
  }
}

/// Whether every passage of [playlist] is on the phone, watched.
bool _allSaved(WidgetRef ref, Playlist playlist) {
  if (!ref.watch(featuresProvider).has(AppFeature.recitationDownloads)) {
    return false;
  }
  final current = ref.watch(currentReciterProvider);
  var all = playlist.entries.isNotEmpty;
  for (final entry in playlist.entries) {
    final reciter = _voiceOf(entry, current);
    final saved = ref.watch(
      spanSavedProvider((
        reciterId: reciter.id,
        from: entry.from,
        to: entry.to,
      )),
    );
    all = all && saved;
  }
  return all;
}

/// Who says [entry]: its own reciter, else the current one.
Reciter _voiceOf(PlaylistEntry entry, Reciter current) =>
    (entry.reciterId == null
        ? null
        : RecitersCatalogue.byId(entry.reciterId!)) ??
    current;

/// «حمّل القائمة», and while it comes, how far it is (a tap pauses). Once it
/// is all on the phone there is nothing to press, and [_Summary] says so.
class _PlaylistDownload extends ConsumerWidget {
  const _PlaylistDownload({required this.playlist});

  final Playlist playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(featuresProvider).has(AppFeature.recitationDownloads) ||
        _allSaved(ref, playlist)) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final current = ref.watch(currentReciterProvider);
    final metadata = ref.watch(quranMetadataProvider).value;
    final requests = <DownloadRequest>[];
    final waiting = <String>{};
    final fetching = <String>{};
    var done = 0.0;
    var total = 0;
    for (final entry in playlist.entries) {
      final reciter = _voiceOf(entry, current);
      final key = (reciterId: reciter.id, from: entry.from, to: entry.to);
      requests.add((reciter: reciter, span: (from: entry.from, to: entry.to)));
      final saved = ref.watch(spanSavedProvider(key));
      final download = saved ? null : ref.watch(spanDownloadProvider(key));
      var ayahs = entry.to.ayah - entry.from.ayah + 1;
      for (var s = entry.from.surah; s < entry.to.surah; s++) {
        ayahs += metadata?.surahs[s - 1].ayahCount ?? 0;
      }
      total += ayahs;
      if (saved) {
        done += ayahs;
        continue;
      }
      done += ayahs * (download?.fraction ?? 0);
      if (download == null || !download.exact) continue;
      if (download.status == DownloadStatus.downloading) {
        fetching.add(download.entryId);
      } else if (download.status == DownloadStatus.waiting) {
        waiting.add(download.entryId);
      }
    }
    final going = waiting.isNotEmpty || fetching.isNotEmpty;
    final fraction = total == 0 ? 0.0 : done / total;
    final digits = ref.watch(displayDigitsFormatterProvider);

    Future<void> pause() async {
      final notifier = ref.read(downloadsProvider.notifier);
      // The one being fetched last, so no other starts in its place.
      for (final id in [...waiting, ...fetching]) {
        await notifier.pause(id);
      }
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppTokens.spaceMedium),
      child: OutlinedButton.icon(
        key: const ValueKey('playlist-download'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppTokens.minTarget),
        ),
        onPressed: going
            ? () => unawaited(pause())
            : () => unawaited(
                startDownload(
                  context,
                  ProviderScope.containerOf(context),
                  requests,
                  announce: false,
                ),
              ),
        icon: going
            ? AppProgressRing(
                value: fraction,
                child: const Icon(Icons.pause_rounded),
              )
            : const Icon(Icons.download_rounded),
        label: Text(
          going
              ? l10n.dlTileActive(digits('${(fraction * 100).floor()}'))
              : l10n.dlDownloadPlaylist,
        ),
      ),
    );
  }
}
