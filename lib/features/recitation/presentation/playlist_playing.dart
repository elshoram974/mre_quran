import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/playlist_index_provider.dart';
import '../application/recitation_controller.dart';
import '../domain/playlist.dart';

/// What the player does with the playlist [id], watched; null while something
/// else, or nothing, is queued.
RecitationStatus? watchPlaylistStatus(WidgetRef ref, String id) => ref.watch(
  recitationControllerProvider.select(
    (s) => s.isActive && s.queue.playlistId == id ? s.status : null,
  ),
);

/// The one button that plays [playlist] and, while it is the one heard, pauses
/// it. It goes on from where the playlist was left.
class PlaylistPlayButton extends ConsumerWidget {
  /// Creates the button.
  const PlaylistPlayButton({super.key, required this.playlist});

  /// The playlist.
  final Playlist playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final status = watchPlaylistStatus(ref, playlist.id);
    final playing = status == RecitationStatus.playing;
    final loading = status == RecitationStatus.loading;
    return IconButton(
      tooltip: loading
          ? l10n.recBarLoading
          : playing
          ? l10n.playlistPauseNamed(playlist.name)
          : l10n.playlistPlayNamed(playlist.name),
      style: IconButton.styleFrom(
        minimumSize: const Size.square(AppTokens.minTarget),
      ),
      onPressed: playlist.entries.isEmpty || loading
          ? null
          : () => ref
                .read(recitationControllerProvider.notifier)
                .togglePlaylist(playlist.id),
      icon: loading
          ? const PlaylistSpinner()
          : Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
    );
  }
}

/// The small spinner a button shows in place of its icon while a recording
/// loads.
class PlaylistSpinner extends StatelessWidget {
  /// Creates the spinner.
  const PlaylistSpinner({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: AppTokens.iconInButton,
    child: CircularProgressIndicator(strokeWidth: AppTokens.barProgressHeight),
  );
}

/// The playlists that already hold a passage, named in a line under it: «في
/// قائمة الليل، ورد الصباح و٣ غيرها». Nothing when none does.
class InPlaylists extends ConsumerWidget {
  /// The playlists holding any of [from]..[to] in the voice [reciterId].
  const InPlaylists({
    super.key,
    required this.reciterId,
    required this.from,
    required this.to,
  });

  /// The playlists holding any of [surah] in the voice [reciterId].
  InPlaylists.surah({super.key, required this.reciterId, required int surah})
    : from = AyahRef(surah, 1),
      to = AyahRef(surah, 286);

  /// How many are named; the rest are counted.
  static const int _named = 2;

  /// The voice.
  final String reciterId;

  /// The passage's first ayah.
  final AyahRef from;

  /// The passage's last ayah.
  final AyahRef to;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final held = ref.watch(playlistIndexProvider).holding(reciterId, from, to);
    if (held.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final names = held
        .take(_named)
        .map((p) => '«${p.name}»')
        .join(l10n.localeName == 'ar' ? '، ' : ', ');
    return Row(
      spacing: AppTokens.spaceTiny,
      children: [
        Icon(
          Icons.queue_music_rounded,
          size: AppTokens.iconInButton,
          color: theme.colorScheme.primary,
        ),
        Expanded(
          child: Text(
            held.length <= _named
                ? l10n.playlistIn(names)
                : l10n.playlistInMore(
                    names,
                    ref.watch(digitsFormatterProvider)(held.length - _named),
                  ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}
