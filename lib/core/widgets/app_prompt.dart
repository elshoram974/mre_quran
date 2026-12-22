import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_brand.dart';
import 'app_star.dart';

/// One button of an [AppPrompt].
class AppPromptAction {
  /// Creates an action labelled [label].
  const AppPromptAction(
    this.label,
    this.onPressed, {
    this.icon,
    this.destructive = false,
  });

  /// What the button says.
  final String label;

  /// What it does; null while it cannot be done yet, and the button is off.
  final VoidCallback? onPressed;

  /// A glyph before the words.
  final IconData? icon;

  /// Drawn in the error colour: it deletes or loses something.
  final bool destructive;
}

/// What every dialog and every sheet that asks, warns or explains is made of,
/// top to bottom: the app's signature, the star with the glyph of what it is
/// about, the title, the reason, the points, a line in bold, anything else,
/// then up to three actions, the main one filled, the second outlined and the
/// third plain. Screens do not build their own: they give it their words to
/// `AppConfirmSheet`, `showAppHint`, `AppWarningDialog` or `AppDialog`.
class AppPrompt extends StatelessWidget {
  /// Creates a prompt.
  const AppPrompt({
    super.key,
    required this.title,
    required this.primary,
    this.icon,
    this.tone = AppTone.accent,
    this.message,
    this.points = const [],
    this.emphasis,
    this.child,
    this.secondary,
    this.tertiary,
  });

  /// What it is about, in a few words.
  final String title;

  /// The glyph on the star.
  final IconData? icon;

  /// The colours of the star.
  final AppTone tone;

  /// Why it is shown.
  final String? message;

  /// Short points under the message, each marked with a small star.
  final List<String> points;

  /// A line that must not be missed, in bold.
  final String? emphasis;

  /// Anything else, such as a box to tick.
  final Widget? child;

  /// The main action, filled.
  final AppPromptAction primary;

  /// Another way, outlined.
  final AppPromptAction? secondary;

  /// A plain way out.
  final AppPromptAction? tertiary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Who is speaking.
        const Center(child: AppBrand()),
        const SizedBox(height: AppTokens.spaceMedium),
        if (icon case final icon?) ...[
          Center(child: AppStarMedallion(icon, tone: tone)),
          const SizedBox(height: AppTokens.spaceMedium),
        ],
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
        ),
        if (message case final message?) ...[
          const SizedBox(height: AppTokens.spaceSmall),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        if (points.isNotEmpty) ...[
          const SizedBox(height: AppTokens.spaceMedium),
          _Points(points, tone: tone),
        ],
        if (emphasis case final emphasis?) ...[
          const SizedBox(height: AppTokens.spaceMedium),
          Text(
            emphasis,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (child case final child?) ...[
          const SizedBox(height: AppTokens.spaceSmall),
          child,
        ],
        const SizedBox(height: AppTokens.spaceLarge),
        _filled(context, primary),
        if (secondary case final secondary?) ...[
          const SizedBox(height: AppTokens.spaceSmall),
          _outlined(context, secondary),
        ],
        if (tertiary case final tertiary?) ...[
          const SizedBox(height: AppTokens.spaceTiny),
          _plain(context, tertiary),
        ],
      ],
    );
  }

  Widget _filled(BuildContext context, AppPromptAction action) {
    final scheme = Theme.of(context).colorScheme;
    final style = action.destructive
        ? FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          )
        : null;
    final label = Text(action.label, textAlign: TextAlign.center);
    return switch (action.icon) {
      final icon? => FilledButton.icon(
        onPressed: action.onPressed,
        style: style,
        icon: Icon(icon),
        label: label,
      ),
      null => FilledButton(
        onPressed: action.onPressed,
        style: style,
        child: label,
      ),
    };
  }

  Widget _outlined(BuildContext context, AppPromptAction action) {
    final label = Text(action.label, textAlign: TextAlign.center);
    return switch (action.icon) {
      final icon? => OutlinedButton.icon(
        onPressed: action.onPressed,
        icon: Icon(icon),
        label: label,
      ),
      null => OutlinedButton(onPressed: action.onPressed, child: label),
    };
  }

  Widget _plain(BuildContext context, AppPromptAction action) {
    final style = action.destructive
        ? TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          )
        : null;
    final label = Text(action.label, textAlign: TextAlign.center);
    return switch (action.icon) {
      final icon? => TextButton.icon(
        onPressed: action.onPressed,
        style: style,
        icon: Icon(icon),
        label: label,
      ),
      null => TextButton(
        onPressed: action.onPressed,
        style: style,
        child: label,
      ),
    };
  }
}

class _Points extends StatelessWidget {
  const _Points(this.points, {required this.tone});

  final List<String> points;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mark = tone == AppTone.caution ? scheme.error : scheme.primary;
    // The line height the star sits in the middle of.
    final line = MediaQuery.textScalerOf(context).scale(
      (theme.textTheme.bodyMedium?.fontSize ?? 14) *
          (theme.textTheme.bodyMedium?.height ?? 1.4),
    );
    return Container(
      padding: const EdgeInsetsDirectional.all(AppTokens.spaceMedium),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppTokens.radiusField),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTokens.spaceSmall,
        children: [
          for (final point in points)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppTokens.spaceSnug,
              children: [
                SizedBox(
                  height: line,
                  child: Center(
                    child: ExcludeSemantics(
                      child: AppStar(size: AppTokens.starBullet, fill: mark),
                    ),
                  ),
                ),
                Expanded(child: Text(point, style: theme.textTheme.bodyMedium)),
              ],
            ),
        ],
      ),
    );
  }
}
