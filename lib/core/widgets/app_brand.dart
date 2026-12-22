import 'package:material_ui/material_ui.dart';

import '../assets/app_assets.dart';
import '../l10n/l10n.dart';
import '../theme/app_surface_style.dart';
import '../theme/app_tokens.dart';

/// The app's own icon, the picture its launcher shows, wherever the app
/// stands for itself: the signature of a sheet, a dialog or a snack bar, the
/// screens that hold the person at the door, the licences and the share card.
/// It is drawn with rounded corners and a thin edge, so it stands out on the
/// navy paper too.
class AppIcon extends StatelessWidget {
  /// Creates the icon, [size] logical pixels across.
  const AppIcon({super.key, this.size = AppTokens.iconMedium});

  /// Width and height of the icon.
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * AppTokens.appIconRounding);
    return ExcludeSemantics(
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: AppSurfaceStyle.of(context).hairline),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Image.asset(
            AppAssets.appIcon,
            width: size,
            height: size,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}

/// The app's icon and its name, small: the signature of a sheet or a dialog,
/// so what speaks is known to be the app. The name is the app's own, from the
/// strings of the chosen language.
class AppBrand extends StatelessWidget {
  /// Creates the signature; without [withIcon] the name alone, under a
  /// large [AppIcon] that already shows the image.
  const AppBrand({super.key, this.withIcon = true});

  /// Whether the small icon leads the name.
  final bool withIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (withIcon) ...const [
            AppIcon(size: AppTokens.iconInButton),
            SizedBox(width: AppTokens.tagGap),
          ],
          Flexible(
            child: Text(
              context.l10n.appTitle,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
