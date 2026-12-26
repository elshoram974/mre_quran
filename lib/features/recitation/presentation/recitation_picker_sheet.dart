import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../application/recitation_providers.dart';
import '../data/reciters_catalogue.dart';
import '../domain/qiraa.dart';
import '../domain/reciter.dart';
import 'download_flow.dart';
import 'reciter_chooser.dart';

/// Opens the reciter picker over [context]'s screen.
Future<void> showReciterPicker(BuildContext context) =>
    AppSheet.showFilling<void>(
      context: context,
      builder: (_, scroll) => ReciterPickerSheet(scroll: scroll),
    );

/// Choose the reading to listen in, then one of its sheikhs, then how he
/// recites (murattal, mujawwad, a teacher's).
///
/// The reading chosen here changes only what is heard; the Mushaf keeps its
/// own edition. Choosing a recording closes the sheet and, when something is
/// playing, plays the current ayah again in that voice.
class ReciterPickerSheet extends ConsumerWidget {
  /// Creates the sheet, listing in [scroll].
  const ReciterPickerSheet({super.key, required this.scroll});

  /// The list's scroll controller, from the filling sheet.
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final listening = ref.watch(listeningQiraaProvider);
    final mushafQiraa = Qiraa.forEdition(ref.watch(printedEditionProvider).id);
    final chosen = ref.watch(reciterOfQiraaProvider(listening));
    final readings = ref.watch(availableQiraatProvider);
    final audioOnly = mushafQiraa != listening;

    void pickReading(Qiraa qiraa) => ref
        .read(recitationPrefsProvider.notifier)
        // The Mushaf's own reading is "follow the Mushaf", not a pin.
        .setQiraa(qiraa == mushafQiraa ? null : qiraa);

    Future<void> pickReciter(Reciter reciter) async {
      final container = ProviderScope.containerOf(context);
      final host = Navigator.of(context).context;
      Navigator.of(context).pop();
      // Found by the search in another reading: listen in that one.
      if (reciter.qiraaId != listening.id) {
        final qiraa = Qiraa.byId(reciter.qiraaId);
        await container
            .read(recitationPrefsProvider.notifier)
            .setQiraa(qiraa == mushafQiraa ? null : qiraa);
      }
      if (!host.mounted) return;
      await changeReciterWithNotice(host, container, reciter);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetDragArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppTokens.gutterCompact,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSheetTitle(
                  l10n.recPickerTitle,
                  icon: Icons.record_voice_over_outlined,
                ),
                const SizedBox(height: AppTokens.spaceMedium),
                if (readings.length > 1)
                  Semantics(
                    label: l10n.recPickerReadings,
                    container: true,
                    child: AppSegmentedControl<Qiraa>(
                      segments: {
                        for (final qiraa in readings)
                          qiraa: _shortName(qiraa, language),
                      },
                      value: listening,
                      onChanged: pickReading,
                    ),
                  ),
                if (audioOnly)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      top: AppTokens.spaceSmall,
                    ),
                    child: Text(
                      l10n.recPickerAudioOnly,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ReciterChooser(
            // A new reading is a new list: start it closed and cleared.
            key: ValueKey('chooser-${listening.id}'),
            scroll: scroll,
            sheikhs: RecitersCatalogue.sheikhsOf(listening.id),
            searched: RecitersCatalogue.sheikhs,
            chosenId: chosen.id,
            onPick: pickReciter,
          ),
        ),
      ],
    );
  }

  /// The reading's name without "from Asim" and the like: the first word of
  /// the Arabic name, the whole English one up to " from".
  static String _shortName(Qiraa qiraa, String language) {
    final name = qiraa.name(language);
    final cut = language == 'ar' ? ' عن ' : ' from ';
    final at = name.indexOf(cut);
    return at > 0 ? name.substring(0, at) : name;
  }
}
