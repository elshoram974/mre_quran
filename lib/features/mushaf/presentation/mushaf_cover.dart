import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../domain/mushaf_edition.dart';

/// The ornament pressed in the middle of a reading's cover.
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

/// One face of the closed Mushaf, drawn in code in its reading's own leather
/// and ornament. The front names the Book and the reading; the back has the
/// ornament alone.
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

  @override
  Widget build(BuildContext context) {
    final binding = mushafBindingOf(edition);
    final text = Theme.of(context).textTheme;
    // The Quran font has the Arabic letters; other scripts keep the app's.
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final ink = TextStyle(
      color: binding.foil,
      fontFamily: arabic ? 'AmiriQuran' : null,
    );
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.fromSize(
        size: _design,
        child: CustomPaint(
          painter: _CoverPainter(
            binding,
            coverOrnamentOf(edition),
            spineOnRight: spineOnRight,
          ),
          child: front
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 48,
                  ),
                  child: Column(
                    children: [
                      // Lettering pressed into leather: part of the artwork,
                      // so it keeps the cover's size, not the text setting's.
                      Text(
                        context.l10n.mushafCoverTitle,
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: text.headlineMedium?.merge(ink),
                      ),
                      const Spacer(),
                      Text(
                        edition.name(
                          Localizations.localeOf(context).languageCode,
                        ),
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: text.titleMedium?.merge(ink),
                      ),
                    ],
                  ),
                )
              : null,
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
  });

  final MushafBinding binding;
  final CoverOrnament ornament;
  final bool spineOnRight;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final board = RRect.fromRectAndRadius(bounds, const Radius.circular(10));
    canvas.drawRRect(
      board,
      Paint()
        ..shader = RadialGradient(
          radius: 0.95,
          colors: [binding.leather, binding.leatherDeep],
        ).createShader(bounds),
    );
    const spine = 18.0;
    final spineAt = spineOnRight ? size.width - spine : 0.0;
    canvas.drawRect(
      Rect.fromLTWH(spineAt, 0, spine, size.height),
      Paint()..color = binding.leatherDeep,
    );
    final foil = Paint()
      ..color = binding.foil
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final fine = Paint()
      ..color = binding.foil.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    // The raised bands across the spine.
    for (var band = 1; band <= 5; band++) {
      final y = size.height * band / 6;
      canvas.drawLine(Offset(spineAt, y), Offset(spineAt + spine, y), fine);
    }
    final face = Rect.fromLTRB(
      spineOnRight ? 0 : spine,
      0,
      spineOnRight ? size.width - spine : size.width,
      size.height,
    );
    final frame = face.deflate(14);
    canvas.drawRect(frame, foil);
    canvas.drawRect(frame.deflate(7), fine);
    for (final corner in [
      frame.topLeft,
      frame.topRight,
      frame.bottomLeft,
      frame.bottomRight,
    ]) {
      final inward = Offset(
        corner.dx < frame.center.dx ? 7 : -7,
        corner.dy < frame.center.dy ? 7 : -7,
      );
      canvas.drawPath(_polygon(corner + inward, 14, 6, 4), fine);
    }
    _ornament(canvas, face.center, face.width * 0.26, foil, fine);
  }

  void _ornament(Canvas canvas, Offset at, double r, Paint foil, Paint fine) {
    switch (ornament) {
      case CoverOrnament.star:
        canvas.drawPath(_polygon(at, r, r * 0.76, 8), foil);
        canvas.drawPath(_polygon(at, r * 0.68, r * 0.52, 8), fine);
        canvas.drawCircle(at, r * 0.3, foil);
      case CoverOrnament.sun:
        canvas.drawPath(_polygon(at, r, r * 0.72, 16), foil);
        canvas.drawCircle(at, r * 0.58, fine);
        canvas.drawPath(_polygon(at, r * 0.46, r * 0.3, 8), foil);
      case CoverOrnament.rosette:
        for (var petal = 0; petal < 12; petal++) {
          final angle = petal * math.pi / 6;
          canvas.drawCircle(
            at + Offset(math.cos(angle), math.sin(angle)) * (r * 0.58),
            r * 0.4,
            fine,
          );
        }
        canvas.drawCircle(at, r, foil);
        canvas.drawCircle(at, r * 0.28, foil);
      case CoverOrnament.lozenge:
        for (final (scale, paint) in [(1.0, foil), (0.74, fine), (0.4, foil)]) {
          final h = r * 1.25 * scale;
          final w = r * 0.9 * scale;
          canvas.drawPath(
            Path()..addPolygon([
              at.translate(0, -h),
              at.translate(w, 0),
              at.translate(0, h),
              at.translate(-w, 0),
            ], true),
            paint,
          );
        }
      case CoverOrnament.arch:
        for (final (scale, paint) in [(1.0, foil), (0.8, fine)]) {
          final w = r * 0.85 * scale;
          final h = r * 1.25 * scale;
          canvas.drawPath(
            Path()
              ..moveTo(at.dx - w, at.dy + h)
              ..lineTo(at.dx - w, at.dy - h * 0.2)
              ..quadraticBezierTo(at.dx - w, at.dy - h * 0.7, at.dx, at.dy - h)
              ..quadraticBezierTo(
                at.dx + w,
                at.dy - h * 0.7,
                at.dx + w,
                at.dy - h * 0.2,
              )
              ..lineTo(at.dx + w, at.dy + h)
              ..close(),
            paint,
          );
        }
        canvas.drawPath(_polygon(at, r * 0.36, r * 0.24, 8), foil);
    }
  }

  /// A star of [points] points between the radii [outer] and [inner].
  static Path _polygon(Offset at, double outer, double inner, int points) =>
      Path()..addPolygon([
        for (var i = 0; i < points * 2; i++)
          at +
              Offset(
                    math.cos(i * math.pi / points - math.pi / 2),
                    math.sin(i * math.pi / points - math.pi / 2),
                  ) *
                  (i.isEven ? outer : inner),
      ], true);

  @override
  bool shouldRepaint(_CoverPainter old) =>
      old.binding != binding ||
      old.ornament != ornament ||
      old.spineOnRight != spineOnRight;
}
