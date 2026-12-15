import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../quran_index/domain/quran_metadata.dart';
import 'add_to_playlist_sheet.dart';
import 'listen_range_sheet.dart';
import 'listen_selection.dart';
import 'span_download_button.dart';
import '../../settings/application/digits_provider.dart';
import '../application/listen_providers.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../../../core/widgets/app_tile_card.dart';

/// One surah of the Listen list. A tap plays it at once; «⋯» opens the passage
/// sheet, which plays or adds to a playlist; a long press starts picking; a
/// screen reader also has «add to a playlist» as an action. Its download
/// button shows how far it has come; a check says every ayah is on the phone,
/// and a small line that some are.
class ListenSurahTile extends ConsumerWidget {
  /// Creates the row of [surah].
  const ListenSurahTile({super.key, required this.surah});

  /// The surah.
  final Surah surah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final digits = ref.watch(digitsFormatterProvider);
    final name = surah.nameIn(language);
    final reciterId = ref.watch(currentReciterProvider.select((r) => r.id));
    final saved = ref.watch(
      savedSurahProvider((reciterId: reciterId, surah: surah.number)),
    );
    final count = l10n.ayahCount(surah.ayahCount, digits(surah.ayahCount));
    // The ayah being heard when this surah is the one playing.
    final playingAyah = ref.watch(
      recitationControllerProvider.select(
        (s) => s.item?.surah == surah.number ? s.item!.ayah : null,
      ),
    );
    final playing = playingAyah != null;
    final subtitle = [
      if (playing && playingAyah > 0) l10n.listenRangeAyah(digits(playingAyah)),
      count,
      if (saved == SurahSaved.partial) l10n.listenSavedPartial,
    ].join(' · ');
    // null: not picking; else whether this row is picked.
    final picked = ref.watch(
      listenSelectionProvider.select((s) => s?.contains(surah.number)),
    );
    final selection = ref.read(listenSelectionProvider.notifier);
    void play() =>
        ref.read(recitationControllerProvider.notifier).playSurah(surah.number);
    void fromAyah() => showListenRangeSheet(context, surah);
    void addToPlaylist() => showAddToPlaylistSheet(
      context,
      from: AyahRef(surah.number, 1),
      to: AyahRef(surah.number, surah.ayahCount),
    );
    return Semantics(
      container: true,
      hint: l10n.listenPlaySurah(name),
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.playlistSelect): () => picked == null
            ? selection.start(surah.number)
            : selection.toggle(surah.number),
        CustomSemanticsAction(label: l10n.listenFromAyah): fromAyah,
        if (ref.watch(featuresProvider).has(AppFeature.playlists))
          CustomSemanticsAction(label: l10n.listenSpanAddToPlaylist):
              addToPlaylist,
      },
      child: GestureDetector(
        onLongPress: () => picked == null
            ? selection.start(surah.number)
            : selection.toggle(surah.number),
        child: AppTileCard(
          title: name,
          subtitle: subtitle,
          leading: AppIconBadge.text(digits(surah.number), emphasized: playing),
          onTap: picked == null ? play : () => selection.toggle(surah.number),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (playing)
                Icon(
                  Icons.graphic_eq_rounded,
                  semanticLabel: l10n.listenNowPlaying,
                  color: theme.colorScheme.primary,
                ),
              if (saved == SurahSaved.full)
                Icon(
                  Icons.check_circle_rounded,
                  semanticLabel: l10n.listenSavedFull,
                  color: theme.colorScheme.primary,
                )
              else if (picked == null &&
                  ref
                      .watch(featuresProvider)
                      .has(AppFeature.recitationDownloads))
                SpanDownloadButton(
                  reciter: ref.watch(currentReciterProvider),
                  from: AyahRef(surah.number, 1),
                  to: AyahRef(surah.number, surah.ayahCount),
                  name: name,
                ),
              if (picked == null)
                IconButton(
                  tooltip: l10n.listenFromAyah,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(AppTokens.minTarget),
                  ),
                  onPressed: fromAyah,
                  icon: const Icon(Icons.more_horiz_rounded),
                )
              else
                Checkbox(
                  key: ValueKey('surah-check-${surah.number}'),
                  value: picked,
                  semanticLabel: name,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onChanged: (_) => selection.toggle(surah.number),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
