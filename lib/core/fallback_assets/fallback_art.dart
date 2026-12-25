import 'package:material_ui/material_ui.dart';

/// Draws a picture on a square of 64 units, as its shipped asset shows it.
typedef ArtDrawing = void Function(Canvas canvas);

/// A solid fill of [color].
Paint artFill(Color color) => Paint()..color = color;

/// A round-ended line of [color], [width] units wide.
Paint artLine(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// The stand-in for a picture whose asset the installed app does not have.
class FallbackArtPainter extends CustomPainter {
  /// Creates the painter of [draw].
  const FallbackArtPainter(this.draw);

  /// The picture.
  final ArtDrawing draw;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    draw(canvas);
  }

  @override
  bool shouldRepaint(FallbackArtPainter old) => old.draw != draw;
}
