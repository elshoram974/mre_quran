import 'package:material_ui/material_ui.dart';

import '../domain/quran_metadata.dart';

/// The mark of where a surah was revealed: the Kaaba for Makkah, a mosque
/// with its dome for Madinah. It takes the icon theme's size and colour, as
/// an [Icon] does.
class RevelationMark extends StatelessWidget {
  /// Creates the mark of [revelation].
  const RevelationMark(this.revelation, {super.key});

  /// Where the surah was revealed.
  final Revelation revelation;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return switch (revelation) {
      Revelation.meccan => CustomPaint(
        size: Size.square(theme.size ?? 24),
        painter: _KaabaPainter(
          theme.color ?? Theme.of(context).colorScheme.onSurface,
        ),
      ),
      Revelation.medinan => const Icon(Icons.mosque_rounded),
    };
  }
}

/// The Kaaba, drawn: a cube seen a little from one side, its front crossed by
/// the belt of its covering, with its door. Drawn here as no icon font has it.
class _KaabaPainter extends CustomPainter {
  const _KaabaPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    Offset at(double x, double y) => Offset(x * s, y * s);
    Path polygon(List<Offset> points) => Path()..addPolygon(points, true);
    final belt = Path()..addRect(Rect.fromPoints(at(0, .42), at(1, .51)));
    final door = Path()..addRect(Rect.fromPoints(at(.44, .66), at(.58, .92)));
    final front = Path.combine(
      PathOperation.difference,
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromPoints(at(.08, .28), at(.72, .92))),
        belt,
      ),
      door,
    );
    final side = Path.combine(
      PathOperation.difference,
      polygon([at(.76, .27), at(.92, .12), at(.92, .76), at(.76, .91)]),
      polygon([at(.76, .41), at(.92, .26), at(.92, .35), at(.76, .50)]),
    );
    final top = polygon([
      at(.10, .24),
      at(.27, .08),
      at(.91, .08),
      at(.73, .24),
    ]);
    final paint = Paint()..color = color;
    canvas
      ..drawPath(front, paint)
      ..drawPath(side, Paint()..color = color.withValues(alpha: .7))
      ..drawPath(top, Paint()..color = color.withValues(alpha: .45));
  }

  @override
  bool shouldRepaint(_KaabaPainter old) => old.color != color;
}
