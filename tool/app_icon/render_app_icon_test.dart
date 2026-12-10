// Draws the app icon, Mushafi's own design: an open Mushaf in cream inside a
// gold eight-pointed star, on deep navy.
//
// Writes the 1024 masters in app_assets/icon, the stores' 512 icon and iOS's
// launch star. Every platform size is then made from the masters by
// flutter_launcher_icons (flutter_launcher_icons.yaml):
//
//   flutter test tool/app_icon/render_app_icon_test.dart
//   dart pub global run flutter_launcher_icons
//
// Android's launch star is a vector: res/drawable/splash_star.xml.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const Color _navy = Color(0xFF161B26);
const Color _navyDeep = Color(0xFF0E121A);
const Color _gold = Color(0xFFE3C27A);
const Color _cream = Color(0xFFF4EBD8);

const String _icons = 'app_assets/icon';

/// What is drawn.
enum _Layer {
  /// The whole icon, square to the edges: iOS and the stores round it.
  full,

  /// The whole icon with round corners and clear around them: the icon of an
  /// Android too old for adaptive ones, which shows it as it is.
  rounded,

  /// The mark alone on clear, the size it has in the whole icon: iOS's dark and
  /// tinted forms.
  mark,

  /// The mark inside Android's safe zone, for the adaptive foreground.
  foreground,

  /// The one-colour form inside the safe zone, for themed icons.
  monochrome,

  /// The one-colour form as large as the canvas allows.
  mono,
}

void main() {
  testWidgets('renders the app icon', (tester) async {
    await tester.runAsync(() async {
      const masters = {
        'mushafi-icon-1024.png': _Layer.full,
        'mushafi-icon-rounded-1024.png': _Layer.rounded,
        'mushafi-mark-1024.png': _Layer.mark,
        'mushafi-foreground-1024.png': _Layer.foreground,
        'mushafi-monochrome-1024.png': _Layer.monochrome,
        'mushafi-mono-1024.png': _Layer.mono,
      };
      for (final MapEntry(key: file, value: layer) in masters.entries) {
        await _write('$_icons/$file', 1024, layer);
      }
      await _write('app_assets/store/icon-512.png', 512, _Layer.full);
      const launch = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';
      for (final (file, scale) in [
        ('LaunchImage.png', 1),
        ('LaunchImage@2x.png', 2),
        ('LaunchImage@3x.png', 3),
      ]) {
        await _writeWith('$launch/$file', 96.0 * scale, _launchStar);
      }
    });
  });
}

Future<void> _write(String path, double size, _Layer layer) =>
    _writeWith(path, size, (canvas, side) => _paint(canvas, side, layer));

Future<void> _writeWith(
  String path,
  double size,
  void Function(Canvas canvas, double side) draw,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final side = size.roundToDouble();
  draw(canvas, side);
  final image = await recorder.endRecording().toImage(
    side.toInt(),
    side.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void _paint(Canvas canvas, double s, _Layer layer) {
  final centre = Offset(s / 2, s / 2);
  final mono = layer == _Layer.mono || layer == _Layer.monochrome;
  final gold = mono ? Colors.white : _gold;
  final cream = mono ? Colors.white : _cream;

  if (layer == _Layer.full || layer == _Layer.rounded) {
    final paper = Paint()
      ..shader = ui.Gradient.radial(centre, s * 0.7, [_navy, _navyDeep]);
    final square = Offset.zero & Size.square(s);
    if (layer == _Layer.rounded) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(square, Radius.circular(s * 0.225)),
        paper,
      );
    } else {
      canvas.drawRect(square, paper);
    }
  }

  // The star's reach from the centre, as a share of the side. Android's
  // launchers always show the middle 66 of 108, a radius of 0.305.
  final radius =
      s *
      switch (layer) {
        _Layer.full || _Layer.rounded => 0.37,
        _Layer.mark => 0.37,
        _Layer.mono => 0.46,
        _Layer.foreground || _Layer.monochrome => 0.26,
      };

  // The star: two squares, outlined, lightly filled.
  final star = Path();
  for (final start in [0.0, math.pi / 4]) {
    final square = Path();
    for (var i = 0; i < 4; i++) {
      final a = start + i * math.pi / 2 - math.pi / 2;
      final p = centre + Offset(math.cos(a), math.sin(a)) * radius;
      i == 0 ? square.moveTo(p.dx, p.dy) : square.lineTo(p.dx, p.dy);
    }
    star.addPath(square..close(), Offset.zero);
  }
  if (!mono) {
    canvas.drawPath(star, Paint()..color = _gold.withValues(alpha: 0.12));
  }
  canvas.drawPath(
    star,
    Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.075
      ..strokeJoin = StrokeJoin.round,
  );

  // The open Mushaf: two pages rising from the spine, their top and bottom
  // edges bowed like a book's, on a darker leaf that gives them thickness.
  // The one-colour form is tinted by its alpha alone, so what is drawn in
  // another colour on the pages is cut out of them there.
  canvas.saveLayer(Offset.zero & Size.square(s), Paint());
  final half = radius * 0.54;
  final top = centre.dy - radius * 0.28;
  final bottom = centre.dy + radius * 0.26;
  final bow = radius * 0.07;
  Path pageOf(double side, double drop) => Path()
    ..moveTo(centre.dx, top + bow + drop)
    ..quadraticBezierTo(
      centre.dx + side * half * 0.45,
      top - bow + drop,
      centre.dx + side * half,
      top + drop,
    )
    ..lineTo(centre.dx + side * half, bottom + drop)
    ..quadraticBezierTo(
      centre.dx + side * half * 0.45,
      bottom - bow + drop,
      centre.dx,
      bottom + bow + drop,
    )
    ..close();
  for (final side in [-1.0, 1.0]) {
    if (!mono) {
      canvas.drawPath(
        pageOf(side, radius * 0.05),
        Paint()..color = const Color(0xFFC9B48A),
      );
    }
    canvas.drawPath(pageOf(side, 0), Paint()..color = cream);
    // Lines of text on the page.
    final ink = Paint()
      ..color = _navy.withValues(alpha: 0.5)
      ..blendMode = mono ? BlendMode.clear : BlendMode.srcOver
      ..strokeWidth = radius * 0.028
      ..strokeCap = StrokeCap.round;
    for (var line = 1; line <= 4; line++) {
      final y = top + bow * 0.6 + (bottom - top) * line / 5.2;
      canvas.drawLine(
        Offset(centre.dx + side * half * 0.2, y),
        Offset(centre.dx + side * half * 0.82, y - bow * 0.35),
        ink,
      );
    }
  }
  // The spine.
  canvas
    ..drawLine(
      Offset(centre.dx, top + bow),
      Offset(centre.dx, bottom + bow),
      Paint()
        ..color = _gold
        ..blendMode = mono ? BlendMode.clear : BlendMode.srcOver
        ..strokeWidth = radius * 0.04,
    )
    ..restore();
}

/// The launch star in the gold accent, as Android draws it at rest:
/// two squares of radius 0.43 of the side, lightly filled, and a disc.
void _launchStar(Canvas canvas, double s) {
  const gold = Color(0xFF8A6416);
  final centre = Offset(s / 2, s / 2);
  final radius = s / 2 * 0.86;
  final star = Path();
  for (final start in [0.0, math.pi / 4]) {
    final square = Path();
    for (var i = 0; i < 4; i++) {
      final a = start + i * math.pi / 2 - math.pi / 2;
      final p = centre + Offset(math.cos(a), math.sin(a)) * radius;
      i == 0 ? square.moveTo(p.dx, p.dy) : square.lineTo(p.dx, p.dy);
    }
    star.addPath(square..close(), Offset.zero);
  }
  canvas
    ..drawPath(star, Paint()..color = gold.withValues(alpha: 0.14))
    ..drawPath(
      star,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.035
        ..strokeJoin = StrokeJoin.round,
    )
    ..drawCircle(centre, radius * 0.16, Paint()..color = gold);
}
