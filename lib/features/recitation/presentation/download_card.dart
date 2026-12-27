import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_tile_card.dart';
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
import 'recitation_reciter_storage_sheet.dart';
import 'recitation_storage_format.dart';

/// What can be done with a download.
enum _Action { addToPlaylist, pause, resume, delete }

/// A download that is not all on the phone yet: how far it has come, and its
/// pause or go on.
class DownloadCard extends ConsumerWidget {
  /// Creates the card of [entry].
  const DownloadCard({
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
    final theme = Theme.of(context);
    final words = PlaylistWords.watch(context, ref);
    final digits = ref.watch(displayDigitsFormatterProvider);
    final name = downloadName(words, (from: entry.from, to: entry.to));
    final percent = digits('${((progress?.fraction ?? 0) * 100).floor()}');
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
    final stopped =
        status == DownloadStatus.failed || status == DownloadStatus.noSpace;
    final keptBytes = _keptBytes(ref, entry);
    final when = formatStorageAgo(
      l10n,
      entry.createdAt,
      ref.watch(clockProvider)(),
      digits,
    );
    void play() => _play(ref, entry);
    return Semantics(
      container: true,
      child: AppCard(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppTokens.cardPadding,
          vertical: AppTokens.spaceMedium,
        ),
        onTap: play,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton.filledTonal(
                  tooltip: l10n.dlPlayName(name),
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(AppTokens.minTarget),
                  ),
                  onPressed: play,
                  icon: const Icon(Icons.play_arrow_rounded),
                ),
                const SizedBox(width: AppTokens.spaceMedium),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: theme.textTheme.titleMedium),
                      Text(
                        '${reciterNameOf(context, entry.reciterId)} · $when',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _DownloadMenu(entry: entry, status: status, name: name),
              ],
            ),
            InPlaylists(
              reciterId: entry.reciterId,
              from: entry.from,
              to: entry.to,
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            LinearProgressIndicator(
              value: progress?.fraction ?? 0,
              semanticsLabel: name,
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            Row(
              children: [
                Expanded(
                  child: Text(
                    keptBytes == null || keptBytes == 0
                        ? line
                        : '$line · ${formatStorageSize(l10n, keptBytes, digits)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                // Stopping is one tap, not behind the menu.
                if (status == DownloadStatus.downloading ||
                    status == DownloadStatus.waiting)
                  IconButton(
                    tooltip: l10n.dlPauseName(name),
                    onPressed: () =>
                        _run(context, ref, entry, _Action.pause, name),
                    icon: const Icon(Icons.pause_rounded),
                  )
                else if (status == DownloadStatus.paused || stopped)
                  IconButton(
                    tooltip: l10n.dlResumeName(name),
                    onPressed: () =>
                        _run(context, ref, entry, _Action.resume, name),
                    icon: const Icon(Icons.download_rounded),
                  ),
              ],
            ),
          ],
        ),
      ),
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
    final keptBytes = _keptBytes(ref, entry) ?? 0;
    final held =
        !inPlaylist &&
        ref.watch(
          playlistIndexProvider.select(
            (index) =>
                index.holding(entry.reciterId, entry.from, entry.to).isNotEmpty,
          ),
        );
    return AppTileCard(
      icon: Icons.play_arrow_rounded,
      title: name,
      subtitle: [
        if (inPlaylist) reciterNameOf(context, entry.reciterId),
        if (keptBytes > 0) formatStorageSize(l10n, keptBytes, digits),
        formatStorageAgo(
          l10n,
          entry.createdAt,
          ref.watch(clockProvider)(),
          digits,
        ),
      ].join(' · '),
      footer: held
          ? InPlaylists(
              reciterId: entry.reciterId,
              from: entry.from,
              to: entry.to,
            )
          : null,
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

/// What [entry] keeps, for a reciter with a recording for each surah: tens of
/// megabytes each. Null for one with a file for each ayah.
int? _keptBytes(WidgetRef ref, DownloadEntry entry) =>
    !entry.ayahClips &&
        (RecitersCatalogue.byId(entry.reciterId)?.isSurahRecording ?? false)
    ? ref
          .watch(reciterSurahsProvider(entry.reciterId))
          .value
          ?.where(
            (s) => s.surah >= entry.from.surah && s.surah <= entry.to.surah,
          )
          .fold<int>(0, (sum, s) => sum + s.bytes)
    : null;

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
