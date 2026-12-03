import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// The heading of a group that folds away: its title, how many rows it
/// holds when given, and a chevron that turns as it opens and closes.
///
/// A screen reader hears it as a button that is expanded or collapsed.
class AppFoldHeader extends StatelessWidget {
  /// Creates the heading of a group that is [open] or folded.
  const AppFoldHeader({
    super.key,
    required this.title,
    required this.open,
    required this.onToggle,
    this.count,
  });

  /// The group's name.
  final String title;

  /// Whether the group's rows are shown.
  final bool open;

  /// Opens or folds the group.
  final VoidCallback onToggle;

  /// How many rows the group holds, shown beside its name.
  final String? count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final count = this.count;
    return Semantics(
      button: true,
      expanded: open,
      label: count == null ? title : '$title, $count',
      onTap: onToggle,
      excludeSemantics: true,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(AppTokens.radiusField),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
          child: Row(
            children: [
              Flexible(child: Text(title, style: theme.textTheme.titleMedium)),
              if (count != null) ...[
                const SizedBox(width: AppTokens.spaceSmall),
                Text(
                  count,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const Spacer(),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: still ? Duration.zero : AppTokens.motionMedium,
                child: Icon(
                  Icons.expand_more,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
