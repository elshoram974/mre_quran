import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../theme/app_platform.dart';
import '../theme/app_tokens.dart';
import 'app_surface_card.dart';
import 'press_scale.dart';

/// Shared card for grouped content outside the Quran reading surface.
///
/// Liquid glass on iOS, an opaque raised [AppSurfaceCard] on Android. Do not
/// place glass controls inside it; Material controls are fine. With [onTap]
/// the whole card is one tappable target.
class AppCard extends StatelessWidget {
  /// Creates a card around [child].
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(AppTokens.spaceSmall),
    this.onTap,
    this.onLongPress,
  });

  /// Card content.
  final Widget child;

  /// Inner padding.
  final EdgeInsetsGeometry padding;

  /// Called on tap; null makes the card inert.
  final VoidCallback? onTap;

  /// Called on a long press of a tappable card.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    if (!context.isCupertino) {
      return AppSurfaceCard(
        padding: padding,
        onTap: onTap,
        onLongPress: onLongPress,
        child: child,
      );
    }
    final content = Padding(padding: padding, child: child);
    final radius = BorderRadius.circular(AppTokens.radiusCard);
    final card = GlassContainer.card(
      useOwnLayer: true,
      quality: GlassQuality.standard,
      padding: EdgeInsets.zero,
      shape: const LiquidRoundedSuperellipse(
        borderRadius: AppTokens.radiusCard,
      ),
      // Always a Material above the content, so rows inside (ListTile,
      // switches) paint their ink on the card and within its corners.
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : InkWell(
                borderRadius: radius,
                onTap: onTap,
                onLongPress: onLongPress,
                child: content,
              ),
      ),
    );
    return onTap == null ? card : PressScale(child: card);
  }
}
