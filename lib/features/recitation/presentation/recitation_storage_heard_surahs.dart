import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_storage_providers.dart';
import '../domain/kept_parts.dart';
import 'add_to_playlist_sheet.dart';
import 'recitation_reciter_storage_sheet.dart';

enum _Action { addToPlaylist, delete }

/// Each surah of which something heard is on the phone, with the times of the
/// parts kept. A tap recites them; the hint button names their ayahs, and the
/// menu adds them to a playlist or deletes them.
class RecitationStorageHeardSurahs extends ConsumerWidget {
  /// Creates the list.
  const RecitationStorageHeardSurahs({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final surahs = ref.watch(heardSurahsProvider).value ?? const [];
    final metadata = ref.watch(quranMetadataProvider).value;
    final playing = ref.watch(playingReciterIdsProvider);
    final playlists = ref.watch(featuresProvider).has(AppFeature.playlists);
    // The player keeps hold of what it plays, so that cannot be deleted.
    String time(Duration at) {
      final seconds = '${at.inSeconds % 60}'.padLeft(2, '0');
      return digits('${at.inMinutes}:$seconds');
    }

    String ayahs(KeptPart part) => switch ((part.first, part.last)) {
      (final first?, final last?) when first != last => l10n.recHeardAyahs(
        digits('$first'),
        digits('$last'),
      ),
      (final first?, _) => l10n.recHeardOneAyah(digits('$first')),
      _ => l10n.recHeardWithin(digits('${part.within}')),
    };

    String name(int surah) =>
        metadata?.surahs[surah - 1].nameIn(l10n.localeName) ?? digits('$surah');

    return Column(
      children: [
        for (final heard in surahs)
          Padding(
            key: ValueKey('recHeard-${heard.reciterId}-${heard.surah}'),
            padding: const EdgeInsetsDirectional.only(
              top: AppTokens.spaceSmall,
            ),
            child: AppTileCard(
              title: name(heard.surah),
              subtitle: [
                reciterNameOf(context, heard.reciterId),
                if (heard.whole)
                  l10n.recStorageSurahWhole
                else
                  for (final part in heard.parts)
                    l10n.recHeardPart(time(part.from), time(part.to)),
              ].join('\n'),
              icon: Icons.play_arrow_rounded,
              onTap: () =>
                  ref.read(recitationStorageActionsProvider).play(heard),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    button: true,
                    label: l10n.recHeardInfo,
                    child: Tooltip(
                      triggerMode: TooltipTriggerMode.tap,
                      showDuration: AppTokens.snackBarLong,
                      message: [for (final part in heard.parts) ayahs(part)]
                          .join('\n'),
                      child: const SizedBox.square(
                        dimension: AppTokens.minTarget,
                        child: Icon(Icons.info_outline),
                      ),
                    ),
                  ),
                  PopupMenuButton<_Action>(
                    tooltip: l10n.playlistMore(name(heard.surah)),
                    onSelected: (action) async {
                      final actions = ref.read(
                        recitationStorageActionsProvider,
                      );
                      switch (action) {
                        case _Action.addToPlaylist:
                          final runs = await actions.runsOf(heard);
                          if (!context.mounted || runs.isEmpty) return;
                          await showAddRunsToPlaylistSheet(
                            context,
                            runs: runs,
                            reciterId: heard.reciterId,
                          );
                        case _Action.delete:
                          // The player keeps hold of what it plays.
                          if (playing.contains(heard.reciterId)) {
                            ScaffoldMessenger.maybeOf(context)
                                ?.showSnackBar(AppSnackBar(l10n.recHeardInUse));
                            return;
                          }
                          final confirmed = await AppConfirmSheet.show(
                            context: context,
                            title: l10n.recHeardSurahClearTitle(
                              name(heard.surah),
                            ),
                            message: l10n.recHeardClearMessage,
                            confirmLabel: l10n.recStorageDeleteConfirm,
                            cancelLabel: l10n.recStorageCancel,
                            icon: Icons.delete_outline,
                            destructive: true,
                          );
                          if (!confirmed) return;
                          await actions.forgetHeardSurah(
                            heard.reciterId,
                            heard.surah,
                          );
                      }
                    },
                    itemBuilder: (_) => [
                      if (playlists)
                        PopupMenuItem(
                          value: _Action.addToPlaylist,
                          child: Text(l10n.listenSpanAddToPlaylist),
                        ),
                      PopupMenuItem(
                        value: _Action.delete,
                        child: Text(l10n.recStorageDeleteConfirm),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
