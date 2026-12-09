import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../application/recitation_controller.dart';
import '../domain/playlist.dart';
import 'playlist_actions.dart';
import 'playlist_words.dart';

/// One playlist as a row: its name and how many passages it holds. A tap
/// opens it; the ▶ at its end plays it at once. The row says so while the
/// playlist is the one being heard, however it was started.
class PlaylistTile extends ConsumerWidget {
  /// Creates the row of [playlist]; [menu] adds the rename and delete menu.
  const PlaylistTile({super.key, required this.playlist, this.menu = false});

  /// The playlist.
  final Playlist playlist;

  /// Whether the row has its own menu.
  final bool menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final words = PlaylistWords.watch(context, ref);
    final playing = ref.watch(
      recitationControllerProvider.select(
        (s) => s.isActive && s.queue.playlistId == playlist.id,
      ),
    );
    final empty = playlist.entries.isEmpty;
    void open() => openPlaylist(context, playlist.id);
    return Semantics(
      container: true,
      child: AppTileCard(
        key: ValueKey('playlist-tile-${playlist.id}'),
        title: playlist.name,
        subtitle: words.passages(playlist),
        leading: AppIconBadge(Icons.queue_music_rounded, emphasized: playing),
        onTap: open,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (playing)
              Icon(
                Icons.graphic_eq_rounded,
                semanticLabel: l10n.listenNowPlaying,
                color: scheme.primary,
              ),
            IconButton(
              tooltip: l10n.playlistPlayNamed(playlist.name),
              style: IconButton.styleFrom(
                minimumSize: const Size.square(AppTokens.minTarget),
              ),
              onPressed: empty
                  ? null
                  : () => ref
                        .read(recitationControllerProvider.notifier)
                        .playPlaylist(playlist.id),
              icon: const Icon(Icons.play_arrow_rounded),
            ),
            if (menu) PlaylistMenuButton(playlist: playlist),
          ],
        ),
      ),
    );
  }
}
