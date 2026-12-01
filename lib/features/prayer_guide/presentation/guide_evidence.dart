import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_reading_blocks.dart';
import '../../../core/widgets/app_reading_scale.dart';
import '../../../core/widgets/app_reading_text.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../settings/application/digits_provider.dart';
import '../application/quran_evidence_text.dart';
import '../domain/prayer_guide.dart';

/// One piece of evidence, read in place: what it shows, then its words set
/// apart as a quotation ([AppReadingQuote]), the ayahs drawn from the verified
/// Quran text in the Quran's font, with where they are muted under them. A
/// hadith given by its source alone shows the source under what it shows.
///
/// The evidence is Arabic whatever the interface language is.
class GuideEvidenceView extends ConsumerWidget {
  /// Creates the view of [evidence].
  const GuideEvidenceView({super.key, required this.evidence});

  /// The evidence.
  final GuideEvidence evidence;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final quranText = ref.watch(quranTextProvider).value;
    final (source, words, font) = switch (evidence) {
      final QuranEvidence quran => (
        _quranPlace(context, ref, quran),
        quranText == null ? null : quranEvidenceWords(quran, quranText),
        quranText == null ? '' : appQuranFont(quranText),
      ),
      HadithEvidence(:final source, :final text) => (
        source,
        text,
        AppTokens.quranFontFamily,
      ),
    };
    final wordsStyle = TextStyle(
      fontFamily: font,
      fontSize: AppTokens.evidenceFontSize,
      height: AppTokens.evidenceLineHeight,
      color: theme.colorScheme.onSurface,
    );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppReadingText(
            evidence.about,
            style: theme.textTheme.titleSmall?.copyWith(
              height: AppTokens.proseLineHeight,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          if (words == null)
            AppReadingText(
              source,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            AppReadingQuote(
              source: source,
              // The ayahs are the Quran's own words, set whole in its font;
              // a hadith's are set in layers like the rest of the text.
              // Both at the size the person chose for what they read.
              child: evidence is QuranEvidence
                  ? SelectableText(
                      words,
                      style: AppReadingScale.apply(context, wordsStyle),
                    )
                  : AppReadingText(words, style: wordsStyle, selectable: true),
            ),
        ],
      ),
    );
  }
}

/// "النساء ١٠٣" once the Quran text has loaded, "4:103" until then.
String _quranPlace(BuildContext context, WidgetRef ref, QuranEvidence quran) {
  final digits = ref.watch(digitsFormatterProvider);
  final text = ref.watch(quranTextProvider).value;
  if (text == null) {
    final ayahs = quran.to == quran.from
        ? digits(quran.from)
        : '${digits(quran.from)}–${digits(quran.to)}';
    return '${digits(quran.surah)}:$ayahs';
  }
  return quranEvidencePlace(
    quran,
    text,
    Localizations.localeOf(context).languageCode,
    digits,
  );
}
