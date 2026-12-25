import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The picture on a Tools tile. Each is drawn here, not shipped as an image
/// or a glyph, in the theme's own colours.
enum ToolPicture {
  /// A mosque and a pin: the nearest mosques.
  mosques,

  /// A compass pointing at the Kaaba.
  qibla,

  /// An alarm clock.
  alarms,

  /// A month's page.
  calendar,

  /// A prayer rug with its niche.
  prayer,

  /// A sun and a crescent: the morning and evening adhkar.
  adhkar,

  /// Two hands raised.
  duas,

  /// A string of beads.
  tasbih,

  /// An open book under a star.
  teaching,

  /// A scroll.
  arbaeen,

  /// A lantern.
  occasions,
}

/// The colours a tile's picture is drawn in.
@immutable
class ToolTint {
  /// Creates a tint.
  const ToolTint({
    required this.paper,
    required this.ink,
    required this.accent,
  });

  /// The disc behind the picture.
  final Color paper;

  /// The picture's main colour.
  final Color ink;

  /// Its lighter strokes and fills.
  final Color accent;

  @override
  bool operator ==(Object other) =>
      other is ToolTint &&
      other.paper == paper &&
      other.ink == ink &&
      other.accent == accent;

  @override
  int get hashCode => Object.hash(paper, ink, accent);
}

/// [picture] on a disc of [tint], [size] across. Decoration: the tile's name
/// says what it opens.
class ToolArt extends StatelessWidget {
  /// Creates the picture.
  const ToolArt(
    this.picture, {
    super.key,
    required this.tint,
    required this.size,
  });

  /// What to draw.
  final ToolPicture picture;

  /// The colours to draw it in.
  final ToolTint tint;

  /// Its width and height.
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _ToolPainter(picture, tint),
    ),
  );
}

/// Draws on a square of 48 units.
class _ToolPainter extends CustomPainter {
  const _ToolPainter(this.picture, this.tint);

  final ToolPicture picture;
  final ToolTint tint;

  Paint get _ink => Paint()..color = tint.ink;
  Paint get _accent => Paint()..color = tint.accent;
  Paint get _paper => Paint()..color = tint.paper;

  Paint _line(Color color, [double width = 2.5]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);
    canvas.drawCircle(const Offset(24, 24), 24, _paper);
    switch (picture) {
      case ToolPicture.mosques:
        _mosques(canvas);
      case ToolPicture.qibla:
        _qibla(canvas);
      case ToolPicture.alarms:
        _alarms(canvas);
      case ToolPicture.calendar:
        _calendar(canvas);
      case ToolPicture.prayer:
        _prayer(canvas);
      case ToolPicture.adhkar:
        _adhkar(canvas);
      case ToolPicture.duas:
        _duas(canvas);
      case ToolPicture.tasbih:
        _tasbih(canvas);
      case ToolPicture.teaching:
        _teaching(canvas);
      case ToolPicture.arbaeen:
        _arbaeen(canvas);
      case ToolPicture.occasions:
        _occasions(canvas);
    }
  }

  void _mosques(Canvas canvas) {
    // Dome, walls, door and a minaret.
    canvas.drawPath(
      Path()
        ..moveTo(10, 28)
        ..cubicTo(10, 20, 18, 20, 19, 15)
        ..cubicTo(20, 20, 28, 20, 28, 28)
        ..close(),
      _ink,
    );
    canvas.drawRect(const Rect.fromLTRB(11, 28, 27, 38), _ink);
    canvas.drawPath(
      Path()
        ..moveTo(16, 38)
        ..lineTo(16, 34)
        ..arcToPoint(const Offset(22, 34), radius: const Radius.circular(3))
        ..lineTo(22, 38),
      _paper,
    );
    canvas.drawRect(const Rect.fromLTRB(30, 26, 34, 38), _accent);
    // The pin over the minaret.
    canvas.drawPath(
      Path()
        ..moveTo(33, 24)
        ..cubicTo(24, 15, 29, 8, 33, 8)
        ..cubicTo(37, 8, 42, 15, 33, 24),
      _accent,
    );
    canvas.drawCircle(const Offset(33, 14), 2.6, _paper);
  }

  void _qibla(Canvas canvas) {
    // The Kaaba, its gold band, and the compass needle pointing up at it.
    canvas.drawRect(const Rect.fromLTRB(15, 7, 33, 22), _ink);
    canvas.drawRect(const Rect.fromLTRB(15, 10.5, 33, 13), _paper);
    canvas.drawRect(const Rect.fromLTRB(26, 16, 29.5, 22), _accent);
    canvas.drawPath(
      Path()
        ..moveTo(24, 25)
        ..lineTo(31, 43)
        ..lineTo(24, 38.5)
        ..lineTo(17, 43)
        ..close(),
      _accent,
    );
  }

  void _alarms(Canvas canvas) {
    canvas.drawCircle(const Offset(24, 26), 13, _line(tint.ink, 3));
    canvas.drawPath(
      Path()
        ..moveTo(24, 19)
        ..lineTo(24, 26)
        ..lineTo(29, 29),
      _line(tint.ink),
    );
    for (final side in [-1.0, 1.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(24 + side * 11, 14), radius: 5),
        side < 0 ? math.pi * 0.75 : math.pi * 1.25,
        math.pi,
        true,
        _accent,
      );
    }
  }

  void _calendar(Canvas canvas) {
    final page = RRect.fromLTRBR(10, 12, 38, 38, const Radius.circular(5));
    canvas.drawRRect(page, _line(tint.ink));
    canvas.drawRect(const Rect.fromLTRB(10, 16, 38, 21), _ink);
    for (final x in [17.0, 31.0]) {
      canvas.drawLine(Offset(x, 9), Offset(x, 15), _line(tint.ink));
    }
    for (var row = 0; row < 2; row++) {
      for (var column = 0; column < 3; column++) {
        canvas.drawCircle(
          Offset(17 + column * 7, 27 + row * 6),
          2,
          row == 1 && column == 1 ? _ink : _accent,
        );
      }
    }
  }

  void _prayer(Canvas canvas) {
    final rug = RRect.fromLTRBR(13, 8, 35, 38, const Radius.circular(3));
    canvas.drawRRect(rug, _ink);
    canvas.drawPath(
      Path()
        ..moveTo(18, 33)
        ..lineTo(18, 21)
        ..quadraticBezierTo(18, 16, 24, 13)
        ..quadraticBezierTo(30, 16, 30, 21)
        ..lineTo(30, 33)
        ..close(),
      _paper,
    );
    canvas.drawCircle(const Offset(24, 22), 2.5, _accent);
    for (var x = 15.0; x <= 33; x += 4.5) {
      canvas.drawLine(Offset(x, 39), Offset(x, 42), _line(tint.accent, 1.8));
    }
  }

  void _adhkar(Canvas canvas) {
    // The sun over the horizon.
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(18, 32), radius: 9),
      math.pi,
      math.pi,
      true,
      _accent,
    );
    for (final angle in [1.1, 1.3, 1.5, 1.7]) {
      final way = Offset(math.cos(angle * math.pi), math.sin(angle * math.pi));
      canvas.drawLine(
        const Offset(18, 32) + way * 12,
        const Offset(18, 32) + way * 15,
        _line(tint.accent, 2),
      );
    }
    canvas.drawLine(const Offset(8, 35), const Offset(40, 35), _line(tint.ink));
    // And the crescent.
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(33, 17), radius: 9)),
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(37, 14), radius: 8)),
      ),
      _ink,
    );
  }

  void _duas(Canvas canvas) {
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(24, 0);
      canvas.scale(side, 1);
      // A cupped hand, its fingers up, over its sleeve.
      canvas.drawPath(
        Path()
          ..moveTo(2, 34)
          ..lineTo(2, 17)
          ..quadraticBezierTo(4, 12, 7, 17)
          ..lineTo(9, 25)
          ..quadraticBezierTo(13, 20, 15, 23)
          ..quadraticBezierTo(13, 31, 10, 35)
          ..close(),
        _ink,
      );
      canvas.drawPath(
        Path()
          ..moveTo(2, 36)
          ..lineTo(11, 37)
          ..lineTo(14, 42)
          ..lineTo(3, 42)
          ..close(),
        _accent,
      );
      canvas.restore();
    }
  }

  void _tasbih(Canvas canvas) {
    const center = Offset(24, 21);
    for (var i = 0; i < 11; i++) {
      final angle = math.pi / 2 + (i + 1) * math.pi / 6;
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * 13,
        3,
        i.isEven ? _ink : _accent,
      );
    }
    canvas.drawCircle(const Offset(24, 34), 3.6, _ink);
    for (final x in [21.0, 24.0, 27.0]) {
      canvas.drawLine(
        const Offset(24, 36),
        Offset(x, 43),
        _line(tint.accent, 1.8),
      );
    }
  }

  void _teaching(Canvas canvas) {
    for (final side in [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(24, 23)
          ..quadraticBezierTo(24 + side * 6, 18, 24 + side * 15, 21)
          ..lineTo(24 + side * 15, 36)
          ..quadraticBezierTo(24 + side * 6, 33, 24, 38)
          ..close(),
        side < 0 ? _ink : _accent,
      );
    }
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? 7.0 : 3.0;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point =
          const Offset(24, 12) +
          Offset(math.cos(angle), math.sin(angle)) * radius;
      i == 0
          ? star.moveTo(point.dx, point.dy)
          : star.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(star..close(), _ink);
  }

  void _arbaeen(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTRB(14, 13, 34, 35), _line(tint.ink));
    for (final y in [11.0, 37.0]) {
      canvas.drawRRect(
        RRect.fromLTRBR(10, y - 3, 38, y + 3, const Radius.circular(3)),
        _ink,
      );
    }
    for (final (y, width) in [(19.0, 12.0), (24.0, 12.0), (29.0, 7.0)]) {
      canvas.drawLine(Offset(30, y), Offset(30 - width, y), _line(tint.accent));
    }
  }

  void _occasions(Canvas canvas) {
    canvas.drawCircle(const Offset(24, 9), 3, _line(tint.ink, 2));
    canvas.drawPath(
      Path()
        ..moveTo(15, 20)
        ..quadraticBezierTo(24, 6, 33, 20)
        ..close(),
      _ink,
    );
    final glass = Path()
      ..moveTo(17, 22)
      ..lineTo(31, 22)
      ..lineTo(34, 30)
      ..lineTo(29, 37)
      ..lineTo(19, 37)
      ..lineTo(14, 30)
      ..close();
    canvas.drawPath(glass, _accent);
    canvas.drawPath(glass, _line(tint.ink, 2));
    canvas.drawOval(const Rect.fromLTRB(21, 25, 27, 34), _paper);
    canvas.drawRect(const Rect.fromLTRB(18, 39, 30, 43), _ink);
  }

  @override
  bool shouldRepaint(_ToolPainter old) =>
      old.picture != picture || old.tint != tint;
}
