import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

enum WindowSize {
  compact,
  medium,
  expanded;

  static WindowSize fromWidth(double width) => switch (width) {
    < 600 => compact,
    < 840 => medium,
    _ => expanded,
  };
}

/// How the app shell lets people move between tabs, from the window alone.
///
/// A bottom bar up to 839 wide, which covers phones and a portrait iPad (820):
/// a rail beside the content would eat a tenth of a tall page and push the
/// thumb to the far edge. The rail starts where there is room for it beside two
/// pages, and spells out its labels only on the widest windows. A short window
/// (a phone on its side) gets the rail at any width: a bar at its foot, with
/// the reader's controls above it, would cover half of what there is to see.
extension ShellNavigation on WindowSize {
  /// Whether tabs sit in a floating bar at the bottom of a [window] rather
  /// than in a rail.
  static bool bottomBarIn(Size window) =>
      WindowSize.fromWidth(window.width) != WindowSize.expanded &&
      window.height >= shortWindowHeight;

  /// Below this height a window is short (Material's compact height): its
  /// tabs go in the rail.
  static const double shortWindowHeight = 480;

  /// Widest a floating bar grows; wider windows centre it instead of stretching.
  static const double bottomBarMaxWidth = 560;

  /// Window width from which the rail's chosen tab shows its label beside its
  /// icon (a large screen); narrower rails put it under the icon.
  static const double railLabelsBesideMinWidth = 1200;
}

/// Keeps a page's content to a readable column on a wide window, centred.
class ContentContainer extends StatelessWidget {
  /// Centres [child] in a column at most [maxWidth] wide.
  const ContentContainer({
    super.key,
    this.maxWidth = AppTokens.contentMaxWidth,
    required this.child,
  });

  /// Widest the column grows. The shell passes infinity for the Mushaf, which
  /// lays out its own pages from the whole window.
  final double maxWidth;

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// Room the shell's rail takes at one side of a page that runs under it (the
/// Mushaf), past the system's own inset at that side. Such a page starts its
/// own floating controls past it, so none lies under the rail.
class ChromeSideRoom extends InheritedWidget {
  /// Publishes [room], at the end edge when [atEnd], to [child].
  const ChromeSideRoom({
    super.key,
    required this.room,
    this.atEnd = false,
    required super.child,
  });

  /// The room, in logical pixels.
  final double room;

  /// Whether the rail stands at the end edge ([railStandsAtEnd]).
  final bool atEnd;

  /// The room published above [context], at the side the rail stands; zero
  /// where nothing lies over the page's sides.
  static EdgeInsetsDirectional of(BuildContext context) {
    final side = context.dependOnInheritedWidgetOfExactType<ChromeSideRoom>();
    if (side == null) return EdgeInsetsDirectional.zero;
    return side.atEnd
        ? EdgeInsetsDirectional.only(end: side.room)
        : EdgeInsetsDirectional.only(start: side.room);
  }

  @override
  bool updateShouldNotify(ChromeSideRoom old) =>
      old.room != room || old.atEnd != atEnd;
}

/// Whether the shell's rail stands at the end edge instead of the start one.
///
/// It does where the system keeps a column of its own down the start edge of a
/// large window, as an unfolded iPhone Duo does for its status bar in Arabic:
/// the column and the rail's room then stand one at each side of the page,
/// which stays in the middle (D-156). A notch or a camera cutout is too narrow
/// to count, and moves nothing.
bool railStandsAtEnd(BuildContext context) {
  final sides = sideInsets(context);
  return WindowSize.fromWidth(MediaQuery.sizeOf(context).shortestSide) !=
          WindowSize.compact &&
      sides.start - sides.end >= AppTokens.systemColumnMinWidth;
}

/// The system's insets at the start and end edges, in the reading direction:
/// a notch, the Dynamic Island or a cutout when a phone lies on its side.
EdgeInsetsDirectional sideInsets(BuildContext context) {
  final padding = MediaQuery.paddingOf(context);
  return switch (Directionality.of(context)) {
    TextDirection.rtl => EdgeInsetsDirectional.only(
      start: padding.right,
      end: padding.left,
    ),
    TextDirection.ltr => EdgeInsetsDirectional.only(
      start: padding.left,
      end: padding.right,
    ),
  };
}

/// Scroll padding for pages inside the glass shell.
///
/// Adds the width-based gutter and the system and floating-bar insets that the
/// shell publishes through [MediaQuery.paddingOf], the side ones included:
/// padding given to a scroll view turns off its own safe area.
EdgeInsetsDirectional pagePadding(BuildContext context) {
  final padding = MediaQuery.paddingOf(context);
  final sides = sideInsets(context);
  final gutter =
      WindowSize.fromWidth(MediaQuery.sizeOf(context).width) ==
          WindowSize.compact
      ? AppTokens.gutterCompact
      : AppTokens.gutterWide;
  return EdgeInsetsDirectional.fromSTEB(
    gutter + sides.start,
    padding.top + AppTokens.pageEdge,
    gutter + sides.end,
    padding.bottom + AppTokens.pageEdge,
  );
}
