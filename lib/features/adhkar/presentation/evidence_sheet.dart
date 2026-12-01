import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../settings/application/digits_provider.dart';
import '../application/adhkar_font_scale_provider.dart';
import '../application/passage_text.dart';
import '../domain/dhikr.dart';
import '../domain/hadith_speech.dart';
import 'adhkar_pinch.dart';

/// Shows the evidence behind a dhikr: its source, virtue, and hadith.
abstract final class EvidenceSheet {
  /// Opens the sheet for [dhikr].
  static Future<void> show(BuildContext context, Dhikr dhikr) =>
      AppSheet.show<void>(
        context: context,
        expandable: true,
        // The evidence is adhkar text too: two fingers resize it as they
        // resize the adhkar.
        builder: (context) => AdhkarPinch(child: _EvidenceBody(dhikr: dhikr)),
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
              .whenData((text) => describePassage(passage, text, digits))
              .value;
    final theme = Theme.of(context);
    final size = ref.watch(adhkarFontScaleProvider);
    // The words spoken in the source and the hadith (the Prophet's ﷺ words,
    // or the dua itself) are bold, the narration around them plain.
    List<HadithRun> plain(String text) => [HadithRun(text, spoken: false)];
    final sections = <(String, List<HadithRun>)>[
      if (quran != null) (l10n.adhkarQuranLabel, plain(quran)),
      (l10n.adhkarSourceLabel, splitHadithSpeech(dhikr.source)),
      if (dhikr.virtue != null) (l10n.adhkarVirtueLabel, plain(dhikr.virtue!)),
      if (dhikr.hadithText != null)
        (
          l10n.adhkarHadithLabel,
          splitHadithSpeech(
            dhikr.hadithText!,
            words: dhikr.quran == null ? dhikr.text : null,
          ),
        ),
      if (dhikr.vocabulary != null)
        (l10n.adhkarVocabularyLabel, plain(dhikr.vocabulary!)),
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
          Text(l10n.adhkarEvidence, style: theme.textTheme.titleLarge),
          for (final (label, runs) in sections) ...[
            const SizedBox(height: AppTokens.spaceLarge),
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppTokens.tagGap),
            // The evidence is Arabic whatever the interface language is.
            Directionality(
              textDirection: TextDirection.rtl,
              child: SelectableText.rich(
                TextSpan(
                  children: [
                    for (final run in runs)
                      TextSpan(
                        text: run.text,
                        style: run.spoken
                            ? const TextStyle(fontWeight: FontWeight.w700)
                            : null,
                      ),
                  ],
                ),
                style: TextStyle(
                  fontFamily: AppTokens.quranFontFamily,
                  fontSize: AppTokens.evidenceFontSize * size,
                  height: AppTokens.evidenceLineHeight,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
