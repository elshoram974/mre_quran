import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/playlists_providers.dart';
import 'add_to_playlist_sheet.dart';
import 'playlist_actions.dart';
import 'playlist_tile.dart';

/// Every playlist, most recently changed first, each with its ▶ and a menu
/// to rename or delete it, and a tile to make a new one.
class PlaylistsPage extends ConsumerWidget {
  /// Creates the page.
  const PlaylistsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(playlistsProvider);
    final playlists = ref.watch(playlistsByRecentProvider);
    final padding = pagePadding(context);
    Future<void> create() async {
      final made = await createPlaylistWithName(context, ref);
      if (made == null || !context.mounted) return;
      await addSurahsToPlaylist(context, ref, made.id);
      if (context.mounted) openPlaylist(context, made.id);
    }

    final Widget body;
    if (async.hasError && !async.hasValue) {
      body = EmptyState(
        icon: Icons.error_outline,
        title: l10n.playlistLoadError,
        message: '',
        actionLabel: l10n.retry,
        onAction: () => ref.invalidate(playlistsProvider),
      );
    } else if (async.hasValue && playlists.isEmpty) {
      body = EmptyState(
        icon: Icons.queue_music_rounded,
        title: l10n.playlistEmptyTitle,
        message: l10n.playlistEmptyMessage,
        actionLabel: l10n.playlistNew,
        onAction: create,
      );
    } else {
      body = ContentContainer(
        child: ListView(
          padding: padding,
          children: [
            AppTileCard(
              key: const ValueKey('playlist-create'),
              title: l10n.playlistNew,
              leading: const AppIconBadge(Icons.add_rounded),
              trailing: const SizedBox.shrink(),
              onTap: create,
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            for (final playlist in playlists) ...[
              PlaylistTile(
                key: ValueKey(playlist.id),
                playlist: playlist,
                menu: true,
              ),
              const SizedBox(height: AppTokens.spaceSmall),
            ],
          ],
        ),
      );
    }
    return AppPageScaffold(
      title: l10n.playlistsTitle,
      loading: async.isLoading && !async.hasValue,
      body: body,
    );
  }
}
