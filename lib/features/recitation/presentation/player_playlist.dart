import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/clock_text.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../settings/application/digits_provider.dart';
import '../application/playlists_providers.dart';
import '../application/recitation_controller.dart';
import '../domain/playlist.dart';
import '../domain/queue_entries.dart';
import '../domain/recitation_item.dart';
import 'listen_options.dart';
import 'listen_repeat.dart';
import 'player_queue_row.dart';
import 'playlist_actions.dart';
import 'playlist_words.dart';

/// The playlist the player is playing, as it is saved now (its name may have
/// changed since); null when it plays none, or one that was deleted.
Playlist? watchPlayingPlaylist(WidgetRef ref) {
  final id = ref.watch(
    recitationControllerProvider.select((s) => s.queue.playlistId),
  );
  return id == null ? null : ref.watch(playlistProvider(id));
}

/// The name of the playlist being played; the queue's own once it is deleted,
/// and null when none is played.
String? watchPlayingPlaylistName(WidgetRef ref) =>
    watchPlayingPlaylist(ref)?.name ??
    ref.watch(
      recitationControllerProvider.select(
        (s) => s.queue.playlistId == null ? null : s.queue.title,
      ),
    );

/// A button that names the playlist being played and opens it. Nothing while
/// none is.
class PlayingPlaylistButton extends ConsumerWidget {
  /// Creates the button.
  const PlayingPlaylistButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlist = watchPlayingPlaylist(ref);
    if (playlist == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    void open() => openPlaylist(context, playlist.id);
    return Semantics(
      button: true,
      label: l10n.playlistOpenNamed(playlist.name),
      excludeSemantics: true,
      onTap: open,
      child: TextButton.icon(
        key: const ValueKey('playing-playlist'),
        style: TextButton.styleFrom(
          minimumSize: const Size.square(AppTokens.minTarget),
          foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
        onPressed: open,
        icon: const Icon(Icons.queue_music_rounded),
        label: Text(
          playlist.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

/// The playlist in the full player: its name, which of its passages is heard
/// and how long it all is, a tap that opens it, and how it repeats.
class PlayerPlaylistCard extends ConsumerWidget {
  /// Creates the card for [queue]; [onOpen] runs before the playlist's page
  /// opens, for the player to get out of the way.
  const PlayerPlaylistCard({
    super.key,
    required this.queue,
    required this.onOpen,
  });

  /// The playlist's queue.
  final RecitationQueue queue;

  /// Called before the page opens.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final playlist = watchPlayingPlaylist(ref);
    final (entryId, total, estimated, repeat) = ref.watch(
      recitationControllerProvider.select(
        (s) => (s.entryId, s.queueDuration, s.queueEstimated, s.repeatQueue),
      ),
    );
    final entries = queueEntries(queue);
    final at = entries.indexWhere((e) => e.id == entryId) + 1;
    final time = total == null ? null : digits(clockText(total));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTileCard(
          key: const ValueKey('player-playlist'),
          leading: const AppIconBadge(
            Icons.queue_music_rounded,
            emphasized: true,
          ),
          title: watchPlayingPlaylistName(ref) ?? l10n.playerQueue,
          subtitle: [
            if (at > 0)
              l10n.playlistEntryOf(digits('$at'), digits('${entries.length}')),
            if (time != null)
              l10n.playlistWholeLength(
                estimated ? l10n.playerTotalEstimated(time) : time,
              ),
          ].join('\n'),
          onTap: playlist == null
              ? null
              : () {
                  // Taken before the player, whose context this is, closes.
                  final opener = playlistOpener(context, playlist.id);
                  onOpen();
                  opener();
                },
        ),
        const SizedBox(height: AppTokens.spaceSmall),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            key: const ValueKey('player-playlist-repeat'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.square(AppTokens.minTarget),
            ),
            onPressed: () => showQueueRepeatSheet(context),
            icon: const Icon(Icons.repeat_rounded),
            label: Text(
              l10n.playlistRepeatValue(
                ListenRepeat.ofQueue(repeat).choice(l10n, digits).label,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The passages of the playlist being played, from the one heard on, in the
/// order they are heard; a tap plays one. Those before it are on the
/// playlist's page.
class PlayerPlaylistEntries extends ConsumerWidget {
  /// Creates the rows for [queue].
  const PlayerPlaylistEntries({super.key, required this.queue});

  /// The playlist's queue.
  final RecitationQueue queue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (current, timeline) = ref.watch(
      recitationControllerProvider.select((s) => (s.entryId, s.timeline)),
    );
    final words = PlaylistWords.watch(context, ref);
    final digits = ref.watch(displayDigitsFormatterProvider);
    final language = Localizations.localeOf(context).languageCode;
    final controller = ref.read(recitationControllerProvider.notifier);
    final entries = queueEntries(queue)
        .skipWhile((e) => current != null && e.id != current)
        .toList();
    return SliverList.builder(
      itemCount: entries.length,
      itemBuilder: (context, i) {
        final entry = entries[i];
        final length = entry.last < timeline.length
            ? timeline.offsetOf(entry.last) +
                  timeline.lengthOf(entry.last) -
                  timeline.offsetOf(entry.first)
            : null;
        return PlayerQueueRow(
          key: ValueKey('player-entry-${entry.id}'),
          title: words.range(
            PlaylistEntry(id: entry.id, from: entry.from, to: entry.to),
          ),
          detail: queue.items[entry.first].reciter.name(language),
          trailing: length == null ? null : digits(clockText(length)),
          current: entry.id == current,
          onTap: () {
            if (entry.id != current) controller.jumpTo(entry.first);
          },
        );
      },
    );
  }
}
