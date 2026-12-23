import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_cover.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/quran_fonts.dart';

/// The middle of the foil drawn inside [area] of a cover, in its own points.
Offset _inkMiddle(ByteData pixels, Rect area, Color foil) {
  var box = Rect.zero;
  for (var y = area.top.round(); y < area.bottom.round(); y++) {
    for (var x = area.left.round(); x < area.right.round(); x++) {
      final at = (y * 300 + x) * 4;
      final off =
          (pixels.getUint8(at) - foil.r * 255).abs() +
          (pixels.getUint8(at + 1) - foil.g * 255).abs() +
          (pixels.getUint8(at + 2) - foil.b * 255).abs();
      if (off > 110) continue;
      final dot = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
      box = box == Rect.zero ? dot : box.expandToInclude(dot);
    }
  }
  return box.center;
}

void main() {
  setUpAll(loadQuranFonts);

  // The front's face at the design size, its spine hinge on the right.
  const face = Rect.fromLTWH(0, 0, 286, 435);
  final medallion = Rect.fromCenter(
    center: face.center.translate(0, -8),
    width: 62,
    height: 62,
  );
  final plate = Rect.fromCenter(
    center: Offset(face.center.dx, face.bottom - 56),
    width: face.width * 0.42 - 10,
    height: 26,
  );

  testWidgets('the Arabic lettering sits in the middle of its places', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(300, 435);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final edition in MushafEditions.all) {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RepaintBoundary(
            key: key,
            child: MushafCover(edition: edition),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final pixels = (await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        image.dispose();
        return data;
      }))!;
      final foil = mushafBindingOf(edition).foil;
      for (final area in [medallion, plate]) {
        final ink = _inkMiddle(pixels, area, foil);
        expect(
          ink.dy,
          moreOrLessEquals(area.center.dy, epsilon: 2.5),
          reason: '${edition.id} in $area',
        );
        expect(
          ink.dx,
          moreOrLessEquals(area.center.dx, epsilon: 3),
          reason: '${edition.id} in $area',
        );
      }
    }
  });
}
