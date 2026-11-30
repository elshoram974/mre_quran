import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// A small ring that fills with the accent as [value] goes from 0 to 1, for
/// how much of something is done or had, such as how much of a reading is on
/// the phone. It holds an optional [child] in its middle.
///
/// It is drawn once, not animated, so it costs nothing while it shows. It
/// fills from the top, the way the text runs; a whole ring is filled solid.
class AppProgressRing extends StatelessWidget {
  /// Creates a ring showing [value], 0–1, [size] across.
  const AppProgressRing({
    super.key,
    required this.value,
    this.size = AppTokens.badgeSmall,
    this.child,
    this.semanticsLabel,
  });

  /// How far the ring is filled, 0–1.
  final double value;

  /// Its width and height.
  final double size;

  /// What it holds in its middle, such as an icon.
  final Widget? child;

  /// What a screen reader says for it; nothing when null.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final full = value >= 1;
    final ring = SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          value: value.clamp(0, 1),
          track: scheme.surfaceContainerHighest,
          fill: scheme.primary,
          solid: full ? scheme.primary : null,
          stroke: math.max(AppTokens.spaceHairline, size / 9),
          rtl: Directionality.of(context) == TextDirection.rtl,
        ),
        child: child == null
            ? null
            : Center(
                child: IconTheme.merge(
                  data: IconThemeData(
                    size: size * 0.5,
                    color: full ? scheme.onPrimary : scheme.primary,
                  ),
                  child: child!,
                ),
              ),
      ),
    );
    if (semanticsLabel == null) return ExcludeSemantics(child: ring);
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: ring,
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.value,
    required this.track,
    required this.fill,
    required this.solid,
    required this.stroke,
    required this.rtl,
  });

  final double value;
  final Color track;
  final Color fill;
  final Color? solid;
  final double stroke;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    if (solid case final solid?) {
      canvas.drawCircle(center, size.shortestSide / 2, Paint()..color = solid);
      return;
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, line..color = track);
    if (value <= 0) return;
    // A sliver still shows, so a little is never drawn as nothing.
    final sweep = 2 * math.pi * math.max(value, 0.03);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      // Clockwise in a left-to-right language, the other way in Arabic.
      rtl ? -sweep : sweep,
      false,
      line..color = fill,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.track != track ||
      old.fill != fill ||
      old.solid != solid ||
      old.stroke != stroke ||
      old.rtl != rtl;
}
