import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_icon_badge.dart';

/// An on/off row with settings folded under it. The switch alone turns it on
/// and off; a tap anywhere else opens or closes the settings. Which rows are
/// open is the page's to keep, so it starts folded each time the page does.
class AppFoldSwitchTile extends StatelessWidget {
  /// Creates the row over [children].
  const AppFoldSwitchTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    required this.expanded,
    required this.onExpand,
    required this.children,
    this.subtitle,
    this.icon,
  });

  /// Whether the switch is on.
  final bool value;

  /// Called with the switch's new value.
  final ValueChanged<bool> onChanged;

  /// Row title.
  final String title;

  /// Optional description under the title.
  final String? subtitle;

  /// Optional leading icon.
  final IconData? icon;

  /// Whether the settings show.
  final bool expanded;

  /// Called when the row is tapped, with what [expanded] should become.
  final ValueChanged<bool> onExpand;

  /// The settings under the row.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppTokens.motionMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: expanded,
          child: ListTile(
            onTap: () => onExpand(!expanded),
            title: Text(title),
            subtitle: subtitle == null ? null : Text(subtitle!),
            leading: icon == null
                ? null
                : AppIconBadge(icon!, size: AppIconBadgeSize.small),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: duration,
                  child: Icon(
                    Icons.expand_more_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSmall),
                // Named, as it stands apart from the row's words.
                MergeSemantics(
                  child: Semantics(
                    label: title,
                    child: Switch.adaptive(
                      value: value,
                      onChanged: onChanged,
                      activeTrackColor: scheme.primary,
                      inactiveTrackColor: scheme.surfaceContainerHighest,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: duration,
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.topCenter,
          child: expanded
              ? Column(children: children)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
