import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../domain/mushaf_edition.dart';

/// The shape of the medallion pressed in the middle of a reading's cover.
enum CoverOrnament {
  /// An eight-pointed star.
  star,

  /// A many-rayed sun.
  sun,

  /// A ring of petals.
  rosette,

  /// A diamond in diamonds.
  lozenge,

  /// A pointed arch, like a mihrab.
  arch,
}

/// Which ornament the cover of [edition] carries.
CoverOrnament coverOrnamentOf(MushafEdition edition) => switch (edition.id) {
  'shubah-kfqc' => CoverOrnament.sun,
  'warsh-kfqc' => CoverOrnament.rosette,
  'qalon-kfqc' => CoverOrnament.lozenge,
  'douri-kfqc' => CoverOrnament.arch,
  _ => CoverOrnament.star,
};

/// The leather and foil of [edition].
MushafBinding mushafBindingOf(MushafEdition edition) =>
    AppPalette.mushafBindings[edition.id] ??
    AppPalette.mushafBindings[MushafEditions.hafs.id]!;

/// One face of the closed Mushaf, drawn in code after the gilt bindings of
/// printed Mushafs: a laced border, corner pieces and a medallion with its
/// pendants, in the reading's own leather and shape. The front names the Book
/// in the medallion and the reading under it; the back has the ornament alone.
class MushafCover extends StatelessWidget {
  /// Draws a cover of [edition].
  const MushafCover({
    super.key,
    required this.edition,
    this.front = true,
    this.spineOnRight = true,
  });

  /// The reading it binds.
  final MushafEdition edition;

  /// Whether this is the front, with the lettering.
  final bool front;

  /// Which side the spine is on: the right for the front of an Arabic book.
  /// Physical, as the book itself is, whatever the app's language.
  final bool spineOnRight;

  /// The size the cover is laid out at, then scaled to the room it has.
  static const Size _design = Size(300, 435);

  /// The width of the fold beside the spine.
  static const double _hinge = 14;

  /// The medallion's middle and radius, and the reading's plate, on a face.
  static const double _medallionRadius = 62;
  static Offset _middle(Rect face) => face.center.translate(0, -8);
  static Rect _plate(Rect face) => Rect.fromCenter(
    center: Offset(face.center.dx, face.bottom - 56),
    width: face.width * 0.42,
    height: 30,
  );

  /// How far under the middle of its line box Amiri Quran draws the ink of
  /// each lettering, as a fraction of the font size: its letters hang low in
  /// their line, by a different depth for each name, so centring the box
  /// leaves them sitting low. Measured from the font; a cover test holds them.
  static const double _titleSag = 0.385;
  static const Map<String, double> _nameSag = {
    'hafs-kfqc': 0.545,
    'shubah-kfqc': 0.545,
    'warsh-kfqc': 0.505,
    'qalon-kfqc': 0.505,
    'douri-kfqc': 0.305,
  };

  /// [title] in two lines, its last word under the rest.
  static String _stacked(String title) {
    final at = title.lastIndexOf(' ');
    return at < 0
        ? title
        : '${title.substring(0, at)}\n${title.substring(at + 1)}';
  }

  static Rect _face(bool spineOnRight) =>
      Offset(spineOnRight ? 0 : _hinge, 0) &
      Size(_design.width - _hinge, _design.height);

  @override
  Widget build(BuildContext context) {
    final binding = mushafBindingOf(edition);
    final text = Theme.of(context).textTheme;
    // The Quran font has the Arabic letters; other scripts keep the app's.
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final ink = TextStyle(
      color: binding.foil,
      fontFamily: arabic ? 'AmiriQuran' : null,
      height: 1.25,
      // As the theme has it, said here because the sags are measured by it.
      leadingDistribution: TextLeadingDistribution.even,
    );
    final face = _face(spineOnRight);
    // Lettering pressed into leather: part of the artwork, so it keeps the
    // cover's size, not the text setting's, and shrinks to its place.
    Widget lettering(
      Rect place,
      String words,
      TextStyle? style, {
      required double sag,
    }) => Positioned.fromRect(
      rect: place,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Transform.translate(
          offset: Offset(0, arabic ? -sag * (style?.fontSize ?? 0) : 0),
          child: Text(
            words,
            textAlign: TextAlign.center,
            textScaler: TextScaler.noScaling,
            style: style?.merge(ink),
          ),
        ),
      ),
    );
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.fromSize(
        size: _design,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _CoverPainter(
              binding,
              coverOrnamentOf(edition),
              spineOnRight: spineOnRight,
              front: front,
            ),
            child: front
                ? Stack(
                    children: [
                      lettering(
                        Rect.fromCircle(
                          center: _middle(face),
                          radius: _medallionRadius * 0.54,
                        ),
                        _stacked(context.l10n.mushafCoverTitle),
                        text.headlineSmall,
                        sag: _titleSag,
                      ),
                      lettering(
                        _plate(face).deflate(4),
                        edition.name(
                          Localizations.localeOf(context).languageCode,
                        ),
                        text.titleMedium,
                        sag: _nameSag[edition.id] ?? 0,
                      ),
                    ],
                  )
                : const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _CoverPainter extends CustomPainter {
  const _CoverPainter(
    this.binding,
    this.ornament, {
    required this.spineOnRight,
    required this.front,
  });

  final MushafBinding binding;
  final CoverOrnament ornament;
  final bool spineOnRight;
  final bool front;

  Paint _line(double width, [double alpha = 1]) => Paint()
    ..color = binding.foil.withValues(alpha: alpha)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  Paint get _gold => Paint()..color = binding.foil;
  Paint get _inlaid => Paint()..color = binding.inlay;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final board = RRect.fromRectAndRadius(bounds, const Radius.circular(6));
    canvas
      ..save()
      ..clipRRect(board)
      ..drawRect(
        bounds,
        Paint()
          ..shader = RadialGradient(
            radius: 0.95,
            colors: [binding.leather, binding.leatherDeep],
          ).createShader(bounds),
      );
    _grain(canvas, size);
    final face = MushafCover._face(spineOnRight);
    // The fold by the spine: a groove, its near edge catching the light.
    final groove = spineOnRight ? face.right : face.left;
    canvas
      ..drawLine(
        Offset(groove, 0),
        Offset(groove, size.height),
        Paint()
          ..color = binding.leatherDeep
          ..strokeWidth = 4,
      )
      ..drawLine(
        Offset(groove + (spineOnRight ? 3 : -3), 0),
        Offset(groove + (spineOnRight ? 3 : -3), size.height),
        _line(0.8, 0.35),
      );
    final outer = face.deflate(10);
    final inner = outer.deflate(22);
    canvas
      ..drawRect(outer, _line(2.2))
      ..drawRect(outer.deflate(3.5), _line(0.7, 0.8))
      ..drawRect(inner.inflate(3.5), _line(0.7, 0.8))
      ..drawRect(inner, _line(1.6));
    _lace(canvas, outer.deflate(3.5), inner.inflate(3.5));
    _corners(canvas, inner.deflate(4));
    _medallion(canvas, MushafCover._middle(face));
    if (front) _plate(canvas, MushafCover._plate(face));
    canvas
      ..restore()
      ..drawRRect(board.deflate(0.6), _line(1.2, 0.45));
  }

  /// The pores of the leather, the same each time it is drawn.
  void _grain(Canvas canvas, Size size) {
    final random = math.Random(7);
    final dark = <Offset>[];
    final light = <Offset>[];
    for (var i = 0; i < 2600; i++) {
      final at = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      (i.isEven ? dark : light).add(at);
    }
    for (final (points, color) in [
      (dark, binding.leatherDeep),
      (light, binding.foil.withValues(alpha: 0.09)),
    ]) {
      canvas.drawPoints(
        ui.PointMode.points,
        points,
        Paint()
          ..color = color
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// The laced band between the border's rules: palmettes side by side, their
  /// stems linking them.
  void _lace(Canvas canvas, Rect outer, Rect inner) {
    final band = inner.left - outer.left;
    final middle = outer.deflate(band / 2);
    void side(Offset from, Offset to, double turn) {
      final length = (to - from).distance;
      final count = (length / 17).round();
      final step = length / count;
      for (var i = 0; i < count; i++) {
        final at = Offset.lerp(from, to, (i + 0.5) / count)!;
        canvas
          ..save()
          ..translate(at.dx, at.dy)
          ..rotate(turn);
        for (final lean in [-0.75, 0.0, 0.75]) {
          canvas
            ..save()
            ..translate(0, band * 0.2)
            ..rotate(lean)
            ..drawPath(_drop(band * 0.5, band * 0.2), _gold)
            ..restore();
        }
        canvas
          ..drawArc(
            Rect.fromCenter(
              center: Offset(step / 2, band * 0.2),
              width: step * 0.7,
              height: band * 0.5,
            ),
            0,
            math.pi,
            false,
            _line(0.9),
          )
          ..drawCircle(Offset(step / 2, -band * 0.18), 1.3, _gold)
          ..restore();
      }
    }

    side(middle.topLeft, middle.topRight, math.pi);
    side(middle.topRight, middle.bottomRight, -math.pi / 2);
    side(middle.bottomRight, middle.bottomLeft, 0);
    side(middle.bottomLeft, middle.topLeft, math.pi / 2);
  }

  /// A drop pointing up from the origin.
  static Path _drop(double height, double half) => Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(half, -height * 0.45, 0, -height)
    ..quadraticBezierTo(-half, -height * 0.45, 0, 0);

  /// A round of [lobes] scalloped lobes of radius [r] around [at].
  static Path _lobed(
    Offset at,
    double r,
    int lobes, {
    double depth = 0.16,
    double tall = 1,
  }) {
    Offset point(double angle, double radius) =>
        at + Offset(math.cos(angle) * radius, math.sin(angle) * radius * tall);
    final path = Path();
    final step = 2 * math.pi / lobes;
    final start = point(-math.pi / 2, r);
    path.moveTo(start.dx, start.dy);
    for (var i = 0; i < lobes; i++) {
      final from = -math.pi / 2 + i * step;
      final bulge = point(from + step / 2, r * (1 - depth) + r * depth * 0.55);
      final dip = point(from + step / 2, r * (1 - depth));
      final next = point(from + step, r);
      path
        ..quadraticBezierTo(bulge.dx, bulge.dy, dip.dx, dip.dy)
        ..quadraticBezierTo(bulge.dx, bulge.dy, next.dx, next.dy);
    }
    return path..close();
  }

  int get _lobes => switch (ornament) {
    CoverOrnament.star => 8,
    CoverOrnament.sun => 16,
    CoverOrnament.rosette => 12,
    CoverOrnament.lozenge => 10,
    CoverOrnament.arch => 6,
  };

  /// A quarter of a medallion set into each corner.
  void _corners(Canvas canvas, Rect inside) {
    canvas
      ..save()
      ..clipRect(inside);
    for (final corner in [
      inside.topLeft,
      inside.topRight,
      inside.bottomLeft,
      inside.bottomRight,
    ]) {
      final shape = _lobed(corner, 39, _lobes * 2, depth: 0.12);
      canvas
        ..drawPath(shape, _inlaid)
        ..drawPath(shape, _line(1.6))
        ..drawPath(_lobed(corner, 29, _lobes * 2, depth: 0.14), _line(0.8));
      for (var i = 0; i < 16; i++) {
        final angle = i * math.pi / 8;
        canvas.drawCircle(
          corner + Offset(math.cos(angle), math.sin(angle)) * 22,
          i.isEven ? 3 : 1.6,
          _gold,
        );
      }
      canvas.drawCircle(corner, 13, _line(1.2));
    }
    canvas.restore();
  }

  void _medallion(Canvas canvas, Offset at) {
    const r = MushafCover._medallionRadius;
    final tall = ornament == CoverOrnament.lozenge ? 1.18 : 1.0;
    final shape = _lobed(at, r * 1.18, _lobes, tall: tall);
    // The pendants above and below.
    for (final way in [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(at.dx, at.dy + way * r * 1.16 * tall)
        ..scale(1, -way);
      final pendant = _drop(30, 15);
      canvas
        ..drawPath(pendant, _inlaid)
        ..drawPath(pendant, _line(1.3))
        ..drawCircle(const Offset(0, -13), 3.2, _gold)
        ..drawCircle(const Offset(0, -35), 2.4, _gold)
        ..restore();
    }
    canvas
      ..drawPath(shape, _inlaid)
      ..drawPath(shape, _line(2))
      ..drawPath(_lobed(at, r * 1.04, _lobes, tall: tall), _line(0.8, 0.8));
    for (var i = 0; i < _lobes; i++) {
      final angle = -math.pi / 2 + i * 2 * math.pi / _lobes;
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(angle + math.pi / 2)
        ..translate(0, -r * 0.78)
        ..drawPath(_drop(r * 0.24, r * 0.08), _gold)
        ..restore();
      final between = angle + math.pi / _lobes;
      canvas.drawCircle(
        at + Offset(math.cos(between), math.sin(between)) * (r * 0.86),
        2,
        _gold,
      );
    }
    final heart = Paint()..color = binding.leatherDeep;
    if (ornament == CoverOrnament.arch) {
      final niche = Path()
        ..moveTo(at.dx - r * 0.68, at.dy + r * 0.7)
        ..lineTo(at.dx - r * 0.68, at.dy - r * 0.15)
        ..quadraticBezierTo(
          at.dx - r * 0.66,
          at.dy - r * 0.62,
          at.dx,
          at.dy - r * 0.82,
        )
        ..quadraticBezierTo(
          at.dx + r * 0.66,
          at.dy - r * 0.62,
          at.dx + r * 0.68,
          at.dy - r * 0.15,
        )
        ..lineTo(at.dx + r * 0.68, at.dy + r * 0.7)
        ..close();
      canvas
        ..drawPath(niche, heart)
        ..drawPath(niche, _line(1.8));
    } else {
      canvas
        ..drawCircle(at, r * 0.7, heart)
        ..drawCircle(at, r * 0.7, _line(1.8))
        ..drawCircle(at, r * 0.64, _line(0.7, 0.8));
    }
    // With no title, a star holds the middle of the back.
    if (!front) {
      canvas
        ..drawPath(_lobed(at, r * 0.42, _lobes, depth: 0.3), _line(1.4))
        ..drawCircle(at, r * 0.12, _gold);
    }
  }

  /// The plate the reading's name is pressed into.
  void _plate(Canvas canvas, Rect rect) {
    final r = rect.height / 2;
    final path = Path()
      ..moveTo(rect.left, rect.center.dy)
      ..quadraticBezierTo(
        rect.left + r * 0.2,
        rect.top + 2,
        rect.left + r,
        rect.top,
      )
      ..lineTo(rect.right - r, rect.top)
      ..quadraticBezierTo(
        rect.right - r * 0.2,
        rect.top + 2,
        rect.right,
        rect.center.dy,
      )
      ..quadraticBezierTo(
        rect.right - r * 0.2,
        rect.bottom - 2,
        rect.right - r,
        rect.bottom,
      )
      ..lineTo(rect.left + r, rect.bottom)
      ..quadraticBezierTo(
        rect.left + r * 0.2,
        rect.bottom - 2,
        rect.left,
        rect.center.dy,
      )
      ..close();
    canvas
      ..drawPath(path, _inlaid)
      ..drawPath(path, _line(1.4));
    for (final x in [rect.left - 6, rect.right + 6]) {
      canvas.drawCircle(Offset(x, rect.center.dy), 2.6, _gold);
    }
  }

  @override
  bool shouldRepaint(_CoverPainter old) =>
      old.binding != binding ||
      old.ornament != ornament ||
      old.spineOnRight != spineOnRight ||
      old.front != front;
}
