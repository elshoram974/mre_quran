import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../application/playlist_memory_provider.dart';
import '../application/recitation_controller.dart';
import '../domain/playlist.dart';
import 'playlist_actions.dart';
import 'playlist_playing.dart';
import 'playlist_words.dart';

/// One playlist as a row: its name and how many passages it holds. A tap
/// opens it; the ▶ at its end goes on with it at once, and is a pause while the
/// playlist is the one being heard, however it was started. Where it was left
/// is said under its name.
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
    final status = watchPlaylistStatus(ref, playlist.id);
    final active = status != null;
    final place = ref.watch(playlistPlaceProvider(playlist.id));
    void open() => openPlaylist(context, playlist.id);
    return Semantics(
      container: true,
      child: AppTileCard(
        key: ValueKey('playlist-tile-${playlist.id}'),
        title: playlist.name,
        subtitle: active || place == null
            ? words.passages(playlist)
            : '${words.passages(playlist)}\n'
                  '${l10n.playlistLeftAt(words.place(place))}',
        leading: AppIconBadge(Icons.queue_music_rounded, emphasized: active),
        onTap: open,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status == RecitationStatus.playing)
              Icon(
                Icons.graphic_eq_rounded,
                semanticLabel: l10n.listenNowPlaying,
                color: scheme.primary,
              ),
            PlaylistPlayButton(playlist: playlist),
            if (menu) PlaylistMenuButton(playlist: playlist),
          ],
        ),
      ),
    );
  }
}
