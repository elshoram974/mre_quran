import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/fallback_assets/fallback_art.dart';
import 'package:mre_quran/core/widgets/app_art.dart';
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
    for (final picture in ToolPicture.values) {
      expect(File(picture.asset).existsSync(), isTrue, reason: picture.name);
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
}
