import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../application/playlist_index_provider.dart';
import '../application/playlists_providers.dart';
import '../application/recitation_providers.dart';
import '../domain/playlist.dart';
import 'playlist_actions.dart';
import 'playlist_name_sheet.dart';
import 'playlist_reciter.dart';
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
/// (Hafs numbering, may cross surahs) to, said by [reciterId] (the current
/// reciter when null; the sheet has a chip to change it).
///
/// A tap on a playlist adds it and ticks it; a tap on a ticked one takes
/// away what this sheet added to it. The sheet stays open, so several lists
/// can be ticked in a row, until «تم». «قائمة جديدة» asks for a name first
/// and then adds, so a new list and its first passage take two taps.
///
/// The same passage may be added twice; it is a list of what to hear, not a
/// set. A playlist that holds it already says so. [except] is a playlist left
/// out: the one a passage is copied from.
Future<void> showAddToPlaylistSheet(
  BuildContext context, {
  required AyahRef from,
  required AyahRef to,
  String? reciterId,
  String? except,
}) => showAddRunsToPlaylistSheet(
  context,
  runs: [(from: from, to: to, reciterId: reciterId)],
  except: except,
);

/// A run to add, in the voice of [reciterId]; null for the one being heard.
typedef PlaylistRun = ({AyahRef from, AyahRef to, String? reciterId});

/// Like [showAddToPlaylistSheet], for several runs at once (one entry each,
/// in the order given): what was picked on a page. Runs of one voice may be
/// given another in the sheet; runs of several keep their own.
Future<void> showAddRunsToPlaylistSheet(
  BuildContext context, {
  required List<PlaylistRun> runs,
  String? except,
}) => AppSheet.show<void>(
  context: context,
  builder: (_) => _AddSheet(runs: runs, except: except),
);

class _AddSheet extends ConsumerStatefulWidget {
  const _AddSheet({required this.runs, required this.except});

  final List<PlaylistRun> runs;
  final String? except;

  @override
  ConsumerState<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends ConsumerState<_AddSheet> {
  /// The entries this sheet added, by playlist.
  final Map<String, List<String>> _added = {};

  /// Playlists with a change under way, so a second tap waits.
  final Set<String> _busy = {};

  String? _error;
  late String _reciterId =
      widget.runs.first.reciterId ?? ref.read(currentReciterProvider).id;

  /// Whether the runs are of several voices, which each then keeps.
  late final bool _mixed =
      {for (final run in widget.runs) run.reciterId}.length > 1;

  String _voiceOf(PlaylistRun run) =>
      _mixed ? run.reciterId ?? _reciterId : _reciterId;

  void _fail(String message) {
    if (mounted) setState(() => _error = message);
  }

  Future<void> _toggle(Playlist playlist) async {
    if (!_busy.add(playlist.id)) return;
    final l10n = context.l10n;
    final notifier = ref.read(playlistsProvider.notifier);
    setState(() => _error = null);
    try {
      final held = _added[playlist.id];
      if (held == null) {
        final entries = await guardPlaylist(
          null,
          l10n,
          () => notifier.addEntries(playlist.id, [
            for (final run in widget.runs)
              (from: run.from, to: run.to, reciterId: _voiceOf(run)),
          ]),
          onMessage: _fail,
        );
        if (entries != null && mounted) {
          setState(() => _added[playlist.id] = [for (final e in entries) e.id]);
        }
      } else {
        final done = await guardPlaylist(null, l10n, () async {
          for (final id in held) {
            await notifier.removeEntry(playlist.id, id);
          }
          return true;
        }, onMessage: _fail);
        if (done != null && mounted) {
          setState(() => _added.remove(playlist.id));
        }
      }
    } finally {
      _busy.remove(playlist.id);
    }
  }

  Future<void> _addToNew() async {
    final made = await createPlaylistWithName(context, ref, onMessage: _fail);
    if (made == null || !mounted) return;
    await _toggle(made);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final words = PlaylistWords.watch(context, ref);
    final playlists = ref
        .watch(playlistsByRecentProvider)
        .where((p) => p.id != widget.except);
    final index = ref.watch(playlistIndexProvider);
    // What this sheet added is ticked; what was there before is said.
    bool holds(Playlist playlist) =>
        !_added.containsKey(playlist.id) &&
        widget.runs.every(
          (run) => index.holdsAll(playlist, _voiceOf(run), run.from, run.to),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSheetTitle(
            l10n.playlistAddTitle,
            icon: Icons.playlist_add_rounded,
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          if (!_mixed) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: PlaylistReciterChip(
                reciterId: _reciterId,
                onChanged: (id) => setState(() => _reciterId = id),
              ),
            ),
            const SizedBox(height: AppTokens.spaceSmall),
          ],
          if (_error != null) ...[
            AppNotice(_error!, error: true),
            const SizedBox(height: AppTokens.spaceSmall),
          ],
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
              subtitle: holds(playlist)
                  ? '${words.passages(playlist)} · ${l10n.playlistHolds}'
                  : words.passages(playlist),
              checked: _added.containsKey(playlist.id),
              onTap: () => _toggle(playlist),
            ),
          const SizedBox(height: AppTokens.spaceMedium),
          FilledButton(
            key: const ValueKey('playlist-add-done'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppTokens.playButton),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.done),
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
    this.checked,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool emphasized;

  /// Whether the row is ticked; null for a row that cannot be ticked.
  final bool? checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    checked: checked,
    label: subtitle == null ? title : '$title, $subtitle',
    excludeSemantics: true,
    onTap: onTap,
    child: ListTile(
      minTileHeight: AppTokens.minTarget + AppTokens.spaceMedium,
      leading: AppIconBadge(
        icon,
        size: AppIconBadgeSize.small,
        emphasized: emphasized || checked == true,
      ),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: checked == null
          ? null
          : Icon(
              checked! ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: checked! ? Theme.of(context).colorScheme.primary : null,
            ),
      onTap: onTap,
    ),
  );
}
