import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_progress_ring.dart';
import '../../settings/application/digits_provider.dart';
import '../application/downloads_providers.dart';
import '../application/playlist_index_provider.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_storage_providers.dart';
import '../data/reciters_catalogue.dart';
import '../domain/audio_download.dart';
import 'add_to_playlist_sheet.dart';
import 'download_words.dart';
import 'playlist_playing.dart';
import 'playlist_words.dart';
import 'recitation_storage_format.dart';
import 'recitation_storage_summary.dart';
import 'saved_group.dart';

/// What can be done with a download.
enum _Action { addToPlaylist, pause, resume, delete }

/// The page the downloads are picked on (`pickedProvider`).
const String downloadsPick = 'downloads';

/// A download that is not all on the phone yet, as one row: a ring for how far
/// it has come, which pauses it or goes on with it at a tap.
class ComingDownloadRow extends ConsumerWidget {
  /// Creates the row of [entry].
  const ComingDownloadRow({
    super.key,
    required this.entry,
    required this.status,
    required this.progress,
  });

  /// The download.
  final DownloadEntry entry;

  /// Where it stands.
  final DownloadStatus status;

  /// How far it has come.
  final DownloadProgress? progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final name = downloadName(PlaylistWords.watch(context, ref), (
      from: entry.from,
      to: entry.to,
    ));
    final fraction = progress?.fraction ?? 0;
    final percent = digits('${(fraction * 100).floor()}');
    final line = switch (status) {
      DownloadStatus.saved => l10n.dlSaved,
      DownloadStatus.downloading => l10n.dlStatusDownloading(
        digits('${progress?.surahAt ?? 1}'),
        digits('${progress?.surahs ?? 1}'),
        percent,
      ),
      DownloadStatus.waiting => l10n.dlStatusWaiting(percent),
      DownloadStatus.paused => l10n.dlStatusPaused(percent),
      DownloadStatus.failed => l10n.dlStatusFailed(percent),
      DownloadStatus.noSpace => l10n.dlStatusNoSpace(percent),
    };
    final going =
        status == DownloadStatus.downloading ||
        status == DownloadStatus.waiting;
    return SavedRow(
      pick: rowPick(ref, downloadsPick, entry.id),
      title: name,
      detail: '${reciterNameOf(context, entry.reciterId)}\n$line',
      footer: _playlistsLine(ref, entry),
      onTap: () => _play(ref, entry),
      leading: IconButton(
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(
          minWidth: AppTokens.minTarget,
          minHeight: AppTokens.minTarget,
        ),
        tooltip: going ? l10n.dlPauseName(name) : l10n.dlResumeName(name),
        onPressed: () => _run(
          context,
          ref,
          entry,
          going ? _Action.pause : _Action.resume,
          name,
        ),
        icon: AppProgressRing(
          value: fraction,
          child: Icon(going ? Icons.pause_rounded : Icons.download_rounded),
        ),
      ),
      trailing: _DownloadMenu(entry: entry, status: status, name: name),
    );
  }
}

/// A download that is all on the phone, as one row: a tap plays it.
class SavedDownloadRow extends ConsumerWidget {
  /// Creates the row of [entry]; [inPlaylist] when it stands under the name of
  /// a playlist, and so says its reciter and not where else it is.
  const SavedDownloadRow({
    super.key,
    required this.entry,
    this.inPlaylist = false,
  });

  /// The download.
  final DownloadEntry entry;

  /// Whether the rows around it are a playlist's, not a reciter's.
  final bool inPlaylist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final name = downloadName(PlaylistWords.watch(context, ref), (
      from: entry.from,
      to: entry.to,
    ));
    final keptBytes = downloadedBytes(ref, [entry]) ?? 0;
    return SavedRow(
      pick: rowPick(ref, downloadsPick, entry.id),
      title: name,
      detail: [
        if (inPlaylist) reciterNameOf(context, entry.reciterId),
        if (keptBytes > 0) formatStorageSize(l10n, keptBytes, digits),
        formatStorageAgo(
          l10n,
          entry.createdAt,
          ref.watch(clockProvider)(),
          digits,
        ),
      ].join(' · '),
      footer: inPlaylist ? null : _playlistsLine(ref, entry),
      onTap: () => _play(ref, entry),
      trailing: _DownloadMenu(
        entry: entry,
        status: DownloadStatus.saved,
        name: name,
      ),
    );
  }
}

class _DownloadMenu extends ConsumerWidget {
  const _DownloadMenu({
    required this.entry,
    required this.status,
    required this.name,
  });

  final DownloadEntry entry;
  final DownloadStatus status;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final stopped =
        status == DownloadStatus.failed || status == DownloadStatus.noSpace;
    return PopupMenuButton<_Action>(
      tooltip: l10n.playlistMore(name),
      onSelected: (action) => _run(context, ref, entry, action, name),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _Action.addToPlaylist,
          child: Text(l10n.listenSpanAddToPlaylist),
        ),
        if (status == DownloadStatus.downloading ||
            status == DownloadStatus.waiting)
          PopupMenuItem(value: _Action.pause, child: Text(l10n.dlPause)),
        if (status == DownloadStatus.paused || stopped)
          PopupMenuItem(
            value: _Action.resume,
            child: Text(stopped ? l10n.dlRetry : l10n.dlResume),
          ),
        PopupMenuItem(value: _Action.delete, child: Text(l10n.dlDelete)),
      ],
    );
  }
}

/// The playlists [entry] is in, or null when it is in none.
Widget? _playlistsLine(WidgetRef ref, DownloadEntry entry) =>
    ref.watch(
      playlistIndexProvider.select(
        (index) =>
            index.holding(entry.reciterId, entry.from, entry.to).isNotEmpty,
      ),
    )
    ? InPlaylists(reciterId: entry.reciterId, from: entry.from, to: entry.to)
    : null;

/// What [entries] keep together, a surah two of them hold counted once: known
/// for reciters with a recording for each surah, tens of megabytes each. Null
/// when any of them is in files of ayahs.
int? downloadedBytes(WidgetRef ref, Iterable<DownloadEntry> entries) {
  final surahs = <(String, int)>{};
  for (final entry in entries) {
    if (entry.ayahClips ||
        !(RecitersCatalogue.byId(entry.reciterId)?.isSurahRecording ?? false)) {
      return null;
    }
    for (var s = entry.from.surah; s <= entry.to.surah; s++) {
      surahs.add((entry.reciterId, s));
    }
  }
  var bytes = 0;
  for (final id in {for (final (reciter, _) in surahs) reciter}) {
    final kept = ref.watch(reciterSurahsProvider(id)).value;
    if (kept == null) return null;
    for (final surah in kept) {
      if (surahs.contains((id, surah.surah))) bytes += surah.bytes;
    }
  }
  return bytes;
}

void _play(WidgetRef ref, DownloadEntry entry) => unawaited(
  ref
      .read(recitationControllerProvider.notifier)
      .playSpan(from: entry.from, to: entry.to, reciterId: entry.reciterId),
);

Future<void> _run(
  BuildContext context,
  WidgetRef ref,
  DownloadEntry entry,
  _Action action,
  String name,
) async {
  final l10n = context.l10n;
  final notifier = ref.read(downloadsProvider.notifier);
  switch (action) {
    case _Action.addToPlaylist:
      await showAddToPlaylistSheet(
        context,
        from: entry.from,
        to: entry.to,
        reciterId: entry.reciterId,
      );
    case _Action.pause:
      await notifier.pause(entry.id);
    case _Action.resume:
      await notifier.resume(entry.id);
    case _Action.delete:
      final sure = await AppConfirmSheet.show(
        context: context,
        title: l10n.dlDeleteTitle(name),
        message: l10n.dlDeleteMessage,
        confirmLabel: l10n.dlDelete,
        cancelLabel: l10n.dlCancel,
        icon: Icons.delete_outline_rounded,
        destructive: true,
      );
      if (sure) await notifier.remove(entry.id);
  }
}
