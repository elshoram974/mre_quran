import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_controller.dart';
import 'add_to_playlist_sheet.dart';

/// A «+» that adds what is playing to a playlist: it asks, in a small
/// chooser, whether to take the current surah, the current ayah, or the
/// passage being played (when the queue is one). Nothing is converted: what
/// plays is numbered as Hafs already. Shows nothing while nothing plays.
class AddPlayingButton extends ConsumerWidget {
  /// Creates the button.
  const AddPlayingButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(
      recitationControllerProvider.select((s) => s.item != null),
    );
    if (!playing || !ref.watch(featuresProvider).has(AppFeature.playlists)) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    return IconButton(
      key: const ValueKey('add-playing'),
      tooltip: l10n.playlistAddCurrent,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(AppTokens.minTarget),
      ),
      onPressed: () => showAddPlayingSheet(context, ref),
      icon: const Icon(Icons.playlist_add_rounded),
    );
  }
}

/// One thing the chooser offers: a label and the run it adds.
typedef _Choice = ({String label, AyahRef from, AyahRef to, IconData icon});

/// Opens the chooser of what to add of what is playing, then the sheet of
/// playlists with the playing reciter. Does nothing when nothing plays.
Future<void> showAddPlayingSheet(BuildContext context, WidgetRef ref) async {
  final state = ref.read(recitationControllerProvider);
  final item = state.item;
  final metadata = ref.read(quranMetadataProvider).value;
  if (item == null || metadata == null) return;
  final l10n = context.l10n;
  final language = Localizations.localeOf(context).languageCode;
  final digits = ref.read(digitsFormatterProvider);
  String name(int surah) => metadata.surahs[surah - 1].nameIn(language);
  final surah = metadata.surahs[item.surah - 1];
  final choices = <_Choice>[
    (
      label: l10n.playlistCurrentSurah,
      from: AyahRef(item.surah, 1),
      to: AyahRef(item.surah, surah.ayahCount),
      icon: Icons.menu_book_outlined,
    ),
    (
      label: l10n.playlistCurrentAyah,
      from: item.ayahRef,
      to: item.ayahRef,
      icon: Icons.short_text_rounded,
    ),
  ];
  // A passage: a queue that is not a whole surah, made by the person.
  final items = state.queue.items;
  if (state.queue.playlistId == null && items.length > 1) {
    final first = items.first.ayahRef;
    final last = items.last.ayahRef;
    final whole =
        first.surah == last.surah &&
        first.ayah == 1 &&
        last.ayah == metadata.surahs[first.surah - 1].ayahCount;
    if (!whole) {
      final span = first.surah == last.surah
          ? l10n.listenRangeAyahs(digits(first.ayah), digits(last.ayah))
          : l10n.listenSpanFromTo(
              name(first.surah),
              digits(first.ayah),
              name(last.surah),
              digits(last.ayah),
            );
      choices.add((
        label: l10n.playlistCurrentPassage(span),
        from: first,
        to: last,
        icon: Icons.linear_scale_rounded,
      ));
    }
  }
  final chosen = await AppSheet.show<_Choice>(
    context: context,
    builder: (sheet) => Padding(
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
          Semantics(
            header: true,
            child: Text(
              l10n.playlistAddCurrentTitle,
              style: Theme.of(sheet).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          for (final choice in choices)
            ListTile(
              minTileHeight: AppTokens.minTarget + AppTokens.spaceMedium,
              leading: AppIconBadge(choice.icon, size: AppIconBadgeSize.small),
              title: Text(choice.label),
              onTap: () => Navigator.of(sheet).pop(choice),
            ),
        ],
      ),
    ),
  );
  if (chosen == null || !context.mounted) return;
  await showAddToPlaylistSheet(
    context,
    from: chosen.from,
    to: chosen.to,
    reciterId: item.reciter.id,
  );
}
