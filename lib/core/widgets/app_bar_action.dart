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
  });

  /// The glyph before the name.
  final IconData icon;

  /// What it opens.
  final String label;

  /// Called on tap.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: AppTokens.chromeTextScaleMax,
    child: context.isCupertino
        ? _glass(Theme.of(context).colorScheme.primary)
        : _material(),
  );

  Widget _material() => Padding(
    padding: const EdgeInsetsDirectional.only(end: AppTokens.spaceSmall),
    child: TextButton.icon(
      icon: Icon(icon),
      label: Text(label),
      onPressed: onPressed,
    ),
  );

  // The glass kit cannot see the app's theme, and would paint the icon the
  // system's blue.
  Widget _glass(Color ink) => GlassButton.custom(
    label: label,
    height: AppTokens.minTarget,
    shape: const LiquidRoundedSuperellipse(borderRadius: AppTokens.radiusCard),
    onTap: onPressed,
    child: ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppTokens.spaceMedium,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: ink),
            const SizedBox(width: AppTokens.spaceTiny),
            Text(label, style: TextStyle(color: ink)),
          ],
        ),
      ),
    ),
  );
}
