import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../application/playlists_providers.dart';
import 'add_to_playlist_sheet.dart';
import 'playlist_actions.dart';
import 'playlist_tile.dart';

/// «قوائمي» on the Listen page: the person's playlists, the most recently
/// changed first, each playable at once, and a tile to make a new one. With
/// none yet, one line and the create button. «عرض الكل» appears only when
/// there are more than [shown].
class PlaylistsSection extends ConsumerWidget {
  /// Creates the section.
  const PlaylistsSection({super.key});

  /// How many playlists the section lists before sending the rest to the
  /// playlists page.
  static const int shown = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final async = ref.watch(playlistsProvider);
    final playlists = ref.watch(playlistsByRecentProvider);
    Future<void> create() async {
      final made = await createPlaylistWithName(context, ref);
      if (made == null || !context.mounted) return;
      await addSurahsToPlaylist(context, ref, made.id);
      if (context.mounted) openPlaylist(context, made.id);
    }

    final Widget body;
    if (async.hasError && !async.hasValue) {
      body = AppCard(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppTokens.spaceSmall),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.playlistLoadError),
              const SizedBox(height: AppTokens.spaceSmall),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, AppTokens.minTarget),
                ),
                onPressed: () => ref.invalidate(playlistsProvider),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      );
    } else if (async.hasValue && playlists.isEmpty) {
      body = AppCard(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppTokens.spaceSmall),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.playlistEmptyTitle, style: theme.textTheme.titleSmall),
              const SizedBox(height: AppTokens.spaceTiny),
              Text(
                l10n.playlistEmptyMessage,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppTokens.spaceMedium),
              FilledButton.icon(
                key: const ValueKey('playlist-create'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, AppTokens.minTarget),
                ),
                onPressed: create,
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.playlistNew),
              ),
            ],
          ),
        ),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final playlist in playlists.take(shown)) ...[
            PlaylistTile(playlist: playlist),
            const SizedBox(height: AppTokens.spaceSmall),
          ],
          AppTileCard(
            key: const ValueKey('playlist-create'),
            title: l10n.playlistNew,
            leading: const AppIconBadge(Icons.add_rounded),
            trailing: const SizedBox.shrink(),
            onTap: create,
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  l10n.playlistsTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
            if (playlists.length > shown)
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, AppTokens.minTarget),
                ),
                onPressed: () => context.push(AppRoute.listenPlaylists.path),
                child: Text(l10n.playlistSeeAll),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceSmall),
        body,
      ],
    );
  }
}
