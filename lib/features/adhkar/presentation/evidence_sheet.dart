import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/text/reading_runs.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_reading_blocks.dart';
import '../../../core/widgets/app_reading_text.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/reading_font_scale_provider.dart';
import '../application/passage_text.dart';
import '../domain/dhikr.dart';
import '../../settings/presentation/reading_text_pinch.dart';

/// Shows the evidence behind a dhikr: its source, virtue, and hadith.
abstract final class EvidenceSheet {
  /// Opens the sheet for [dhikr].
  static Future<void> show(BuildContext context, Dhikr dhikr) =>
      AppSheet.show<void>(
        context: context,
        expandable: true,
        // The evidence is adhkar text too: two fingers resize it as they
        // resize the adhkar.
        builder: (context) =>
            ReadingTextPinch(child: _EvidenceBody(dhikr: dhikr)),
      );
}

class _EvidenceBody extends ConsumerWidget {
  const _EvidenceBody({required this.dhikr});

  final Dhikr dhikr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final passage = dhikr.quran;
    final quran = passage == null
        ? null
        : ref
              .watch(quranTextProvider)
              .whenData(
                (text) =>
                    describePassage(passage, text, digits, l10n.localeName),
              )
              .value;
    final theme = Theme.of(context);
    final size = ref.watch(readingFontScaleProvider);
    final body = TextStyle(
      fontFamily: AppTokens.quranFontFamily,
      fontSize: AppTokens.evidenceFontSize * size,
      height: AppTokens.evidenceLineHeight,
      color: theme.colorScheme.onSurface,
    );
    final hadith = dhikr.hadithText;
    // A source that only says where the dhikr is found («أخرجه مسلم (591).»)
    // is the hadith's reference: it goes muted under it. One that quotes
    // words itself is read as a section of its own.
    final source = dhikr.source;
    final citation =
        hadith != null &&
        source != null &&
        readingRuns(source).every((run) => run.mark != ReadingMark.spoken);
    Widget prose(String text, {String? spoken, TextStyle? style}) =>
        AppReadingText(
          text,
          spoken: spoken,
          selectable: true,
          style: style ?? body,
        );
    // Set in layers (AppReadingText): the words spoken in the source and the
    // hadith (the Prophet's ﷺ words, or the dua itself) bold, the narration
    // plain, a bare number reference muted; the hadith quoted, with where it
    // is found under it.
    final sections = <(String, Widget)>[
      if (quran != null) (l10n.adhkarQuranLabel, prose(quran)),
      if (!citation && source != null) (l10n.adhkarSourceLabel, prose(source)),
      if (dhikr.virtue case final virtue?)
        (l10n.adhkarVirtueLabel, prose(virtue)),
      if (hadith != null)
        (
          l10n.adhkarHadithLabel,
          AppReadingQuote(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                prose(hadith, spoken: dhikr.quran == null ? dhikr.text : null),
                if (citation) ...[
                  const SizedBox(height: AppTokens.spaceSmall),
                  Semantics(
                    label: l10n.adhkarSourceLabel,
                    child: prose(
                      source,
                      style: body.copyWith(
                        fontSize: body.fontSize! * AppTokens.readingAsideScale,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      // One meaning to a line, each opening with the word it explains.
      if (dhikr.vocabulary case final vocabulary?)
        (
          l10n.adhkarVocabularyLabel,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, line)
                  in vocabulary
                      .split('\n')
                      .where((line) => line.trim().isNotEmpty)
                      .indexed) ...[
                if (index > 0) const SizedBox(height: AppTokens.spaceSmall),
                prose(line),
              ],
            ],
          ),
        ),
    ];
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        AppTokens.spaceTiny,
        AppTokens.gutterCompact,
        MediaQuery.paddingOf(context).bottom + AppTokens.gutterWide,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetTitle(l10n.adhkarEvidence, icon: Icons.menu_book_outlined),
          for (final (label, content) in sections) ...[
            const SizedBox(height: AppTokens.spaceLarge),
            Semantics(
              header: true,
              child: Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            // The evidence is Arabic whatever the interface language is.
            Directionality(textDirection: TextDirection.rtl, child: content),
          ],
        ],
      ),
    );
  }
}
