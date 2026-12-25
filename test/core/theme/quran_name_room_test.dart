import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';

import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/quran_fonts.dart';

/// How far the ink of [text] in [style] reaches below its line box.
Future<double> _below(String text, TextStyle style) async {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.rtl,
  )..layout();
  final width = painter.width.ceil() + 40;
  final height = painter.height.ceil() + 40;
  final recorder = ui.PictureRecorder();
  painter.paint(ui.Canvas(recorder), const Offset(20, 0));
  final image = await recorder.endRecording().toImage(width, height);
  final data = (await image.toByteData())!;
  for (var y = height - 1; y >= 0; y--) {
    for (var x = 0; x < width; x++) {
      if (data.getUint8((y * width + x) * 4 + 3) > 40) {
        return y + 1 - painter.height;
      }
    }
  }
  return 0;
}

void main() {
  testWidgets('no surah name in the Quran font reaches past the room kept '
      'under it', (tester) async {
    await tester.runAsync(() async {
      await loadQuranFonts();
      final metadata = await FakeQuranMetadataSource().load();
      // As the index row writes it.
      final style = AppTheme.light.textTheme.titleLarge!.copyWith(
        fontFamily: AppTokens.quranFontFamily,
        height: 1.7,
      );
      for (final surah in metadata.surahs) {
        expect(
          await _below(surah.arabicName, style),
          lessThan(AppTokens.quranNameRoom),
          reason: surah.arabicName,
        );
      }
    });
  });
}
