import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../application/recitation_providers.dart';
import '../data/reciters_catalogue.dart';
import '../domain/qiraa.dart';
import '../domain/reciter.dart';
import 'download_flow.dart';

/// Opens the reciter picker over [context]'s screen.
Future<void> showReciterPicker(BuildContext context) => AppSheet.show<void>(
  context: context,
  builder: (_) => const ReciterPickerSheet(),
);

/// Choose the reading to listen in, then one of its reciters.
///
/// The reading chosen here changes only what is heard; the Mushaf keeps its
/// own edition. Choosing a reciter closes the sheet and, when something is
/// playing, plays the current ayah again in that voice.
class ReciterPickerSheet extends ConsumerWidget {
  /// Creates the sheet.
  const ReciterPickerSheet({super.key});

  /// The part of a name in brackets, which says the style (murattal,
  /// mujawwad), and the name without it.
  static final RegExp _styled = RegExp(r'^(.*?)\s*[(（](.+?)[)）]\s*$');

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

    void pickReciter(Reciter reciter) {
      final container = ProviderScope.containerOf(context);
      final navigator = Navigator.of(context);
      navigator.pop();
      changeReciterWithNotice(navigator.context, container, reciter);
    }

    return Padding(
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
          Text(l10n.recPickerTitle, style: theme.textTheme.titleLarge),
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
          const SizedBox(height: AppTokens.spaceSmall),
          for (final reciter in RecitersCatalogue.of(listening.id))
            _ReciterRow(
              reciter: reciter,
              selected: reciter == chosen,
              language: language,
              onTap: () => pickReciter(reciter),
            ),
        ],
      ),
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

  /// [name] split into the name proper and its bracketed style, if any.
  static (String, String?) splitName(String name) {
    final match = _styled.firstMatch(name);
    return match == null ? (name, null) : (match.group(1)!, match.group(2));
  }
}

class _ReciterRow extends StatelessWidget {
  const _ReciterRow({
    required this.reciter,
    required this.selected,
    required this.language,
    required this.onTap,
  });

  final Reciter reciter;
  final bool selected;
  final String language;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final full = reciter.name(language);
    final (name, style) = ReciterPickerSheet.splitName(full);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: full,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusField),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppTokens.minTarget + AppTokens.spaceMedium,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppTokens.spaceSmall,
              vertical: AppTokens.spaceSmall,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: selected ? FontWeight.w700 : null,
                        ),
                      ),
                      if (style != null)
                        Text(
                          style,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
