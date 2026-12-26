import 'dart:typed_data';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/fallback_assets/fallback_art.dart';
import 'package:mre_quran/core/widgets/app_art.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/adhkar/presentation/adhkar_art.dart';
import 'package:mre_quran/features/recitation/presentation/listen_art.dart';
import 'package:mre_quran/features/tools/presentation/tool_art.dart';
import 'package:vector_graphics/vector_graphics.dart';

Widget _all({Set<String>? bundled}) => ProviderScope(
  overrides: [
    if (bundled != null)
      bundledAssetsProvider.overrideWith((ref) async => bundled),
  ],
  child: MaterialApp(
    home: Wrap(
      children: [
        for (final picture in ToolPicture.values)
          AppArt(
            asset: picture.asset,
            draw: picture.draw,
            disc: Colors.white,
            size: 64,
          ),
      ],
    ),
  ),
);

final Finder _drawn = find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is FallbackArtPainter,
);

/// Lets the bundle be read, which takes real time.
Future<void> _load(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
}

void main() {
  test('every picture has its file', () {
    for (final asset in [
      for (final p in ToolPicture.values) p.asset,
      for (final p in AdhkarPicture.values) p.asset,
      for (final p in ListenPicture.values) p.asset,
    ]) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
    }
  });

  testWidgets('an app that carries the pictures shows them', (tester) async {
    await tester.pumpWidget(_all());
    await _load(tester);
    expect(
      find.byType(VectorGraphic),
      findsNWidgets(ToolPicture.values.length),
    );
    expect(_drawn, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no disc is empty while the pictures are read', (tester) async {
    await tester.pumpWidget(_all());
    expect(_drawn, findsNWidgets(ToolPicture.values.length));
  });

  testWidgets('a patched app without them draws them', (tester) async {
    await tester.pumpWidget(_all(bundled: const {}));
    await _load(tester);
    expect(find.byType(VectorGraphic), findsNothing);
    expect(_drawn, findsNWidgets(ToolPicture.values.length));
    expect(tester.takeException(), isNull);
  });

  testWidgets('each drawing looks as its picture does', (tester) async {
    await tester.runAsync(() async {
      for (final picture in [
        for (final p in ToolPicture.values) (p.asset, p.draw),
        for (final p in AdhkarPicture.values) (p.asset, p.draw),
        for (final p in ListenPicture.values) (p.asset, p.draw),
      ]) {
        final shipped = await vg.loadPicture(
          AssetBytesLoader(picture.$1),
          null,
        );
        final a = await _pixels(
          (canvas) => canvas.drawPicture(shipped.picture),
        );
        final b = await _pixels(picture.$2);
        shipped.picture.dispose();
        var total = 0;
        var worst = 0;
        for (var i = 0; i < a.length; i++) {
          final difference = (a[i] - b[i]).abs();
          total += difference;
          if (difference > worst) worst = difference;
        }
        final mean = total / a.length;
        // ignore: avoid_print, the figures the owner asks for
        print('${picture.$1}: mean ${mean.toStringAsFixed(3)}, max $worst');
        expect(mean, lessThan(0.5), reason: picture.$1);
      }
    });
  });
}

/// What [draw] paints on the 64-unit square, four pixels to a unit.
Future<Uint8List> _pixels(void Function(Canvas canvas) draw) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder)..scale(4));
  final picture = recorder.endRecording();
  final image = await picture.toImage(256, 256);
  picture.dispose();
  final data = (await image.toByteData())!;
  image.dispose();
  return data.buffer.asUint8List();

  test('ruqyah has its own picture, told by its group', () {
    AdhkarPicture of(String id) => AdhkarPicture.of(
      AdhkarGroup(id: id, titles: const {'ar': 'x'}, icon: AdhkarIcon.worry),
    );
    expect(of('ruqya'), AdhkarPicture.ruqya);
    expect(of('hardship'), AdhkarPicture.worry);
  });
}
