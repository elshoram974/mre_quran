import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/playlist_index_provider.dart';
import '../application/recitation_storage_providers.dart';
import '../domain/kept_parts.dart';
import 'add_to_playlist_sheet.dart';
import 'playlist_playing.dart';
import 'saved_group.dart';

/// The page the listened surahs are picked on (`pickedProvider`).
const String listenedPick = 'listened';

enum _Action { addToPlaylist, delete }

/// One surah of which something listened to is on the phone, with what of it
/// is kept. A tap recites it; the hint button names its ayahs, and the menu
/// adds them to a playlist or deletes them.
///
/// A row each, under its reciter's name, so that the page's list builds only
/// those on screen: every reciter heard is thousands of them.
class RecitationStorageHeardSurah extends ConsumerWidget {
  /// Creates the row of [surah].
  RecitationStorageHeardSurah(this.surah)
    : super(key: ValueKey('recHeard-${surah.reciterId}-${surah.surah}'));

  /// The surah and what is kept of it.
  final ListenedSurah surah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final metadata = ref.watch(quranMetadataProvider).value;
    final playing = ref.watch(playingReciterIdsProvider);
    final playlists = ref.watch(featuresProvider).has(AppFeature.playlists);
    final held = ref.watch(
      playlistIndexProvider.select(
        (index) => index.holdsSurah(surah.reciterId, surah.surah),
      ),
    );
    String time(Duration at) {
      final seconds = '${at.inSeconds % 60}'.padLeft(2, '0');
      return digits('${at.inMinutes}:$seconds');
    }

    String range(int first, int last) => first == last
        ? l10n.recHeardOneAyah(digits('$first'))
        : l10n.recHeardAyahs(digits('$first'), digits('$last'));

    String ayahs(KeptPart part) => switch ((part.first, part.last)) {
      (final first?, final last?) => range(first, last),
      (final first?, _) => range(first, first),
      _ => l10n.recHeardWithin(digits('${part.within}')),
    };

    final name =
        metadata?.surahs[surah.surah - 1].nameIn(l10n.localeName) ??
        digits('${surah.surah}');
    final heard = surah.heard;
    final whole = surah.wholeFile || (heard?.whole ?? false);
    final about = [
      for (final part in heard?.parts ?? const <KeptPart>[]) ayahs(part),
      for (final (first, last) in _ranges(surah.ayahs)) range(first, last),
    ];

    return SavedRow(
      pick: rowPick(
        ref,
        listenedPick,
        listenedKey(surah.reciterId, surah.surah),
      ),
      title: name,
      detail: [
        if (whole)
          l10n.recStorageSurahWhole
        else ...[
          for (final part in heard?.parts ?? const <KeptPart>[])
            l10n.recHeardPart(time(part.from), time(part.to)),
          if (surah.ayahs.isNotEmpty)
            l10n.ayahCount(surah.ayahs.length, digits('${surah.ayahs.length}')),
        ],
      ].join('\n'),
      footer: playlists && held
          ? InPlaylists.surah(reciterId: surah.reciterId, surah: surah.surah)
          : null,
      onTap: () => ref.read(recitationStorageActionsProvider).play(surah),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (about.isNotEmpty)
            Semantics(
              button: true,
              label: l10n.recHeardInfo,
              child: Tooltip(
                triggerMode: TooltipTriggerMode.tap,
                showDuration: AppTokens.snackBarLong,
                message: about.join('\n'),
                child: const SizedBox.square(
                  dimension: AppTokens.minTarget,
                  child: Icon(Icons.info_outline),
                ),
              ),
            ),
          PopupMenuButton<_Action>(
            tooltip: l10n.playlistMore(name),
            onSelected: (action) async {
              final actions = ref.read(recitationStorageActionsProvider);
              switch (action) {
                case _Action.addToPlaylist:
                  final runs = await actions.runsOfListened(surah);
                  if (!context.mounted || runs.isEmpty) return;
                  await showAddRunsToPlaylistSheet(
                    context,
                    runs: [
                      for (final run in runs)
                        (
                          from: run.from,
                          to: run.to,
                          reciterId: surah.reciterId,
                        ),
                    ],
                  );
                case _Action.delete:
                  // The player keeps hold of what it plays.
                  if (playing.contains(surah.reciterId)) {
                    ScaffoldMessenger.maybeOf(context)
                        ?.showSnackBar(AppSnackBar(l10n.recHeardInUse));
                    return;
                  }
                  final confirmed = await AppConfirmSheet.show(
                    context: context,
                    title: l10n.recHeardSurahClearTitle(name),
                    message: l10n.recHeardClearMessage,
                    confirmLabel: l10n.recStorageDeleteConfirm,
                    cancelLabel: l10n.recStorageCancel,
                    icon: Icons.delete_outline,
                    destructive: true,
                  );
                  if (!confirmed) return;
                  await actions.forgetListened([surah]);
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
    );
  }
}

/// The runs of numbers that follow one another in [sorted].
List<(int, int)> _ranges(List<int> sorted) {
  final runs = <(int, int)>[];
  for (final n in sorted) {
    if (runs.isNotEmpty && n <= runs.last.$2 + 1) {
      runs.last = (runs.last.$1, n);
    } else {
      runs.add((n, n));
    }
  }
  return runs;
}
