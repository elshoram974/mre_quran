import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_pin_map.dart';

/// A still map of where [point] is, which a tap opens large: the whole map,
/// and the button on it that says so. [actions] stand on it too, under that
/// button. The same on every page that shows a place (D-234).
class AppMapPreview extends StatelessWidget {
  /// Creates the preview.
  const AppMapPreview({
    super.key,
    required this.point,
    required this.openTooltip,
    required this.onOpen,
    this.actions = const [],
  });

  /// The place; null while it is read, and only the room is kept.
  final MapPoint? point;

  /// What the enlarge button does, in words.
  final String openTooltip;

  /// Opens the map.
  final VoidCallback onOpen;

  /// Other buttons on the map, the last nearest its foot.
  final List<AppMapAction> actions;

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
                      zoom: _zoom,
                    ),
                  ),
                ),
              // A screen reader finds the enlarge button instead.
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: point == null ? null : onOpen,
              ),
              // At the end side: the map maker's logo and credit keep the
              // start of its foot.
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(
                    AppTokens.spaceSmall,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppMapButton(
                        AppMapAction(
                          icon: Icons.open_in_full,
                          tooltip: openTooltip,
                          onPressed: point == null ? null : onOpen,
                        ),
                      ),
                      for (final action in actions) AppMapButton(action),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Zoom that shows a neighbourhood around the place.
  static const double _zoom = 14;
}
