import 'dart:math' as math;

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/layout/adaptive_layout.dart';
import '../../core/theme/app_glass.dart';
import '../../core/theme/app_platform.dart';
import '../../core/theme/app_surface_style.dart';
import '../../core/theme/app_tokens.dart';
import 'shell_destination.dart';

/// The side rail of a wide window, the phone's floating bar stood on end. On
/// most wide windows only the chosen destination names itself, under its icon,
/// which suits a rail; on a large screen ([labelsBeside]) every destination
/// shows its name beside its icon, and the chosen one is a chip. Liquid glass on iOS (under the icon, the
/// glass segmented control stood upright, with its glass indicator), a raised
/// surface elsewhere. It floats, so it comes and goes beside the Mushaf
/// without moving it.
class ExpandingNavRail extends StatelessWidget {
  /// Creates the rail for [destinations] with [index] selected.
  const ExpandingNavRail({
    super.key,
    required this.destinations,
    required this.index,
    required this.onSelected,
    this.labelsBeside = false,
  });

  /// Destinations to show, in order.
  final List<ShellDestination> destinations;

  /// Selected destination.
  final int index;

  /// Called when a destination is tapped.
  final ValueChanged<int> onSelected;

  /// Whether every destination's name goes beside its icon (a large screen)
  /// rather than the chosen one's under it.
  final bool labelsBeside;

  /// Whether a window [width] wide puts the names beside the icons.
  static bool labelsBesideAt(double width) =>
      width >= ShellNavigation.railLabelsBesideMinWidth;

  /// The rail's inner padding.
  static const double _padding = AppTokens.spaceSmall;

  /// Room on each side of an item's content.
  static const double _itemPadding = AppTokens.navItemPadding;

  /// Room between an icon and its label.
  static const double _gap = AppTokens.spaceSmall;

  /// How tall an item is when its name goes under its icon.
  static const double _stackedExtent = AppTokens.navRailItemExtent;

  /// The rail keeps one width whichever destination is chosen: room for the
  /// widest name, beside or under its icon, at the text size the rail allows.
  static double widthOf(
    BuildContext context,
    List<ShellDestination> destinations, {
    required bool labelsBeside,
  }) {
    final style = labelsBeside
        ? Theme.of(context).textTheme.labelLarge
        : Theme.of(context).textTheme.labelMedium;
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: AppTokens.navMaxTextScale);
    var widest = 0.0;
    for (final destination in destinations) {
      final painter = TextPainter(
        text: TextSpan(text: destination.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    widest = widest.ceilToDouble();
    return labelsBeside
        ? 2 * _padding + 2 * _itemPadding + AppTokens.iconMedium + _gap + widest
        : 2 * _padding +
              2 * AppTokens.spaceSmall +
              (widest > AppTokens.minTarget ? widest : AppTokens.minTarget);
  }

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppTokens.motionMedium;
    final width = widthOf(context, destinations, labelsBeside: labelsBeside);
    final scheme = Theme.of(context).colorScheme;
    final glass = context.isCupertino && useNavigationGlass(context);
    if (glass && !labelsBeside) {
      // The glass control upright: its indicator slides with the native
      // liquid glass physics; the chosen tab shows its name under its icon.
      return SizedBox(
        width: width,
        // A short window scrolls the destinations instead of overflowing.
        child: SingleChildScrollView(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppTokens.navMaxTextScale,
            child: GlassSegmentedControl(
              direction: Axis.vertical,
              height: width,
              segmentExtent: _stackedExtent,
              useOwnLayer: true,
              quality: GlassQuality.premium,
              settings: navigationGlass(scheme),
              borderRadius: width / 2,
              // The chip of the phone's bar, so the chosen name reads in
              // every theme.
              indicatorColor: scheme.primaryContainer,
              selectedIconColor: scheme.onPrimaryContainer,
              unselectedIconColor: scheme.onSurfaceVariant,
              selectedTextStyle: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
              segments: [
                for (final (i, destination) in destinations.indexed)
                  GlassSegment(
                    icon: Icon(
                      i == index ? destination.activeIcon : destination.icon,
                    ),
                    label: i == index ? destination.label : null,
                    semanticLabel: destination.label,
                  ),
              ],
              selectedIndex: index,
              onSegmentSelected: (i) {
                if (i != index) onSelected(i);
              },
            ),
          ),
        ),
      );
    }
    final items = Padding(
      padding: const EdgeInsets.all(_padding),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // A short window (a phone on its side, a title above) draws the
          // items closer, so the chosen one and its name stay whole.
          final compact =
              !labelsBeside &&
              constraints.maxHeight < destinations.length * _stackedExtent;
          return SingleChildScrollView(
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: AppTokens.navMaxTextScale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < destinations.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppTokens.spaceTiny),
                    _RailItem(
                      destination: destinations[i],
                      selected: i == index,
                      beside: labelsBeside,
                      compact: compact,
                      duration: duration,
                      onTap: () {
                        if (i != index) onSelected(i);
                      },
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
    final radius = labelsBeside ? AppTokens.floatingBarHeight / 2 : width / 2;
    if (glass) {
      return SizedBox(
        width: width,
        child: GlassContainer(
          useOwnLayer: true,
          quality: GlassQuality.premium,
          settings: navigationGlass(scheme),
          shape: LiquidRoundedSuperellipse(borderRadius: radius),
          child: Material(type: MaterialType.transparency, child: items),
        ),
      );
    }
    final surfaces = AppSurfaceStyle.of(context);
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: surfaces.raised,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: surfaces.hairline),
        boxShadow: surfaces.floatingShadow,
      ),
      child: items,
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.destination,
    required this.selected,
    required this.beside,
    required this.compact,
    required this.duration,
    required this.onTap,
  });

  final ShellDestination destination;
  final bool selected;
  final bool beside;
  final bool compact;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final icon = Icon(
      selected ? destination.activeIcon : destination.icon,
      color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
    );
    Widget label(TextStyle? style) => Text(
      destination.label,
      maxLines: 1,
      overflow: TextOverflow.fade,
      softWrap: false,
      textAlign: TextAlign.center,
      style: style?.copyWith(
        color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      // The node replaces its children's semantics, so it carries the tap.
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        constraints: BoxConstraints(
          minHeight: beside
              ? AppTokens.navChipHeight
              : compact
              ? AppTokens.minTarget
              : ExpandingNavRail._stackedExtent - AppTokens.spaceSmall,
        ),
        decoration: ShapeDecoration(
          color: selected
              ? scheme.primaryContainer
              : scheme.primaryContainer.withValues(alpha: 0),
          shape: beside
              ? const StadiumBorder()
              : RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusField),
                ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: beside
                ? const StadiumBorder()
                : RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusField),
                  ),
            onTap: onTap,
            child: Padding(
              padding: beside
                  ? const EdgeInsetsDirectional.symmetric(
                      horizontal: ExpandingNavRail._itemPadding,
                      vertical: ExpandingNavRail._itemPadding,
                    )
                  : EdgeInsetsDirectional.symmetric(
                      horizontal: AppTokens.spaceTiny,
                      vertical: compact
                          ? AppTokens.spaceTiny
                          : AppTokens.spaceSmall,
                    ),
              child: beside
                  ? Row(
                      children: [
                        icon,
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: ExpandingNavRail._gap,
                            ),
                            child: label(theme.textTheme.labelLarge),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        icon,
                        if (selected) ...[
                          const SizedBox(height: AppTokens.labelGap),
                          label(theme.textTheme.labelMedium),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Slides the shell's bar or rail in from its edge and out again, so it comes
/// and goes with the reader's own bars instead of popping.
class NavigationAppear extends StatelessWidget {
  /// Shows [child] when [shown], slid away by [from] (a fraction of its size)
  /// otherwise.
  const NavigationAppear({
    super.key,
    required this.shown,
    required this.from,
    required this.child,
  });

  /// Whether the bar is showing.
  final bool shown;

  /// Where it goes when hidden.
  final Offset from;

  /// The bar.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return IgnorePointer(
      ignoring: !shown,
      child: ExcludeSemantics(
        excluding: !shown,
        child: AnimatedSlide(
          offset: shown ? Offset.zero : from,
          duration: duration,
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: shown ? 1 : 0,
            duration: duration,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A wide or short window's layout: the content, and the rail floating at
/// its start edge, inside the system's own column where there is one there
/// ([railInSystemColumn]). On most pages the content keeps clear of the rail; over
/// the Mushaf ([overContent]) the rail floats and the page keeps its size, so
/// the rail coming and going never moves the text. The rail's room is
/// published to the page ([ChromeSideRoom]), which starts its own floating
/// controls past it.
class RailLayout extends StatelessWidget {
  /// Lays out [child] with [rail] at one side.
  const RailLayout({
    super.key,
    required this.rail,
    required this.railWidth,
    required this.shown,
    required this.overContent,
    required this.child,
  });

  /// The rail.
  final Widget rail;

  /// Its width, from [ExpandingNavRail.widthOf].
  final double railWidth;

  /// Whether the rail is showing (not in immersive reading).
  final bool shown;

  /// Whether the rail lies over the content instead of beside it.
  final bool overContent;

  /// The page.
  final Widget child;

  /// Room between the rail and the window's edges.
  static const double margin = AppTokens.spaceMedium;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // A phone on its side has its notch or cutout at one side: the rail keeps
    // clear of it. The system's column is not a cutout: the rail stands in it,
    // at the window's edge, under the status items.
    final inColumn = railInSystemColumn(context);
    final inset = sideInsets(context).start;
    final room = railWidth + 2 * margin;
    // In the column it keeps the same room from the window's edge, even where
    // that makes it wider than the column.
    final start = inColumn ? margin : inset + margin;
    // What the rail takes of the window at its side, its inset included.
    final taken = inColumn ? math.max(inset, room) : inset + room;
    return Stack(
      children: [
        // One structure whatever the tab, so the branches keep their state.
        Positioned.fill(
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: overContent ? 0 : taken),
            // Beside the rail, the rail keeps the page clear of the inset at
            // its side; the page keeps only the other one.
            child: MediaQuery.removePadding(
              context: context,
              removeLeft: !overContent && !rtl,
              removeRight: !overContent && rtl,
              child: overContent
                  ? ChromeSideRoom(room: taken - inset, child: child)
                  : child,
            ),
          ),
        ),
        PositionedDirectional(
          start: start,
          top: padding.top + margin,
          bottom: padding.bottom + margin,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: NavigationAppear(
              shown: shown,
              // Out past its own edge: the left one in English and the right
              // one in Arabic.
              from: Offset(rtl ? 1.3 : -1.3, 0),
              child: rail,
            ),
          ),
        ),
      ],
    );
  }
}
