import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// The floating iOS bar of a page: a [GlassAppBar] over its scroll edge
/// effect. What scrolls under the bar fades into the page's paper, so the
/// title and the buttons are always readable (`docs/DECISIONS.md` D-139).
///
/// Give it to a `GlassScaffold` with `topEdgeFade: false`: the kit's own fade
/// is all but clear by the middle of the bar. The Mushaf has no such bar, so
/// nothing is laid over the Quran's text.
class AppGlassBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates a bar titled [title].
  const AppGlassBar({
    super.key,
    required this.title,
    this.leading,
    this.actions,
  });

  /// Bar title.
  final String title;

  /// The button before the title.
  final Widget? leading;

  /// The buttons after the title.
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(AppTokens.appBarHeight);

  @override
  Widget build(BuildContext context) => Stack(
    // The fade ends below the bar, within the room a page leaves above its
    // first line (`pagePadding`), so a page at rest is never washed.
    clipBehavior: Clip.none,
    children: [
      const PositionedDirectional(
        top: 0,
        start: 0,
        end: 0,
        bottom: -AppTokens.pageEdge,
        child: IgnorePointer(child: _ScrollEdge()),
      ),
      GlassAppBar(title: Text(title), leading: leading, actions: actions),
    ],
  );
}

/// The page's paper from the top of the screen: solid under the status bar,
/// all but solid down to the bar's foot, then gone over the last
/// [AppTokens.pageEdge].
class _ScrollEdge extends StatelessWidget {
  const _ScrollEdge();

  @override
  Widget build(BuildContext context) {
    final paper = Theme.of(context).scaffoldBackgroundColor;
    final foot = MediaQuery.highContrastOf(context)
        ? 1.0
        : AppTokens.barEdgeOpacity;
    return LayoutBuilder(
      builder: (context, box) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.topCenter,
            end: AlignmentDirectional.bottomCenter,
            colors: [
              paper,
              paper.withValues(alpha: foot),
              paper.withValues(alpha: 0),
            ],
            stops: [0, 1 - AppTokens.pageEdge / box.maxHeight, 1],
          ),
        ),
      ),
    );
  }
}
