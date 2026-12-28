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
/// The actions share the width equally, their badges on one line, and are
/// equally tall, so a label that wraps never leaves its neighbours short.
/// Where a word of a label would be cut in two (large text, a narrow phone)
/// they go two to a row instead. The first action is at the start, so in
/// Arabic it is on the right.
class AppActionStrip extends StatelessWidget {
  /// Creates a strip of [actions].
  const AppActionStrip({super.key, required this.actions});

  /// The actions, in reading order.
  final List<AppStripAction> actions;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsetsDirectional.all(AppTokens.tagGap),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final perRow = _wordsFit(context, constraints.maxWidth / actions.length)
            ? actions.length
            : 2;
        return Column(
          children: [
            for (var first = 0; first < actions.length; first += perRow)
              // Only plain Material widgets inside, so measuring their height
              // first is safe and cheap.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = first; i < first + perRow; i++)
                      Expanded(
                        child: i < actions.length
                            ? _Action(actions[i])
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );

  /// Whether every word of every label fits one line of a [width] share.
  bool _wordsFit(BuildContext context, double width) {
    if (actions.length <= 2) return true;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    final style = DefaultTextStyle.of(context).style
        .merge(Theme.of(context).textTheme.labelLarge);
    final room = width - AppTokens.spaceHairline * 2;
    var fits = true;
    for (final word in actions.expand((a) => a.label.split(RegExp(r'\s+')))) {
      painter
        ..text = TextSpan(text: word, style: style)
        ..layout();
      if (painter.width > room) {
        fits = false;
        break;
      }
    }
    painter.dispose();
    return fits;
  }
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
