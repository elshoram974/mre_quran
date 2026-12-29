import 'package:material_ui/material_ui.dart';

/// A cut through a clip: a line down the middle with a half on each side.
///
/// Drawn, not a font glyph: the icon font of an installed app holds only what
/// it was built with, so a patch cannot bring a new one.
class AppSplitIcon extends StatelessWidget {
  /// Creates the icon, as large and as coloured as the icons around it.
  const AppSplitIcon({super.key, this.size});

  /// Its side; the surrounding [IconTheme]'s when null.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    return CustomPaint(
      size: Size.square(side),
      painter: _Split(theme.color ?? Theme.of(context).colorScheme.onSurface),
    );
  }
}

class _Split extends CustomPainter {
  const _Split(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 24 grid, as the icon font is.
    canvas.scale(size.width / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawLine(const Offset(12, 3), const Offset(12, 21), line)
      ..drawPath(
        Path()
          ..moveTo(8, 7)
          ..lineTo(3, 7)
          ..lineTo(3, 17)
          ..lineTo(8, 17)
          ..moveTo(16, 7)
          ..lineTo(21, 7)
          ..lineTo(21, 17)
          ..lineTo(16, 17),
        line,
      );
  }

  @override
  bool shouldRepaint(_Split old) => old.color != color;
}
