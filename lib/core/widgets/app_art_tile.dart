import 'package:material_ui/material_ui.dart';

import '../fallback_assets/fallback_art.dart';
import '../theme/app_tokens.dart';
import 'app_art.dart';
import 'app_card.dart';

/// A tile of a grid, the whole of it a button: a picture over a name. Every
/// grid that leads somewhere uses it; rows of a list keep a line icon.
class AppArtTile extends StatelessWidget {
  /// Creates a tile.
  const AppArtTile({
    super.key,
    required this.asset,
    required this.draw,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.spoken,
  });

  /// The compiled picture to show.
  final String asset;

  /// The same picture, drawn.
  final ArtDrawing draw;

  /// The name under the picture.
  final String label;

  /// A smaller line under the name.
  final String? subtitle;

  /// What a screen reader says, where [label] is not enough.
  final String? spoken;

  /// Called on tap.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: spoken ?? [label, ?subtitle].join(', '),
      // The node replaces its children's semantics, so it carries the tap.
      onTap: onTap,
      excludeSemantics: true,
      child: AppCard(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppTokens.spaceSmall,
          vertical: AppTokens.spaceMedium,
        ),
        onTap: onTap,
        child: Column(
          children: [
            AppArt(asset: asset, draw: draw, size: AppTokens.badgeLarge),
            const SizedBox(height: AppTokens.spaceSmall),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge,
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
