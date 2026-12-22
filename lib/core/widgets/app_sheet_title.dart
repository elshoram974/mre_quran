import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_star.dart';

/// The heading of a sheet: its glyph on the app's star (or a small star before
/// the title when it has no glyph, as a heading with buttons at its end does,
/// whose words need the room), the title, a line under it, and whatever stands
/// at its end. Every sheet of the app heads itself with this.
class AppSheetTitle extends StatelessWidget {
  /// Creates a heading saying [title].
  const AppSheetTitle(
    this.title, {
    super.key,
    this.icon,
    this.subtitle,
    this.trailing,
  });

  /// What the sheet is.
  final String title;

  /// The glyph on the star.
  final IconData? icon;

  /// A line under the title.
  final String? subtitle;

  /// Stands at the end of the heading, such as a button.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppTokens.spaceHairline,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: theme.textTheme.titleLarge),
        ),
        if (subtitle case final subtitle?)
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
      ],
    );
    return Row(
      // Only as wide as it needs beside other things, as in a Wrap; the whole
      // row when something stands at its end.
      mainAxisSize: trailing == null ? MainAxisSize.min : MainAxisSize.max,
      spacing: AppTokens.spaceMedium,
      children: [
        if (icon case final icon?)
          AppStarMedallion(icon, size: AppTokens.badgeMedium)
        else
          ExcludeSemantics(
            child: AppStar(size: AppTokens.iconSmall, fill: scheme.primary),
          ),
        if (trailing == null)
          Flexible(child: words)
        else
          Expanded(child: words),
        ?trailing,
      ],
    );
  }
}
