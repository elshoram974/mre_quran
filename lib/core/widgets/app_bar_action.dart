import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_platform.dart';
import '../theme/app_tokens.dart';

/// A button at the end of the app bar that names itself beside its icon, for a
/// page people must not have to hunt for: a text button on Material, a glass
/// capsule on iOS. Its text grows no further than
/// [AppTokens.chromeTextScaleMax], as the bar does not grow.
class AppBarAction extends StatelessWidget {
  /// Creates the action.
  const AppBarAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected,
    this.compact = false,
  });

  /// The glyph before the name.
  final IconData icon;

  /// What it opens.
  final String label;

  /// Called on tap.
  final VoidCallback onPressed;

  /// For a switch, whether it is on: filled while it is. Null for a plain
  /// action.
  final bool? selected;

  /// Only the icon, named to a tooltip and the screen reader, for a bar
  /// without room for the words.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final on = selected ?? false;
    final button = MediaQuery.withClampedTextScaling(
      maxScaleFactor: AppTokens.chromeTextScaleMax,
      child: context.isCupertino ? _glass(scheme, on) : _material(scheme, on),
    );
    if (selected == null) return button;
    return MergeSemantics(
      child: Semantics(toggled: on, child: button),
    );
  }

  Widget _material(ColorScheme scheme, bool on) => Padding(
    padding: const EdgeInsetsDirectional.only(end: AppTokens.spaceSmall),
    child: compact
        ? IconButton(
            tooltip: label,
            style: _filled(scheme, on),
            icon: Icon(icon),
            onPressed: onPressed,
          )
        : TextButton.icon(
            style: _filled(scheme, on),
            icon: Icon(icon),
            label: Text(label),
            onPressed: onPressed,
          ),
  );

  static ButtonStyle? _filled(ColorScheme scheme, bool on) => on
      ? TextButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          iconColor: scheme.onPrimary,
        )
      : null;

  // The glass kit cannot see the app's theme, and would paint the icon the
  // system's blue.
  Widget _glass(ColorScheme scheme, bool on) {
    final ink = on ? scheme.onPrimary : scheme.primary;
    return GlassButton.custom(
      label: label,
      height: AppTokens.minTarget,
      shape: const LiquidRoundedSuperellipse(
        borderRadius: AppTokens.radiusCard,
      ),
      onTap: onPressed,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: on ? scheme.primary : null,
            borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          ),
          child: SizedBox(
            height: AppTokens.minTarget,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppTokens.spaceMedium,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: ink),
                  if (!compact) ...[
                    const SizedBox(width: AppTokens.spaceTiny),
                    Text(label, style: TextStyle(color: ink)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
