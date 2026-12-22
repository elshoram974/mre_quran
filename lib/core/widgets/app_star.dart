import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// The eight-pointed star of the app's icon, two squares with one turned an
/// eighth of a turn, filling [rect]. With [turn] its points are turned, in
/// radians.
Path appStarPath(Rect rect, {double turn = 0}) {
  final centre = rect.center;
  final outer = rect.shortestSide / 2;
  // Where the two squares' sides cross.
  final inner = outer * math.cos(math.pi / 4) / math.cos(math.pi / 8);
  final path = Path();
  for (var point = 0; point < 16; point++) {
    final angle = turn - math.pi / 2 + point * math.pi / 8;
    final radius = point.isEven ? outer : inner;
    final x = centre.dx + radius * math.cos(angle);
    final y = centre.dy + radius * math.sin(angle);
    point == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
  }
  return path..close();
}

/// The star, filled and outlined as asked. It is decoration: hidden from
/// screen readers.
class AppStar extends StatelessWidget {
  /// Creates a star [size] logical pixels across.
  const AppStar({
    super.key,
    required this.size,
    this.fill,
    this.stroke,
    this.strokeWidth = 1.5,
    this.turn = 0,
    this.child,
  });

  /// Width and height of the star.
  final double size;

  /// The colour it is filled with, if any.
  final Color? fill;

  /// The colour of its edge, if any.
  final Color? stroke;

  /// Width of the edge.
  final double strokeWidth;

  /// How far its points are turned, in radians.
  final double turn;

  /// Drawn over the star, at its middle.
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _StarPainter(fill, stroke, strokeWidth, turn),
    child: SizedBox.square(
      dimension: size,
      child: child == null ? null : Center(child: child),
    ),
  );
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.fill, this.stroke, this.strokeWidth, this.turn);

  final Color? fill;
  final Color? stroke;
  final double strokeWidth;
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    final path = appStarPath(
      (Offset.zero & size).deflate(stroke == null ? 0 : strokeWidth / 2),
      turn: turn,
    );
    if (fill case final fill?) canvas.drawPath(path, Paint()..color = fill);
    if (stroke case final stroke?) {
      canvas.drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) =>
      old.fill != fill ||
      old.stroke != stroke ||
      old.strokeWidth != strokeWidth ||
      old.turn != turn;
}

/// What a dialog, a sheet or a medallion is about: the app's accent, or a
/// caution about something that will be lost or will not work.
enum AppTone {
  /// The accent of the theme.
  accent,

  /// The theme's error colours, for a warning.
  caution,
}

/// The glyph of a dialog or a sheet title: on a star, inside a second star
/// turned between its points, which together draw a rosette. Decoration only.
class AppStarMedallion extends StatelessWidget {
  /// Creates a medallion showing [icon].
  const AppStarMedallion(
    this.icon, {
    super.key,
    this.tone = AppTone.accent,
    this.size = AppTokens.badgeLarge,
  });

  /// The glyph at its middle.
  final IconData icon;

  /// Its colours.
  final AppTone tone;

  /// Width and height of the outer star.
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (back, ink, edge) = switch (tone) {
      AppTone.accent => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        scheme.primary,
      ),
      AppTone.caution => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        scheme.error,
      ),
    };
    return ExcludeSemantics(
      child: AppStar(
        size: size,
        stroke: edge.withValues(alpha: AppTokens.starEdgeOpacity),
        turn: math.pi / 8,
        child: AppStar(
          size: size * AppTokens.starInnerShare,
          fill: back,
          child: Icon(icon, color: ink, size: size * AppTokens.starIconShare),
        ),
      ),
    );
  }
}

/// Gives the top of a sheet or a dialog the app's own paper: a soft wash of the
/// accent and a large, faint star in the corner at the end. Decoration only;
/// it never takes a touch.
class AppCrowned extends StatelessWidget {
  /// Crowns [child], which sizes the whole.
  const AppCrowned({super.key, required this.child});

  /// What is crowned.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        PositionedDirectional(
          top: 0,
          start: 0,
          end: 0,
          height: AppTokens.crownHeight,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    scheme.primary.withValues(alpha: AppTokens.crownWash),
                    scheme.primary.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: -AppTokens.crownStar / 3,
          end: -AppTokens.crownStar / 3,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: AppStar(
                size: AppTokens.crownStar,
                stroke: scheme.primary.withValues(
                  alpha: AppTokens.crownStarOpacity,
                ),
                strokeWidth: 2,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
