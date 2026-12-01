import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_reading_scale.dart';
import 'app_reading_text.dart';

/// A heading inside explanatory text: a short accent bar at its start and the
/// words in the title style, announced as a heading. It opens a new layer of
/// the page, so the page leaves more room above it than between paragraphs.
class AppReadingHeading extends StatelessWidget {
  /// Creates a heading reading [text].
  const AppReadingHeading(this.text, {super.key});

  /// The words.
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(AppTokens.readingEdge),
                ),
                child: const SizedBox(width: AppTokens.readingEdge),
              ),
            ),
            const SizedBox(width: AppTokens.spaceSmall),
            Expanded(
              child: Text(
                text,
                style: AppReadingScale.apply(
                  context,
                  theme.textTheme.titleLarge,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A line of a bulleted list in explanatory text: an accent dot level with its
/// first line, then the words set in layers ([AppReadingText]).
class AppReadingBullet extends StatelessWidget {
  /// Creates the line reading [text].
  const AppReadingBullet(this.text, {super.key, this.style});

  /// The words.
  final String text;

  /// The words' style; the body text at the prose line height when null.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base =
        style ??
        theme.textTheme.bodyLarge!.copyWith(height: AppTokens.proseLineHeight);
    // The height of the first line, at the size the words are set
    // (AppReadingScale), so the dot sits level with it.
    final line =
        MediaQuery.textScalerOf(context)
            .scale((base.fontSize ?? 16) * AppReadingScale.of(context)) *
        (base.height ?? 1);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: line,
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(
                  dimension: AppTokens.readingBullet,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppTokens.spaceMedium),
        Expanded(child: AppReadingText(text, style: base)),
      ],
    );
  }
}

/// An aside in explanatory text, such as where the schools differ: on a
/// tinted surface, with an accent [icon] at its start.
class AppReadingCallout extends StatelessWidget {
  /// Creates the aside showing [child] (usually an [AppReadingText]).
  const AppReadingCallout({super.key, required this.icon, required this.child});

  /// What kind of aside it is.
  final IconData icon;

  /// What it says.
  final Widget child;

  @override
  Widget build(BuildContext context) => _ReadingBox(
    padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: AppTokens.iconInButton,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: AppTokens.spaceMedium),
        Expanded(child: child),
      ],
    ),
  );
}

/// Words quoted in explanatory text, such as an ayah or a hadith given as
/// evidence: set apart on a tinted surface with an accent edge at the start,
/// and where they come from ([source]) muted under them.
class AppReadingQuote extends StatelessWidget {
  /// Creates the quotation of [child] from [source].
  const AppReadingQuote({super.key, required this.child, this.source});

  /// The quoted words.
  final Widget child;

  /// Where they come from, set muted under them.
  final String? source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final source = this.source;
    return _ReadingBox(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.readingEdge + AppTokens.cardPadding,
        AppTokens.cardPadding,
        AppTokens.cardPadding,
        AppTokens.cardPadding,
      ),
      edge: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          child,
          if (source != null) ...[
            const SizedBox(height: AppTokens.spaceSmall),
            AppReadingText(
              source,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The tinted surface of an aside or a quotation, with an accent [edge] at
/// the start for a quotation. A sheet's own surface is `surfaceContainerLow`
/// too, so a hairline outline keeps the box apart there; a higher tint would
/// fail the accent's contrast in the sepia palette.
class _ReadingBox extends StatelessWidget {
  const _ReadingBox({
    required this.padding,
    required this.child,
    this.edge = false,
  });

  final EdgeInsetsDirectional padding;
  final Widget child;
  final bool edge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppTokens.radiusField);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: ColoredBox(
          color: scheme.surfaceContainerLow,
          child: Stack(
            children: [
              Padding(padding: padding, child: child),
              if (edge)
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: AppTokens.readingEdge,
                  child: ColoredBox(color: scheme.primary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
