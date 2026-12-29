import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_tokens.dart';
import 'app_card.dart';

/// One thing that can be done with what is picked.
class AppSelectionAction {
  /// Creates the action.
  const AppSelectionAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.key,
    this.destructive = false,
  });

  /// Its button's key.
  final Key? key;

  /// What it does, drawn.
  final IconData icon;

  /// What it does, said.
  final String label;

  /// Does it; null while it cannot be done.
  final VoidCallback? onPressed;

  /// Whether something is lost by it.
  final bool destructive;
}

/// The bar that floats at the foot of a page while things are picked: a way
/// out, how many, «تحديد الكل» and what can be done with them.
class AppSelectionBar extends StatelessWidget {
  /// Creates the bar.
  const AppSelectionBar({
    super.key,
    required this.title,
    required this.onCancel,
    required this.actions,
    this.onSelectAll,
    this.cancelKey,
  });

  /// How many are picked, said.
  final String title;

  /// Ends the picking.
  final VoidCallback onCancel;

  /// Picks everything; null where there is no such thing.
  final VoidCallback? onSelectAll;

  /// What can be done with what is picked.
  final List<AppSelectionAction> actions;

  /// The key of the way out.
  final Key? cancelKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    ButtonStyle style(AppSelectionAction action) => FilledButton.styleFrom(
      minimumSize: const Size(0, AppTokens.minTarget),
      backgroundColor: action.destructive ? theme.colorScheme.error : null,
      foregroundColor: action.destructive ? theme.colorScheme.onError : null,
    );
    return Semantics(
      container: true,
      liveRegion: true,
      child: AppCard(
        padding: const EdgeInsetsDirectional.all(AppTokens.spaceSmall),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  key: cancelKey,
                  tooltip: l10n.playlistCancel,
                  onPressed: onCancel,
                  icon: const Icon(Icons.close_rounded),
                ),
                const SizedBox(width: AppTokens.spaceSmall),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                if (onSelectAll != null)
                  Flexible(
                    child: TextButton(
                      key: const ValueKey('selection-all'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, AppTokens.minTarget),
                      ),
                      onPressed: onSelectAll,
                      child: Text(l10n.selectAll),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            Row(
              spacing: AppTokens.spaceSmall,
              children: [
                for (final (i, action) in actions.indexed)
                  Expanded(
                    child: i == 0 || action.destructive
                        ? FilledButton.icon(
                            key: action.key,
                            style: style(action),
                            onPressed: action.onPressed,
                            icon: Icon(action.icon),
                            label: Text(action.label),
                          )
                        : FilledButton.tonalIcon(
                            key: action.key,
                            style: style(action),
                            onPressed: action.onPressed,
                            icon: Icon(action.icon),
                            label: Text(action.label),
                          ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A page's content with its selection [bar] floating over the foot while
/// [picking]. The system's back ends the picking before it leaves the page.
class AppSelectionArea extends StatelessWidget {
  /// Creates the area.
  const AppSelectionArea({
    super.key,
    required this.picking,
    required this.onLeave,
    required this.padding,
    required this.bar,
    required this.child,
  });

  /// Whether things are being picked.
  final bool picking;

  /// Ends the picking.
  final VoidCallback onLeave;

  /// The page's padding, which the bar stands within.
  final EdgeInsetsDirectional padding;

  /// The bar, built only while picking.
  final WidgetBuilder bar;

  /// The page's content; it keeps [AppTokens.selectionBarRoom] free at its
  /// foot while picking.
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !picking,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) onLeave();
    },
    child: Stack(
      children: [
        child,
        if (picking)
          PositionedDirectional(
            bottom: padding.bottom,
            start: padding.start,
            end: padding.end,
            child: Builder(builder: bar),
          ),
      ],
    ),
  );
}

/// «تحديد», so picking several is seen and not only found by a long press;
/// «إلغاء» while picking.
class AppSelectButton extends StatelessWidget {
  /// Creates the button.
  const AppSelectButton({
    super.key,
    required this.picking,
    required this.onStart,
    required this.onStop,
  });

  /// Whether things are being picked.
  final bool picking;

  /// Starts picking.
  final VoidCallback onStart;

  /// Ends it.
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextButton.icon(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, AppTokens.minTarget),
      ),
      onPressed: picking ? onStop : onStart,
      icon: Icon(picking ? Icons.close_rounded : Icons.checklist_rounded),
      label: Text(picking ? l10n.playlistCancel : l10n.playlistSelect),
    );
  }
}

/// The tick of a row or card while picking.
class AppPickMark extends StatelessWidget {
  /// Creates the mark.
  const AppPickMark({super.key, required this.picked});

  /// Whether it is picked.
  final bool picked;

  @override
  Widget build(BuildContext context) => Icon(
    picked ? Icons.check_circle_rounded : Icons.circle_outlined,
    color: picked ? Theme.of(context).colorScheme.primary : null,
  );
}
