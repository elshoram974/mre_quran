import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../core/layout/adaptive_layout.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_glass_bar.dart';
import '../../core/widgets/app_page_scaffold.dart';
import 'expanding_nav_bar.dart';
import 'expanding_nav_rail.dart';
import 'shell_destination.dart';

/// iOS chrome: liquid glass app bar and floating glass tab bar or rail.
/// Everything is glass, the side rail of an iPad included.
class GlassShell extends StatelessWidget {
  /// Creates the glass shell around [child].
  const GlassShell({
    super.key,
    required this.bottomBar,
    required this.destinations,
    required this.index,
    required this.onSelected,
    required this.child,
    this.showAppBar = true,
    this.loading = false,
    this.actions = const [],
    this.showNavigation = true,
    this.overContent = false,
  });

  /// Whether the tabs sit in a floating bar at the bottom rather than in a
  /// rail ([ShellNavigation.bottomBarIn]).
  final bool bottomBar;

  /// Destinations to show.
  final List<ShellDestination> destinations;

  /// Selected destination index.
  final int index;

  /// Called when a destination is chosen.
  final ValueChanged<int> onSelected;

  /// Page content.
  final Widget child;

  /// Whether the shell draws its own app bar. The Mushaf tab draws its own.
  final bool showAppBar;

  /// Whether the tab is drawn inert while its data loads; the bar then says
  /// so with [AppBarLoading].
  final bool loading;

  /// The tab's own buttons at the end of the app bar.
  final List<Widget> actions;

  /// Whether the tab bar or rail is shown. False in immersive reading.
  final bool showNavigation;

  /// Whether the rail lies over the page (the Mushaf) instead of beside it.
  /// The keyboard then lies over it too, without resizing it.
  final bool overContent;

  /// The Mushaf lays out its pages, one or two, from the whole window; other
  /// pages keep to a readable column.
  double get _contentWidth =>
      overContent ? double.infinity : AppTokens.contentMaxWidth;

  @override
  Widget build(BuildContext context) {
    final beside = ExpandingNavRail.labelsBesideAt(
      MediaQuery.sizeOf(context).width,
    );
    return Material(
      type: MaterialType.transparency,
      child: GlassScaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        // The keyboard lies over the Mushaf and never resizes it (see
        // MaterialShell).
        resizeToAvoidBottomInset: !overContent,
        // The bar brings its own scroll edge effect.
        topEdgeFade: false,
        appBar: showAppBar
            ? AppGlassBar(
                title: destinations[index].label,
                actions: loading || actions.isNotEmpty
                    ? [if (loading) const AppBarLoading(), ...actions]
                    : null,
              )
            : null,
        bottomBar: bottomBar
            ? _CenteredBar(
                shown: showNavigation,
                // The chosen tab's name beside its icon, as on Android: the
                // glass tab bar can only put it under.
                child: ExpandingNavBar(
                  index: index,
                  onSelected: onSelected,
                  destinations: destinations,
                  overText: overContent,
                ),
              )
            : null,
        body: GlassInsetBody(
          compact: bottomBar && showNavigation,
          hasAppBar: showAppBar,
          child: bottomBar
              ? ContentContainer(maxWidth: _contentWidth, child: child)
              : RailLayout(
                  rail: ExpandingNavRail(
                    index: index,
                    onSelected: onSelected,
                    destinations: destinations,
                    labelsBeside: beside,
                  ),
                  railWidth: ExpandingNavRail.widthOf(
                    context,
                    destinations,
                    labelsBeside: beside,
                  ),
                  shown: showNavigation,
                  overContent: overContent,
                  child: ContentContainer(
                    maxWidth: _contentWidth,
                    child: child,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Keeps a floating bar a thumb's reach wide on a tablet instead of stretching
/// it across the whole window. It reports the bar's own height, which the glass
/// scaffold reads to keep the page clear of it.
class _CenteredBar extends StatelessWidget implements PreferredSizeWidget {
  const _CenteredBar({required this.shown, required this.child});

  /// Whether the bar shows; it slides away while the reader hides its bars.
  final bool shown;

  final Widget child;

  @override
  Size get preferredSize => const Size.fromHeight(
    AppTokens.floatingBarHeight + AppTokens.floatingBarGap,
  );

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: ShellNavigation.bottomBarMaxWidth,
      ),
      child: NavigationAppear(
        shown: shown,
        from: const Offset(0, 1.3),
        child: child,
      ),
    ),
  );
}
