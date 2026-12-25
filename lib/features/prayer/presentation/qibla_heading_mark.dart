import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../application/compass_provider.dart';
import '../domain/magnetic_field.dart';

/// Which way the phone is held, on a north-up map: a beam from the person's
/// point toward where the top of the screen points, to be turned until it
/// lies along the line to the Kaaba. Nothing without a compass, or where one
/// cannot be trusted.
///
/// A direction on a map is the same in every language, so this is drawn with
/// physical angles on purpose.
class QiblaHeadingMark extends ConsumerWidget {
  /// Creates the mark.
  const QiblaHeadingMark({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heading = ref.watch(compassHeadingProvider);
    final blackout = ref.watch(
      magneticFieldProvider.select(
        (field) => field?.zone == CompassZone.blackout,
      ),
    );
    if (heading == null || blackout) return const SizedBox.shrink();
    return RepaintBoundary(
      child: Transform.rotate(
        angle: heading * math.pi / 180,
        child: CustomPaint(
          size: const Size.square(AppTokens.mapHeadingSize),
          painter: _BeamPainter(Theme.of(context).colorScheme.primary),
        ),
      ),
    );
  }
}

/// A fan of light opening up the screen from the middle.
class _BeamPainter extends CustomPainter {
  const _BeamPainter(this.color);

  final Color color;

  /// How wide the fan opens.
  static const double _sweep = math.pi / 3;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final bounds = Rect.fromCircle(center: centre, radius: size.width / 2);
    canvas.drawArc(
      bounds,
      -math.pi / 2 - _sweep / 2,
      _sweep,
      true,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.7), color.withValues(alpha: 0)],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_BeamPainter oldDelegate) => oldDelegate.color != color;
}
