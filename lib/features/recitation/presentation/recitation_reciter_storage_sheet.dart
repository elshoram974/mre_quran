import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_tag.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/downloads_providers.dart';
import '../application/playlist_index_provider.dart';
import '../application/recitation_storage_providers.dart';
import '../data/ayah_audio_store.dart';
import '../data/reciters_catalogue.dart';
import '../domain/ayah_clip.dart';
import 'add_to_playlist_sheet.dart';
import 'playlist_playing.dart';
import 'recitation_storage_format.dart';

/// The name of the reciter with [id], or the id for one no longer listed.
String reciterNameOf(BuildContext context, String id) =>
    RecitersCatalogue.byId(id)?.name(context.l10n.localeName) ?? id;

/// One reciter's saved audio: their name, ayahs, size and last use. A tap
/// opens the sheet of their surahs.
class ReciterStorageTile extends ConsumerWidget {
  /// Creates the tile.
  const ReciterStorageTile({
    super.key,
    required this.reciter,
    required this.playing,
  });

  /// What is saved for the reciter.
  final ReciterStorage reciter;

  /// Whether the player uses this reciter now.
  final bool playing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final now = ref.watch(clockProvider)();
    final stored = reciter.stored;
    final wholeSurahs = _onlyRecordings(ref, reciter.reciterId);
    final count = digits('${stored.files}');
    final subtitle = [
      '${wholeSurahs ? l10n.recStorageRecordings(stored.files, count) : l10n.ayahCount(stored.files, count)} · '
          '${formatStorageSize(l10n, stored.bytes, digits)}',
      l10n.recStorageLastUsed(
        formatStorageAgo(l10n, stored.lastUsed, now, digits),
      ),
    ].join('\n');
    return AppTileCard(
      icon: Icons.record_voice_over_outlined,
      title: reciterNameOf(context, reciter.reciterId),
      subtitle: subtitle,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (playing) ...[
            // Wraps under large text rather than run off the card.
            Flexible(
              child: AppTag(l10n.recStorageNowPlaying, icon: Icons.graphic_eq),
            ),
            const SizedBox(width: AppTokens.spaceSmall),
          ],
          const Icon(Icons.expand_less),
        ],
      ),
      onTap: () => AppSheet.showFilling<void>(
        context: context,
        builder: (_, scroll) =>
            ReciterStorageSheet(reciterId: reciter.reciterId, scroll: scroll),
      ),
    );
  }
}

/// The surahs one reciter has saved, each deletable, and the delete of the
/// whole reciter. The basmala goes only with the whole reciter.
class ReciterStorageSheet extends ConsumerWidget {
  /// Creates the sheet body.
  const ReciterStorageSheet({
    super.key,
    required this.reciterId,
    required this.scroll,
  });

  /// The reciter.
  final String reciterId;

  /// The sheet's scroll controller, for the list.
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final surahs = ref.watch(reciterSurahsProvider(reciterId));
    final playing = ref.watch(playingReciterIdsProvider).contains(reciterId);
    final digits = ref.watch(displayDigitsFormatterProvider);
    final metadata = ref.watch(quranMetadataProvider).value;
    final now = ref.watch(clockProvider)();
    final list = surahs.value;
    final files = ref.watch(savedFilesProvider(reciterId)).value;
    final surahRecordings =
        RecitersCatalogue.byId(reciterId)?.isSurahRecording ?? false;
    // Everything was deleted from here: nothing is left to show.
    if (list != null && list.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Only while this sheet is the top one, so a closing sheet never
        // pops the page under it.
        if (context.mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          Navigator.of(context).pop();
        }
      });
    }
    final playlists = ref.watch(featuresProvider).has(AppFeature.playlists);
    final index = ref.watch(playlistIndexProvider);
    final totalBytes = (list ?? const <StoredSurah>[]).fold<int>(
      0,
      (sum, surah) => sum + surah.bytes,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetDragArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppTokens.gutterCompact,
              AppTokens.spaceTiny,
              AppTokens.gutterCompact,
              AppTokens.spaceSmall,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSheetTitle(
                  reciterNameOf(context, reciterId),
                  icon: Icons.record_voice_over_outlined,
                ),
                const SizedBox(height: AppTokens.spaceTiny),
                Wrap(
                  spacing: AppTokens.spaceSmall,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${l10n.recStorageReciterSheetHint} · '
                      '${formatStorageSize(l10n, totalBytes, digits)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (playing)
                      AppTag(l10n.recStorageNowPlaying, icon: Icons.graphic_eq),
                  ],
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: list == null
              ? Center(
                  child: surahs.hasError
                      ? Text(l10n.recStorageError)
                      : const SizedBox.shrink(),
                )
              : ListView.builder(
                  controller: scroll,
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppTokens.gutterCompact,
                  ),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final surah = list[i];
                    final number = surah.surah;
                    final isBasmala = number == AyahClip.basmalaSurah;
                    final info = isBasmala || metadata == null
                        ? null
                        : metadata.surahs[number - 1];
                    final name = isBasmala
                        ? l10n.basmalaName
                        : info?.nameIn(l10n.localeName) ?? digits('$number');
                    final whole =
                        surahRecordings &&
                        (files?.contains((
                              number,
                              AyahClip.surahRecordingAyah,
                            )) ??
                            false);
                    final saved = whole
                        ? l10n.recStorageSurahWhole
                        : isBasmala || info == null
                        ? l10n.ayahCount(surah.files, digits('${surah.files}'))
                        : l10n.recStorageSurahSaved(
                            digits('${surah.files}'),
                            digits('${info.ayahCount}'),
                          );
                    return Padding(
                      key: ValueKey(number),
                      padding: const EdgeInsetsDirectional.only(
                        bottom: AppTokens.spaceSmall,
                      ),
                      child: AppTileCard(
                        title: name,
                        subtitle: [
                          '$saved · '
                              '${formatStorageSize(l10n, surah.bytes, digits)}',
                          l10n.recStorageLastUsed(
                            formatStorageAgo(l10n, surah.lastUsed, now, digits),
                          ),
                          if (isBasmala) l10n.recStorageBasmalaNote,
                        ].join('\n'),
                        footer:
                            isBasmala ||
                                !playlists ||
                                !index.holdsSurah(reciterId, number)
                            ? null
                            : InPlaylists.surah(
                                reciterId: reciterId,
                                surah: number,
                              ),
                        trailing: isBasmala
                            ? null
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (playlists && info != null)
                                    IconButton(
                                      tooltip: l10n.listenSpanAddToPlaylist,
                                      constraints: _target,
                                      icon: const Icon(
                                        Icons.playlist_add_rounded,
                                      ),
                                      onPressed: () => showAddToPlaylistSheet(
                                        context,
                                        from: AyahRef(number, 1),
                                        to: AyahRef(number, info.ayahCount),
                                        reciterId: reciterId,
                                      ),
                                    ),
                                  IconButton(
                                    tooltip: l10n.recStorageDeleteSurahTooltip(
                                      name,
                                    ),
                                    color: theme.colorScheme.error,
                                    constraints: _target,
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _deleteSurah(
                                      context,
                                      ref,
                                      number,
                                      name,
                                      surah.bytes,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTokens.gutterCompact,
            AppTokens.spaceSmall,
            AppTokens.gutterCompact,
            AppTokens.sheetEndPadding,
          ),
          child: OutlinedButton.icon(
            key: const ValueKey('recStorageDeleteReciter'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              side: BorderSide(color: theme.colorScheme.error),
              minimumSize: const Size.fromHeight(AppTokens.minTarget),
            ),
            icon: const Icon(Icons.delete_outline),
            label: Text(l10n.recStorageDeleteReciter),
            onPressed: list == null
                ? null
                : () => _deleteReciter(context, ref, totalBytes),
          ),
        ),
      ],
    );
  }

  Future<void> _deleteSurah(
    BuildContext context,
    WidgetRef ref,
    int surah,
    String name,
    int bytes,
  ) async {
    final l10n = context.l10n;
    final digits = ref.read(displayDigitsFormatterProvider);
    final confirmed = await AppConfirmSheet.show(
      context: context,
      title: l10n.recStorageDeleteSurahTitle(name),
      message: l10n.recStorageDeleteSurahMessage(
        formatStorageSize(l10n, bytes, digits),
      ),
      confirmLabel: l10n.recStorageDeleteConfirm,
      cancelLabel: l10n.recStorageCancel,
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await _run(
      context,
      () => ref
          .read(recitationStorageActionsProvider)
          .deleteSurah(reciterId, surah),
    );
  }

  Future<void> _deleteReciter(
    BuildContext context,
    WidgetRef ref,
    int bytes,
  ) async {
    final l10n = context.l10n;
    final digits = ref.read(displayDigitsFormatterProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final confirmed = await AppConfirmSheet.show(
      context: context,
      title: l10n.recStorageDeleteReciterTitle(
        reciterNameOf(context, reciterId),
      ),
      message: l10n.recStorageDeleteReciterMessage(
        formatStorageSize(l10n, bytes, digits),
      ),
      confirmLabel: l10n.recStorageDeleteConfirm,
      cancelLabel: l10n.recStorageCancel,
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!confirmed) return;
    try {
      await ref.read(recitationStorageActionsProvider).deleteReciter(reciterId);
      messenger?.showSnackBar(
        AppSnackBar(
          l10n.recStorageDeleted(formatStorageSize(l10n, bytes, digits)),
        ),
      );
    } on Object {
      messenger?.showSnackBar(AppSnackBar(l10n.recStorageDeleteFailed));
    }
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final failed = context.l10n.recStorageDeleteFailed;
    try {
      await action();
    } on Object {
      messenger?.showSnackBar(AppSnackBar(failed));
    }
  }
}

const _target = BoxConstraints(
  minWidth: AppTokens.minTarget,
  minHeight: AppTokens.minTarget,
);

/// Whether everything kept of [reciterId] is recordings of whole surahs: one
/// who also has a file for each ayah may have either (D-258).
bool _onlyRecordings(WidgetRef ref, String reciterId) =>
    (RecitersCatalogue.byId(reciterId)?.isSurahRecording ?? false) &&
    (ref
            .watch(savedFilesProvider(reciterId))
            .value
            ?.every((f) => f.$2 == AyahClip.surahRecordingAyah) ??
        true);
