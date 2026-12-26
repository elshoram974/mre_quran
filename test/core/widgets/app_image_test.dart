import 'dart:convert';
import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/widgets/app_art.dart';
import 'package:mre_quran/core/widgets/app_image.dart';

/// A one-pixel PNG.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

const _svg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 4 4">'
    '<rect width="4" height="4" fill="#167A63"/></svg>';

const _stand = Text('stand', textDirection: TextDirection.ltr);

Future<void> _show(WidgetTester tester, String source) async {
  // A new tree, so nothing of the last picture stands in for this one.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: AppImage(source, width: 32, height: 32, fallback: _stand),
      ),
    ),
  );
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump();
  }
}

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('app_image'));
  tearDown(() => folder.deleteSync(recursive: true));

  test('the kind is told by the end of the name', () {
    expect(AppImageKind.of('assets/a.vec'), AppImageKind.compiled);
    expect(AppImageKind.of('https://x.org/A.SVG?v=2'), AppImageKind.svg);
    for (final name in ['a.png', 'a.jpg', 'a.webp', 'a.gif', 'a']) {
      expect(AppImageKind.of(name), AppImageKind.raster, reason: name);
    }
  });

  testWidgets('a PNG and an SVG file are shown', (tester) async {
    final png = File('${folder.path}/a.png')..writeAsBytesSync(_png);
    await _show(tester, png.path);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('stand'), findsNothing, reason: 'png');

    final svg = File('${folder.path}/a.svg')..writeAsStringSync(_svg);
    await _show(tester, svg.path);
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('stand'), findsNothing, reason: 'svg');
  });

  testWidgets('a picture that cannot be read leaves the fallback', (
    tester,
  ) async {
    for (final source in [
      'assets/none.png',
      'assets/none.svg',
      'assets/none.vec',
      '${folder.path}/none.png',
      '${folder.path}/none.vec',
    ]) {
      await _show(tester, source);
      expect(find.text('stand'), findsOneWidget, reason: source);
      expect(tester.takeException(), isNull, reason: source);
    }
  });

  test('a picture put in by hand takes the place of the built one', () {
    const built = 'assets/tools/qibla.vec';
    expect(pictureFile(built, {}), isNull);
    expect(pictureFile(built, {built}), built);
    expect(
      pictureFile(built, {built, 'assets/tools/qibla.png'}),
      'assets/tools/qibla.png',
    );
    expect(
      pictureFile(built, {'assets/tools/qibla.svg'}),
      'assets/tools/qibla.svg',
    );
    expect(pictureFile(built, {'assets/tools/qibla2.png'}), isNull);
  });
}
