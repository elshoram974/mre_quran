import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_icon_badge.dart';

/// Shared on/off row. Uses the platform switch (Cupertino on iOS, Material 3 on
/// Android) with the app's colour roles so both match the theme.
class AppSwitchTile extends StatelessWidget {
  /// Creates a switch row.
  const AppSwitchTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.icon,
  });

  /// Whether the switch is on.
  final bool value;

  /// Called with the new value. Null makes the row inert and greyed out.
  final ValueChanged<bool>? onChanged;

  /// Row title.
  final String title;

  /// Optional description under the title.
  final String? subtitle;

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final badge = icon == null
        ? null
        : AppIconBadge(icon!, size: AppIconBadgeSize.small);
    // With large text the badge and the switch go above the words, which
    // take the whole row, as the navigation tiles do.
    if (MediaQuery.textScalerOf(context).scale(1) >= AppTokens.stackTextScale) {
      final theme = Theme.of(context);
      final off = onChanged == null;
      return MergeSemantics(
        child: InkWell(
          onTap: off ? null : () => onChanged!(!value),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppTokens.cardPadding,
              vertical: AppTokens.spaceSmall,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ?badge,
                    const Spacer(),
                    Switch.adaptive(
                      value: value,
                      onChanged: onChanged,
                      activeTrackColor: scheme.primary,
                      inactiveTrackColor: scheme.surfaceContainerHighest,
                    ),
                  ],
                ),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: off ? theme.disabledColor : null,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: off
                          ? theme.disabledColor
                          : scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    return SwitchListTile.adaptive(
      value: value,
      onChanged: onChanged,
      activeTrackColor: scheme.primary,
      inactiveTrackColor: scheme.surfaceContainerHighest,
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      secondary: badge,
    );
  }
}
