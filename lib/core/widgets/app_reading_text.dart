import 'package:material_ui/material_ui.dart';

import '../text/reading_runs.dart';
import '../theme/app_tokens.dart';

/// Explanatory text set in layers (`readingRuns`), the one way every page that
/// explains something sets its prose: the evidence of a dhikr, the prayer
/// guide, a tafsir, the occasions of revelation. What was said is bold, the
/// Quran in the accent colour, an opening term bold in the accent colour, and
/// a bare number reference muted, so the eye finds what matters without
/// reading every word.
class AppReadingText extends StatelessWidget {
  /// Sets [text] in [style] (the body text at the prose line height when null).
  const AppReadingText(
    this.text, {
    super.key,
    this.style,
    this.spoken,
    this.selectable = false,
    this.textAlign,
  });

  /// The text.
  final String text;

  /// The base style; the marks are drawn over it.
  final TextStyle? style;

  /// Words to set bold where they are found when nothing in [text] is quoted:
  /// the dhikr a narration tells of.
  final String? spoken;

  /// Whether the words can be selected and copied.
  final bool selectable;

  /// How the lines are aligned; the start when null.
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final base =
        style ??
        theme.textTheme.bodyLarge?.copyWith(height: AppTokens.proseLineHeight);
    final span = TextSpan(
      children: [
        for (final run in readingRuns(text, spoken: spoken))
          TextSpan(
            text: run.text,
            style: switch (run.mark) {
              ReadingMark.plain => null,
              ReadingMark.spoken => const TextStyle(
                fontWeight: FontWeight.w700,
              ),
              ReadingMark.ayah => TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
              ReadingMark.term => TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w700,
              ),
              ReadingMark.reference => TextStyle(
                color: scheme.onSurfaceVariant,
              ),
            },
          ),
      ],
    );
    return selectable
        ? SelectableText.rich(span, style: base, textAlign: textAlign)
        : Text.rich(span, style: base, textAlign: textAlign);
  }
}
