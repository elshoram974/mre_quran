import 'package:material_ui/material_ui.dart';

import '../fallback_assets/art_colors.dart';
import '../fallback_assets/fallback_art.dart';
import '../theme/app_tokens.dart';
import 'app_art.dart';
import 'app_card.dart';

/// The colour behind a picture, one for each kind of thing it leads to.
enum ArtDisc {
  /// The prayer and what serves it.
  prayer(ArtColors.discPrayer, ArtColors.discPrayerDark),

  /// Remembrance and supplication.
  dhikr(ArtColors.discDhikr, ArtColors.discDhikrDark),

  /// Learning and occasions.
  learning(ArtColors.discLearning, ArtColors.discLearningDark);

  const ArtDisc(this._light, this._dark);

  final Color _light;
  final Color _dark;

  /// The colour in a theme of [brightness].
  Color of(Brightness brightness) =>
      brightness == Brightness.dark ? _dark : _light;
}

/// A tile of a grid, the whole of it a button: a picture over a name. Every
/// grid that leads somewhere uses it; rows of a list keep a line icon.
class AppArtTile extends StatelessWidget {
  /// Creates a tile.
  const AppArtTile({
    super.key,
    required this.asset,
    required this.draw,
    required this.disc,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.spoken,
  });

  /// The compiled picture to show.
  final String asset;

  /// The same picture, drawn.
  final ArtDrawing draw;

  /// The colour behind it.
  final ArtDisc disc;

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
            AppArt(
              asset: asset,
              draw: draw,
              disc: disc.of(theme.brightness),
              size: AppTokens.badgeLarge,
            ),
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
