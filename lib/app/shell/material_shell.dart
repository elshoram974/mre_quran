import 'package:material_ui/material_ui.dart';

import '../../core/layout/adaptive_layout.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_page_scaffold.dart';
import 'expanding_nav_bar.dart';
import 'expanding_nav_rail.dart';
import 'shell_destination.dart';

/// Android chrome: Material 3 top app bar, and the floating bar or rail.
class MaterialShell extends StatelessWidget {
  /// Creates the Material shell around [child].
  const MaterialShell({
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
    return Scaffold(
      // The tab bar floats; every page runs under it and keeps clear of it
      // through the bottom padding the Scaffold publishes.
      extendBody: true,
      // The keyboard lies over the Mushaf, as its sheets do, and never
      // resizes it: shrinking the window at every frame of the keyboard
      // would lay its pages out again each time, even under a page pushed
      // over it, such as the search.
      resizeToAvoidBottomInset: !overContent,
      appBar: showAppBar
          ? AppBar(
              title: Text(destinations[index].label),
              actions: actions,
              // Stacked behind the toolbar, so the title does not move.
              flexibleSpace: loading ? const AppBarLoading() : null,
            )
          : null,
      body: bottomBar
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
              child: ContentContainer(maxWidth: _contentWidth, child: child),
            ),
      // Kept while the reader hides its bars, and slid away instead, so it
      // comes and goes with them.
      bottomNavigationBar: bottomBar
          ? Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ShellNavigation.bottomBarMaxWidth,
                ),
                child: NavigationAppear(
                  shown: showNavigation,
                  from: const Offset(0, 1.3),
                  child: ExpandingNavBar(
                    index: index,
                    onSelected: onSelected,
                    destinations: destinations,
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
