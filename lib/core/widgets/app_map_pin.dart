import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// The pin over the middle of the map. Its tip, not its centre, is the place:
/// a dot under the tip shows exactly where.
class AppMapPin extends StatelessWidget {
  /// Creates the pin, raised off its dot while [lifted].
  const AppMapPin({super.key, this.lifted = false});

  /// Whether the map is moving under it.
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = scheme.error;
    const dot = 8.0;
    return Stack(
      alignment: AlignmentDirectional.center,
      clipBehavior: Clip.none,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.35),
          ),
          child: const SizedBox.square(dimension: dot),
        ),
        Transform.translate(
          // The pin's tip, rather than its centre, on the camera target at
          // the centre of the map.
          offset: const Offset(0, -AppTokens.minTarget / 2),
          child: AnimatedSlide(
            offset: Offset(
              0,
              lifted ? -AppTokens.mapPinLift / AppTokens.minTarget : 0,
            ),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppTokens.motionPress,
            child: Icon(
              Icons.location_pin,
              size: AppTokens.minTarget,
              color: color,
              shadows: [
                Shadow(
                  blurRadius: 4,
                  color: scheme.shadow.withValues(alpha: 0.35),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
