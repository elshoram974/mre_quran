import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';

/// One recording, or one playlist passage, in the player's list of what it
/// plays: the current one on a tint with a mark.
class PlayerQueueRow extends StatelessWidget {
  /// Creates the row.
  const PlayerQueueRow({
    super.key,
    required this.title,
    required this.current,
    required this.onTap,
    this.detail,
    this.trailing,
  });

  /// What it is.
  final String title;

  /// A smaller line under [title].
  final String? detail;

  /// A short value at the end, such as how long it is.
  final String? trailing;

  /// Whether it is the one being heard.
  final bool current;

  /// Plays it.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final quiet = current
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;
    final spoken = [title, detail, trailing].nonNulls.join(', ');
    return Semantics(
      button: true,
      selected: current,
      label: current
          ? '$spoken, ${l10n.playerQueueCurrent}'
          : l10n.playerQueueJump(spoken),
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppTokens.gutterCompact,
        ),
        child: Material(
          type: current ? MaterialType.canvas : MaterialType.transparency,
          color: current ? scheme.secondaryContainer : null,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(AppTokens.radiusSheet / 2),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppTokens.spaceMedium,
                  vertical: AppTokens.spaceSmall,
                ),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: AppTokens.iconMedium,
                      child: current
                          ? Icon(
                              Icons.graphic_eq_rounded,
                              color: scheme.onSecondaryContainer,
                            )
                          : null,
                    ),
                    const SizedBox(width: AppTokens.spaceMedium),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: current ? FontWeight.w700 : null,
                              color: current
                                  ? scheme.onSecondaryContainer
                                  : null,
                            ),
                          ),
                          if (detail case final detail?)
                            Text(
                              detail,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: quiet,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (trailing case final trailing?) ...[
                      const SizedBox(width: AppTokens.spaceSmall),
                      Text(
                        trailing,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: quiet,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
