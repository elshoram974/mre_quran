import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../application/playlists_providers.dart';
import '../domain/playlist.dart';
import 'playlist_name_sheet.dart';
import 'surah_picker_sheet.dart';

/// Opens the page of the playlist [id], when the app has a router (it always
/// does outside tests), unless it is the page on screen already.
void openPlaylist(BuildContext context, String id) =>
    playlistOpener(context, id)();

/// What [openPlaylist] does, to be run once [context] may be gone: after the
/// sheet that asks for it has closed.
VoidCallback playlistOpener(BuildContext context, String id) {
  final router = GoRouter.maybeOf(context);
  final path = AppRoute.playlistPath(id);
  return () {
    if (router == null || router.state.matchedLocation == path) return;
    router.push(path);
  };
}

/// Runs [body], one change to the playlists, and never lets its failure
/// escape: a full list ([PlaylistLimitException]) says so, anything else is
/// logged and says the change was not saved. Both are said on [messenger], or
/// by [onMessage] when given.
/// Returns what [body] returns, or null when it failed.
///
/// Every mutation the playlist screens make goes through this one place.
Future<T?> guardPlaylist<T>(
  ScaffoldMessengerState? messenger,
  AppLocalizations l10n,
  Future<T> Function() body, {
  void Function(String message)? onMessage,
}) async {
  void say(String message) {
    if (onMessage != null) {
      onMessage(message);
    } else {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(AppSnackBar(message));
    }
  }

  try {
    return await body();
  } on PlaylistLimitException {
    say(l10n.playlistFull);
  } on Object catch (e, s) {
    AppLogger.recovered(e, s, 'A playlist change failed');
    say(l10n.playlistFailed);
  }
  return null;
}

/// Ticks surahs and adds each whole to the playlist [id], said by the reciter
/// chosen on the picker.
Future<void> addSurahsToPlaylist(
  BuildContext context,
  WidgetRef ref,
  String id,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final notifier = ref.read(playlistsProvider.notifier);
  final metadata = await ref.read(quranMetadataProvider.future);
  if (!context.mounted) return;
  final picked = await showSurahPickerSheet(
    context,
    title: l10n.playlistAddSurahs,
    confirmLabel: l10n.playlistAddSurahsConfirm,
    confirmIcon: Icons.playlist_add_rounded,
    chooseReciter: true,
  );
  if (picked == null) return;
  await guardPlaylist(
    messenger,
    l10n,
    () => notifier.addEntries(id, [
      for (final n in picked.surahs)
        (
          from: AyahRef(n, 1),
          to: AyahRef(n, metadata.surahs[n - 1].ayahCount),
          reciterId: picked.reciterId,
        ),
    ]),
  );
}

/// Asks for a new name for [playlist] and keeps it.
Future<void> renamePlaylist(
  BuildContext context,
  WidgetRef ref,
  Playlist playlist,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final notifier = ref.read(playlistsProvider.notifier);
  final name = await showPlaylistNameSheet(
    context,
    title: l10n.playlistRenameTitle,
    confirmLabel: l10n.playlistSave,
    initial: playlist.name,
  );
  if (name == null) return;
  await guardPlaylist(
    messenger,
    l10n,
    () => notifier.rename(playlist.id, name),
  );
}

/// Asks, then deletes [playlist]. [onConfirmed] runs once the person has
/// said yes and before the playlist is gone, so a page showing it can leave
/// without ever showing it missing. Returns whether it was deleted.
Future<bool> deletePlaylist(
  BuildContext context,
  WidgetRef ref,
  Playlist playlist, {
  VoidCallback? onConfirmed,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final notifier = ref.read(playlistsProvider.notifier);
  final sure = await AppConfirmSheet.show(
    context: context,
    title: l10n.playlistDeleteTitle(playlist.name),
    message: l10n.playlistDeleteMessage,
    confirmLabel: l10n.playlistDelete,
    cancelLabel: l10n.playlistCancel,
    icon: Icons.delete_outline_rounded,
    destructive: true,
  );
  if (!sure) return false;
  onConfirmed?.call();
  final done = await guardPlaylist(messenger, l10n, () async {
    await notifier.delete(playlist.id);
    return true;
  });
  return done ?? false;
}

/// What a playlist's menu offers.
enum PlaylistMenuAction {
  /// Change the name.
  rename,

  /// Delete the list.
  delete,
}

/// The «⋮» menu of a playlist: rename and delete. [onConfirmedDelete] runs
/// once a delete is confirmed.
class PlaylistMenuButton extends ConsumerWidget {
  /// Creates the menu of [playlist].
  const PlaylistMenuButton({
    super.key,
    required this.playlist,
    this.onConfirmedDelete,
  });

  /// The playlist.
  final Playlist playlist;

  /// Called when the person confirmed the delete, before the playlist goes.
  final VoidCallback? onConfirmedDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return PopupMenuButton<PlaylistMenuAction>(
      tooltip: l10n.playlistMore(playlist.name),
      constraints: const BoxConstraints(minWidth: 160),
      onSelected: (action) async {
        switch (action) {
          case PlaylistMenuAction.rename:
            await renamePlaylist(context, ref, playlist);
          case PlaylistMenuAction.delete:
            await deletePlaylist(
              context,
              ref,
              playlist,
              onConfirmed: onConfirmedDelete,
            );
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: PlaylistMenuAction.rename,
          child: Text(l10n.playlistRename),
        ),
        PopupMenuItem(
          value: PlaylistMenuAction.delete,
          child: Text(l10n.playlistDelete),
        ),
      ],
    );
  }
}
