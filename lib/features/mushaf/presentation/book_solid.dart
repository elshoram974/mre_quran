import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';

/// How a book is held before the eye.
@immutable
class BookPose {
  /// Turns it [yaw] about its upright axis and tips it [pitch], the eye [eye]
  /// pixels away.
  const BookPose({required this.yaw, required this.pitch, required this.eye});

  /// The turn about the upright axis, in radians.
  final double yaw;

  /// The tip toward the eye or away, in radians.
  final double pitch;

  /// How far the eye is.
  final double eye;

  /// What the eye sees of a plane placed in the book by [place].
  Matrix4 see(Matrix4 place) => Matrix4.identity()
    ..setEntry(3, 2, 1 / math.max(eye, 1))
    ..rotateX(pitch)
    ..rotateY(yaw)
    ..multiply(place);

  /// Whether a side whose middle is [at] and whose outward way is [normal]
  /// faces the eye.
  bool faces(BookPoint at, BookPoint normal) {
    final (x, y, z) = _turned(at);
    final (nx, ny, nz) = _turned(normal);
    return nx * x + ny * y + nz * (z + eye) < 0;
  }

  /// [point] turned and tipped as [see] turns and tips it.
  BookPoint _turned(BookPoint point) {
    final x = point.$1.toDouble();
    final y = point.$2.toDouble();
    final z = point.$3.toDouble();
    final turnedX = x * math.cos(yaw) + z * math.sin(yaw);
    final turnedZ = z * math.cos(yaw) - x * math.sin(yaw);
    return (
      turnedX,
      y * math.cos(pitch) - turnedZ * math.sin(pitch),
      y * math.sin(pitch) + turnedZ * math.cos(pitch),
    );
  }
}

/// A point of the book: right, down and away from the eye.
typedef BookPoint = (num, num, num);

/// A side of [size] drawn about [middle] and carried into place by [place].
Widget _side(
  Offset middle,
  Size size,
  Matrix4 place,
  Widget child,
) => Positioned.fromRect(
  rect: Rect.fromCenter(center: middle, width: size.width, height: size.height),
  child: Transform(alignment: Alignment.center, transform: place, child: child),
);

/// The sides of the closed book that show, for a [Stack]: [face] toward the
/// eye and [under] away from it when not turned over, the spine, and the edges
/// of its pages. A box is convex, so no side that shows covers another.
List<Widget> bookSolid({
  required Offset middle,
  required Size size,
  required double depth,
  required BookPose pose,
  required MushafBinding binding,
  required String spineTitle,
  required bool spineOnRight,
  required Widget face,
  required Widget under,
}) {
  final Size(:width, :height) = size;
  final deep = math.max(depth, 0.0);
  final upright = Size(deep, height);
  final flat = Size(width, deep);
  final right = spineOnRight
      ? _Spine(binding, spineTitle)
      : _Edges(binding, upright: true);
  final left = spineOnRight
      ? _Edges(binding, upright: true)
      : _Spine(binding, spineTitle);
  return [
    for (final (at, normal, area, place, child) in [
      (
        (0, 0, -deep / 2),
        (0, 0, -1),
        size,
        Matrix4.translationValues(0, 0, -deep / 2),
        face,
      ),
      (
        (0, 0, deep / 2),
        (0, 0, 1),
        size,
        Matrix4.translationValues(0, 0, deep / 2)..rotateY(math.pi),
        under,
      ),
      (
        (width / 2, 0, 0),
        (1, 0, 0),
        upright,
        Matrix4.translationValues(width / 2, 0, 0)..rotateY(-math.pi / 2),
        right,
      ),
      (
        (-width / 2, 0, 0),
        (-1, 0, 0),
        upright,
        Matrix4.translationValues(-width / 2, 0, 0)..rotateY(math.pi / 2),
        left,
      ),
      (
        (0, height / 2, 0),
        (0, 1, 0),
        flat,
        Matrix4.translationValues(0, height / 2, 0)..rotateX(math.pi / 2),
        _Edges(binding, upright: false),
      ),
    ])
      if (area.shortestSide >= 0.5 && pose.faces(at, normal))
        _side(middle, area, pose.see(place), child),
  ];
}

/// The board in the air: hinged on the spine side of the block, over its
/// face, swung [angle] from where it lay beyond the spine. Its [thickness]
/// shows in the [edge] colour as it swings.
List<Widget> bookLeaf({
  required Offset middle,
  required Size size,
  required double depth,
  required BookPose pose,
  required bool hingeOnRight,
  required double angle,
  required Color edge,
  required double thickness,
  required Widget child,
}) {
  final way = hingeOnRight ? 1.0 : -1.0;
  Matrix4 place(double under) =>
      Matrix4.translationValues(way * size.width / 2, 0, -depth / 2 - 0.5)
        ..rotateY(way * angle)
        ..multiply(Matrix4.translationValues(way * size.width / 2, 0, under));
  // Slices of the board behind its face, far one first.
  const slices = 6;
  return [
    if (thickness >= 1)
      for (var i = slices; i >= 1; i--)
        _side(
          middle,
          size,
          pose.see(place(thickness * i / slices)),
          ColoredBox(color: edge),
        ),
    _side(middle, size, pose.see(place(0)), child),
  ];
}

/// The edges of the pages, between the two boards.
class _Edges extends StatelessWidget {
  const _Edges(this.binding, {required this.upright});

  final MushafBinding binding;

  /// Whether the leaves run up and down this side, or along it.
  final bool upright;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _EdgesPainter(binding, upright));
}

class _EdgesPainter extends CustomPainter {
  const _EdgesPainter(this.binding, this.upright);

  final MushafBinding binding;
  final bool upright;

  @override
  void paint(Canvas canvas, Size size) {
    final across = upright ? size.width : size.height;
    final board = across * 0.13;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = binding.leather)
      ..drawRect(
        (Offset.zero & size).deflate(board),
        Paint()..color = AppPalette.pageEdge,
      );
    final gilt = Paint()
      ..color = AppPalette.pageGilt
      ..strokeWidth = 0.8;
    for (var at = board + 2; at < across - board - 1; at += 2.6) {
      canvas.drawLine(
        upright ? Offset(at, board) : Offset(board, at),
        upright
            ? Offset(at, size.height - board)
            : Offset(size.width - board, at),
        gilt,
      );
    }
  }

  @override
  bool shouldRepaint(_EdgesPainter old) =>
      old.binding != binding || old.upright != upright;
}

/// The spine: its raised bands and the Book's name down it.
class _Spine extends StatelessWidget {
  const _Spine(this.binding, this.title);

  final MushafBinding binding;
  final String title;

  /// The title's size before it is fitted, and how far under its line's
  /// middle Amiri Quran draws it, as on the cover.
  static const double _size = 14;
  static const double _sag = 0.385;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return CustomPaint(
      painter: _SpinePainter(binding),
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.7,
          heightFactor: 0.44,
          child: FittedBox(
            child: RotatedBox(
              quarterTurns: 1,
              child: Transform.translate(
                offset: Offset(0, arabic ? -_sag * _size : 0),
                child: Text(
                  title,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    color: binding.foil,
                    fontFamily: arabic ? 'AmiriQuran' : null,
                    fontSize: _size,
                    height: 1.25,
                    leadingDistribution: TextLeadingDistribution.even,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpinePainter extends CustomPainter {
  const _SpinePainter(this.binding);

  final MushafBinding binding;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          colors: [binding.leatherDeep, binding.leather, binding.leatherDeep],
        ).createShader(bounds),
    );
    final gold = Paint()
      ..color = binding.foil
      ..strokeWidth = 1.6;
    for (final at in [0.06, 0.09, 0.22, 0.25, 0.75, 0.78, 0.91, 0.94]) {
      final y = size.height * at;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gold);
    }
  }

  @override
  bool shouldRepaint(_SpinePainter old) => old.binding != binding;
}
