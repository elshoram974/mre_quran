import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../application/playlists_providers.dart';
import '../domain/playlist.dart';
import 'playlist_actions.dart';
import 'playlist_name_sheet.dart';
import 'playlist_words.dart';

/// Asks for a name (the next free «قائمة N» is filled in) and makes a
/// playlist with it. Returns the new playlist, or null when the person
/// cancels or it could not be made (which is said, on [messenger] or by
/// [onMessage]).
Future<Playlist?> createPlaylistWithName(
  BuildContext context,
  WidgetRef ref, {
  ScaffoldMessengerState? messenger,
  void Function(String message)? onMessage,
}) async {
  final l10n = context.l10n;
  final say = messenger ?? ScaffoldMessenger.maybeOf(context);
  final notifier = ref.read(playlistsProvider.notifier);
  final initial = await guardPlaylist(say, l10n, () async {
    await ref.read(playlistsProvider.future);
    return notifier.nextDefaultName(l10n.playlistDefaultPrefix);
  }, onMessage: onMessage);
  if (initial == null || !context.mounted) return null;
  final name = await showPlaylistNameSheet(
    context,
    title: l10n.playlistNewTitle,
    confirmLabel: l10n.playlistCreate,
    initial: initial,
  );
  if (name == null) return null;
  return guardPlaylist(
    say,
    l10n,
    () => notifier.create(name),
    onMessage: onMessage,
  );
}

/// Opens a sheet of the person's playlists to add the passage [from]..[to]
/// (Hafs numbering, may cross surahs) to. A tap on a playlist adds it at once
/// and says so, with a way to undo; «قائمة جديدة» asks for a name first and
/// then adds, so a new list and its first passage take two taps.
///
/// The confirmation is a snack bar by default. Over a sheet that would hide
/// it (the full player), give [confirmInSheet]: the sheet then turns into the
/// confirmation, with the same undo, and closes by itself.
///
/// The same passage may be added twice; it is a list of what to hear, not a
/// set.
Future<void> showAddToPlaylistSheet(
  BuildContext context, {
  required AyahRef from,
  required AyahRef to,
  bool confirmInSheet = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  return AppSheet.show<void>(
    context: context,
    expandable: false,
    builder: (_) => _AddSheet(
      from: from,
      to: to,
      messenger: messenger,
      confirmInSheet: confirmInSheet,
    ),
  );
}

/// What the sheet shows instead of the lists, once it has something to say.
typedef _Said = ({String message, String? undoLabel, VoidCallback? undo});

class _AddSheet extends ConsumerStatefulWidget {
  const _AddSheet({
    required this.from,
    required this.to,
    required this.messenger,
    required this.confirmInSheet,
  });

  final AyahRef from;
  final AyahRef to;
  final ScaffoldMessengerState? messenger;
  final bool confirmInSheet;

  @override
  ConsumerState<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends ConsumerState<_AddSheet> {
  /// How long the in-sheet confirmation stays before the sheet closes.
  static const Duration _stay = Duration(seconds: 4);

  _Said? _said;
  Timer? _close;

  @override
  void dispose() {
    _close?.cancel();
    super.dispose();
  }

  void _say(String message, {String? undoLabel, VoidCallback? undo}) {
    if (widget.confirmInSheet) {
      setState(
        () => _said = (message: message, undoLabel: undoLabel, undo: undo),
      );
      _close?.cancel();
      _close = Timer(_stay, () {
        if (mounted) Navigator.of(context).maybePop();
      });
      return;
    }
    Navigator.of(context).pop();
    widget.messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        AppSnackBar(
          message,
          action: undoLabel == null
              ? null
              : SnackBarAction(label: undoLabel, onPressed: undo!),
        ),
      );
  }

  Future<void> _add(Playlist playlist) async {
    final l10n = context.l10n;
    final notifier = ref.read(playlistsProvider.notifier);
    final messenger = widget.messenger;
    final entry = await guardPlaylist(
      messenger,
      l10n,
      () => notifier.addEntry(playlist.id, from: widget.from, to: widget.to),
      onMessage: (message) {
        if (mounted) _say(message);
      },
    );
    if (entry == null || !mounted) return;
    _say(
      l10n.playlistAdded(playlist.name),
      undoLabel: l10n.undo,
      undo: () => unawaited(
        guardPlaylist(
          messenger,
          l10n,
          () => notifier.removeEntry(playlist.id, entry.id),
        ),
      ),
    );
  }

  Future<void> _addToNew() async {
    final made = await createPlaylistWithName(
      context,
      ref,
      messenger: widget.messenger,
      onMessage: (message) {
        if (mounted) _say(message);
      },
    );
    if (made == null || !mounted) return;
    await _add(made);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final said = _said;
    final padding = const EdgeInsetsDirectional.fromSTEB(
      AppTokens.gutterCompact,
      0,
      AppTokens.gutterCompact,
      AppTokens.spaceLarge,
    );
    if (said != null) {
      return Padding(
        padding: padding,
        child: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              const AppIconBadge(
                Icons.check_rounded,
                size: AppIconBadgeSize.small,
              ),
              const SizedBox(width: AppTokens.spaceMedium),
              Expanded(
                child: Text(said.message, style: theme.textTheme.titleMedium),
              ),
              if (said.undoLabel != null)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, AppTokens.minTarget),
                  ),
                  onPressed: () {
                    said.undo!();
                    Navigator.of(context).maybePop();
                  },
                  child: Text(said.undoLabel!),
                ),
            ],
          ),
        ),
      );
    }
    final words = PlaylistWords.watch(context, ref);
    final playlists = ref.watch(playlistsByRecentProvider);
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.playlistAddTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          _Row(
            key: const ValueKey('playlist-add-new'),
            icon: Icons.add_rounded,
            title: l10n.playlistNew,
            emphasized: true,
            onTap: _addToNew,
          ),
          for (final playlist in playlists)
            _Row(
              key: ValueKey(playlist.id),
              icon: Icons.queue_music_rounded,
              title: playlist.name,
              subtitle: words.passages(playlist),
              onTap: () => _add(playlist),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.emphasized = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool emphasized;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: subtitle == null ? title : '$title, $subtitle',
    excludeSemantics: true,
    onTap: onTap,
    child: ListTile(
      minTileHeight: AppTokens.minTarget + AppTokens.spaceMedium,
      leading: AppIconBadge(
        icon,
        size: AppIconBadgeSize.small,
        emphasized: emphasized,
      ),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      onTap: onTap,
    ),
  );
}
