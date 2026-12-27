import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/empty_state.dart';
import '../../settings/application/digits_provider.dart';
import '../application/downloads_providers.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_storage_providers.dart';
import '../data/reciters_catalogue.dart';
import '../domain/audio_download.dart';
import 'add_to_playlist_sheet.dart';
import 'download_words.dart';
import 'new_download_sheet.dart';
import 'playlist_playing.dart';
import 'playlist_words.dart';
import 'recitation_reciter_storage_sheet.dart';
import 'recitation_storage_format.dart';

/// What the person downloaded, newest first: each plays at one tap, goes into
/// playlists, pauses, resumes and can be deleted. New downloads start here.
class DownloadsPage extends ConsumerWidget {
  /// Creates the page.
  const DownloadsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(downloadsProvider);
    final state = async.value;
    final padding = pagePadding(context);
    final entries = state?.entries ?? const <DownloadEntry>[];
    return AppPageScaffold(
      title: l10n.dlTitle,
      loading: async.isLoading && state == null,
      body: ContentContainer(
        child: ListView(
          padding: padding,
          children: [
            FilledButton.icon(
              key: const ValueKey('dl-new'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(AppTokens.playButton),
              ),
              onPressed: () => showNewDownloadSheet(context),
              icon: const Icon(Icons.download_rounded),
              label: Text(l10n.dlNew),
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            Text(
              l10n.dlBackgroundNote,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMedium),
            if (state != null && entries.isEmpty)
              SizedBox(
                height: AppTokens.emptyStateHeight,
                child: EmptyState(
                  icon: Icons.download_for_offline_outlined,
                  title: l10n.dlEmptyTitle,
                  message: l10n.dlEmptyMessage,
                ),
              ),
            for (final entry in entries) ...[
              _DownloadCard(
                key: ValueKey(entry.id),
                entry: entry,
                status: state!.statusOf(entry),
                progress: state.progress[entry.id],
              ),
              const SizedBox(height: AppTokens.spaceSmall),
            ],
          ],
        ),
      ),
    );
  }
}

enum _Action { addToPlaylist, pause, resume, delete }

class _DownloadCard extends ConsumerWidget {
  const _DownloadCard({
    super.key,
    required this.entry,
    required this.status,
    required this.progress,
  });

  final DownloadEntry entry;
  final DownloadStatus status;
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
    // A surah's recording is tens of megabytes: what the entry keeps is said.
    final keptBytes =
        (RecitersCatalogue.byId(entry.reciterId)?.isSurahRecording ?? false)
        ? ref
              .watch(reciterSurahsProvider(entry.reciterId))
              .value
              ?.where(
                (s) => s.surah >= entry.from.surah && s.surah <= entry.to.surah,
              )
              .fold<int>(0, (sum, s) => sum + s.bytes)
        : null;
    final when = formatStorageAgo(
      l10n,
      entry.createdAt,
      ref.watch(clockProvider)(),
      digits,
    );
    void play() => unawaited(
      ref
          .read(recitationControllerProvider.notifier)
          .playSpan(from: entry.from, to: entry.to, reciterId: entry.reciterId),
    );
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
                PopupMenuButton<_Action>(
                  tooltip: l10n.playlistMore(name),
                  onSelected: (action) => _run(context, ref, action, name),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: _Action.addToPlaylist,
                      child: Text(l10n.listenSpanAddToPlaylist),
                    ),
                    if (status == DownloadStatus.downloading ||
                        status == DownloadStatus.waiting)
                      PopupMenuItem(
                        value: _Action.pause,
                        child: Text(l10n.dlPause),
                      ),
                    if (status == DownloadStatus.paused || stopped)
                      PopupMenuItem(
                        value: _Action.resume,
                        child: Text(stopped ? l10n.dlRetry : l10n.dlResume),
                      ),
                    PopupMenuItem(
                      value: _Action.delete,
                      child: Text(l10n.dlDelete),
                    ),
                  ],
                ),
              ],
            ),
            // More than a surah is not «in» a playlist that has a part of it.
            if (entry.from.surah == entry.to.surah)
              InPlaylists(
                reciterId: entry.reciterId,
                from: entry.from,
                to: entry.to,
              ),
            const SizedBox(height: AppTokens.spaceSmall),
            if (status != DownloadStatus.saved) ...[
              LinearProgressIndicator(
                value: progress?.fraction ?? 0,
                semanticsLabel: name,
              ),
              const SizedBox(height: AppTokens.spaceSmall),
            ],
            Row(
              children: [
                if (status == DownloadStatus.saved) ...[
                  Icon(
                    Icons.offline_pin_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppTokens.spaceSmall),
                ],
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
                    onPressed: () => _run(context, ref, _Action.pause, name),
                    icon: const Icon(Icons.pause_rounded),
                  )
                else if (status == DownloadStatus.paused || stopped)
                  IconButton(
                    tooltip: l10n.dlResumeName(name),
                    onPressed: () => _run(context, ref, _Action.resume, name),
                    icon: const Icon(Icons.download_rounded),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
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
}
