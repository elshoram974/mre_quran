import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_card.dart';
import 'app_icon_badge.dart';
import 'press_scale.dart';

/// One action of an [AppActionStrip].
class AppStripAction {
  /// Creates an action labelled [label] that runs [onTap].
  const AppStripAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  /// The glyph, drawn in an [AppIconBadge].
  final IconData icon;

  /// What the action does, under the glyph.
  final String label;

  /// Runs the action; null when it cannot be done now (nothing to undo): it
  /// is then dimmed, and screen readers hear it as unavailable.
  final VoidCallback? onTap;

  /// Whether what it toggles is on (a bookmark that is set): its badge is
  /// then the solid accent, and screen readers hear it as selected.
  final bool selected;
}

/// The few actions used most, side by side in one card, each a badge over its
/// label: the quick row at the top of an actions sheet, above the longer
/// rows.
///
/// The actions share the width equally and are equally tall, so a label that
/// wraps (large text, a narrow phone) never leaves its neighbours short. The
/// first action is at the start, so in Arabic it is on the right.
class AppActionStrip extends StatelessWidget {
  /// Creates a strip of [actions].
  const AppActionStrip({super.key, required this.actions});

  /// The actions, in reading order.
  final List<AppStripAction> actions;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsetsDirectional.all(AppTokens.tagGap),
    // Only plain Material widgets inside, so measuring their height first is
    // safe and cheap.
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final action in actions) Expanded(child: _Action(action)),
        ],
      ),
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.action);

  final AppStripAction action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppTokens.radiusField);
    return Semantics(
      button: true,
      // Said only when it cannot be done: the others are as they were.
      enabled: action.onTap == null ? false : null,
      selected: action.selected,
      child: Opacity(
        opacity: action.onTap == null ? AppTokens.inertOpacity : 1,
        child: PressScale(
          child: Material(
            type: MaterialType.transparency,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: action.onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppTokens.minTarget,
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppTokens.spaceHairline,
                    vertical: AppTokens.spaceSnug,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppIconBadge(action.icon, emphasized: action.selected),
                      const SizedBox(height: AppTokens.spaceSmall),
                      Text(
                        action.label,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
