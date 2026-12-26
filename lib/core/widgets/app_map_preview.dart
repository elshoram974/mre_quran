import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_pin_map.dart';

/// A still map of where [point] is, which a tap opens large: the whole map,
/// and the button on it that says so. [actions] stand on it too, at its foot. The same on every page that shows a place (D-234).
class AppMapPreview extends StatelessWidget {
  /// Creates the preview.
  const AppMapPreview({
    super.key,
    required this.point,
    required this.openTooltip,
    required this.onOpen,
    this.actions = const [],
    this.route,
    this.underPin,
    this.zoom = 14,
  });

  /// How close the small map stands: a neighbourhood unless said.
  final double zoom;

  /// The place; null while it is read, and only the room is kept.
  final MapPoint? point;

  /// What the enlarge button does, in words.
  final String openTooltip;

  /// Opens the map.
  final VoidCallback onOpen;

  /// Other buttons on the map, the last nearest its foot.
  final List<AppMapAction> actions;

  /// Lines from the place ([AppPinMap.route]).
  final List<List<MapPoint>> Function(MapPoint from)? route;

  /// Drawn at the place, beneath the pin ([AppPinMap.underPin]).
  final Widget? underPin;

  @override
  Widget build(BuildContext context) {
    final point = this.point;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTokens.radiusField),
      child: SizedBox(
        height: AppTokens.mapPreviewHeight,
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (point != null)
                ExcludeSemantics(
                  child: IgnorePointer(
                    child: AppPinMap.preview(
                      key: ValueKey(point),
                      initial: point,
                      zoom: zoom,
                      route: route,
                      underPin: underPin,
                    ),
                  ),
                ),
              // A screen reader finds the enlarge button instead.
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: point == null ? null : onOpen,
              ),
              // Enlarge at the top, the others at the foot, above the line
              // of the map maker's logo and credit, which stays clear.
              PositionedDirectional(
                top: AppTokens.spaceSmall,
                end: AppTokens.spaceSmall,
                child: AppMapButton(
                  AppMapAction(
                    icon: Icons.open_in_full,
                    tooltip: openTooltip,
                    onPressed: point == null ? null : onOpen,
                  ),
                ),
              ),
              PositionedDirectional(
                bottom: AppTokens.mapCreditClear,
                end: AppTokens.spaceSmall,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppTokens.spaceSmall,
                  children: [
                    for (final action in actions) AppMapButton(action),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
