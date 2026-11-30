import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../settings/application/digits_provider.dart';
import '../application/quran_evidence_text.dart';
import '../domain/prayer_guide.dart';

/// One piece of evidence as a row: where it is and what it shows. A tap opens
/// [GuideEvidenceSheet] with its words.
class GuideEvidenceTile extends ConsumerWidget {
  /// Creates the row for [evidence].
  const GuideEvidenceTile({super.key, required this.evidence});

  /// The evidence.
  final GuideEvidence evidence;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = switch (evidence) {
      final QuranEvidence quran => _quranPlace(context, ref, quran),
      HadithEvidence(:final source) => source,
    };
    return AppTileCard(
      icon: switch (evidence) {
        QuranEvidence() => Icons.menu_book_outlined,
        HadithEvidence() => Icons.format_quote_outlined,
      },
      title: title,
      subtitle: evidence.about,
      onTap: () => GuideEvidenceSheet.show(context, evidence),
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

/// Shows one piece of evidence in full, as the adhkar's evidence sheet does:
/// the ayahs drawn from the verified Quran text, or the hadith's source line
/// and words, then what it shows.
abstract final class GuideEvidenceSheet {
  /// Opens the sheet for [evidence].
  static Future<void> show(BuildContext context, GuideEvidence evidence) =>
      AppSheet.show<void>(
        context: context,
        expandable: true,
        builder: (context) => _EvidenceBody(evidence: evidence),
      );
}

class _EvidenceBody extends ConsumerWidget {
  const _EvidenceBody({required this.evidence});

  final GuideEvidence evidence;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final quranText = ref.watch(quranTextProvider).value;
    final sections = <(String, String, String)>[
      ...switch (evidence) {
        final QuranEvidence quran => [
          (l10n.adhkarQuranLabel, _quranPlace(context, ref, quran), ''),
          if (quranText != null)
            ('', quranEvidenceWords(quran, quranText), appQuranFont(quranText)),
        ],
        HadithEvidence(:final source, :final text) => [
          (l10n.adhkarSourceLabel, source, AppTokens.quranFontFamily),
          if (text != null)
            (l10n.adhkarHadithLabel, text, AppTokens.quranFontFamily),
        ],
      },
      (l10n.prayerGuideEvidenceAbout, evidence.about, ''),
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
          Text(l10n.prayerGuideEvidence, style: theme.textTheme.titleLarge),
          for (final (label, text, font) in sections) ...[
            const SizedBox(height: AppTokens.spaceLarge),
            if (label.isNotEmpty) ...[
              Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: AppTokens.tagGap),
            ],
            // The evidence is Arabic whatever the interface language is.
            Directionality(
              textDirection: TextDirection.rtl,
              child: SelectableText(
                text,
                style: font.isEmpty
                    ? theme.textTheme.bodyLarge?.copyWith(
                        height: AppTokens.proseLineHeight,
                      )
                    : TextStyle(
                        fontFamily: font,
                        fontSize: AppTokens.evidenceFontSize,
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
