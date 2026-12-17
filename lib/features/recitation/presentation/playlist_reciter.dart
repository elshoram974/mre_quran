import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../application/recitation_providers.dart';
import '../data/reciters_catalogue.dart';
import 'reciter_chooser.dart';

/// What the reciter sheet answers: [id] null is «the current reciter».
typedef PlaylistReciterChoice = ({String? id});

/// Asks which reciter says a passage. With [allowCurrent] the first row is
/// «القارئ الحالي» (answers an id of null); otherwise only reciters are
/// listed. Returns null when dismissed.
Future<PlaylistReciterChoice?> showPlaylistReciterSheet(
  BuildContext context, {
  required String? current,
  bool allowCurrent = false,
}) => AppSheet.showFilling<PlaylistReciterChoice>(
  context: context,
  builder: (_, scroll) => _ReciterSheet(
    scroll: scroll,
    current: current,
    allowCurrent: allowCurrent,
  ),
);

/// A chip showing the reciter a passage will be said by, which opens the
/// reciter sheet. [reciterId] defaults to the current reciter when null.
class PlaylistReciterChip extends ConsumerWidget {
  /// Creates the chip.
  const PlaylistReciterChip({
    super.key,
    required this.reciterId,
    required this.onChanged,
  });

  /// The chosen reciter's id, or null for the current reciter.
  final String? reciterId;

  /// Called with the reciter the person picks.
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final current = ref.watch(currentReciterProvider);
    final shown =
        (reciterId == null ? null : RecitersCatalogue.byId(reciterId!)) ??
        current;
    final name = shown.name(language);
    Future<void> pick() async {
      final chosen = await showPlaylistReciterSheet(context, current: shown.id);
      if (chosen?.id != null) onChanged(chosen!.id!);
    }

    return Semantics(
      button: true,
      label: l10n.playlistReciterChip(name),
      excludeSemantics: true,
      onTap: pick,
      child: ActionChip(
        key: const ValueKey('playlist-reciter-chip'),
        avatar: const Icon(Icons.record_voice_over_rounded),
        label: Text(name),
        onPressed: pick,
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}

class _ReciterSheet extends StatelessWidget {
  const _ReciterSheet({
    required this.scroll,
    required this.current,
    required this.allowCurrent,
  });

  final ScrollController scroll;
  final String? current;
  final bool allowCurrent;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    void answer(String? id) =>
        Navigator.of(context).pop<PlaylistReciterChoice>((id: id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetDragArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppTokens.gutterCompact,
            ),
            child: Semantics(
              header: true,
              child: Text(
                l10n.playlistReciterTitle,
                style: theme.textTheme.titleLarge,
              ),
            ),
          ),
        ),
        Expanded(
          child: ReciterChooser(
            scroll: scroll,
            sheikhs: RecitersCatalogue.sheikhs,
            chosenId: current,
            onPick: (reciter) => answer(reciter.id),
            leading: allowCurrent
                ? ListTile(
                    key: const ValueKey('playlist-current-reciter'),
                    minTileHeight: AppTokens.minTarget + AppTokens.spaceMedium,
                    selected: current == null,
                    title: Text(l10n.playlistCurrentReciter),
                    trailing: current == null
                        ? const Icon(Icons.check_circle_rounded)
                        : null,
                    onTap: () => answer(null),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
