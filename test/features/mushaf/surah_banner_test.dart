import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_ornaments.dart';
import 'package:mre_quran/features/mushaf/presentation/surah_banner.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/quran_fonts.dart';

void main() {
  setUpAll(() => loadQuranFonts(mushafScript: true, readings: true));

  test('a frame with no room paints nothing, in every style', () {
    const ink = Color(0xFF000000);
    for (final style in SurahFrameStyle.values) {
      for (final size in const [Size(360, 0), Size.zero, Size(0, 56)]) {
        final recorder = ui.PictureRecorder();
        SurahFramePainter(
          style: style,
          paper: ink,
          band: ink,
          stroke: ink,
        ).paint(Canvas(recorder), size);
        recorder.endRecording().dispose();
      }
    }
  });

  testWidgets('a surah\'s name is drawn in the middle of its frame, in every '
      'script and frame', (tester) async {
    final metadata = QuranMetadataParser.parse(
      File('assets/quran/quran-data.xml').readAsStringSync(),
    );
    const size = Size(360, 56);
    const ink = Color(0xFFFF0000);
    const clear = Color(0x00000000);
    for (final family in [
      'AmiriQuran',
      'KfgqpcHafs',
      'KfgqpcWarsh',
      'KfgqpcQalon',
      'KfgqpcDouri',
      'KfgqpcShubah',
    ]) {
      for (final style in SurahFrameStyle.values) {
        // Names with tall letters: the middle of the ink is the middle of
        // the name as it is seen.
        for (final number in [1, 2, 112, 114]) {
          final boundary = GlobalKey();
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: appLocalizationsDelegates,
              home: Center(
                child: RepaintBoundary(
                  key: boundary,
                  child: SizedBox.fromSize(
                    size: size,
                    // Only the name is drawn, so every inked pixel is it.
                    child: SurahBanner(
                      surah: metadata.surah(number),
                      style: style,
                      fontFamily: family,
                      ink: ink,
                      paper: clear,
                      band: clear,
                      stroke: clear,
                    ),
                  ),
                ),
              ),
            ),
          );
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final pixels = (await tester.runAsync(() async {
            final image = await render.toImage();
            return image.toByteData(format: ui.ImageByteFormat.rawRgba);
          }))!;
          final width = size.width.toInt();
          final height = size.height.toInt();
          var top = height, bottom = -1, start = width, end = -1;
          for (var y = 0; y < height; y++) {
            for (var x = 0; x < width; x++) {
              if (pixels.getUint8((y * width + x) * 4 + 3) > 40) {
                if (y < top) top = y;
                if (y > bottom) bottom = y;
                if (x < start) start = x;
                if (x > end) end = x;
              }
            }
          }
          final reason = '$family, ${style.name}, surah $number';
          expect(bottom, greaterThan(top), reason: reason);
          expect(
            (top + bottom + 1) / 2,
            closeTo(height / 2, 1),
            reason: reason,
          );
          expect((start + end + 1) / 2, closeTo(width / 2, 1), reason: reason);
        }
      }
    }
  });

  testWidgets('the name follows the app\'s language', (tester) async {
    final metadata = QuranMetadataParser.parse(
      File('assets/quran/quran-data.xml').readAsStringSync(),
    );
    final surah = metadata.surah(2);
    for (final (language, title) in [
      ('ar', 'سورة ${surah.arabicName}'),
      ('en', 'Surah ${surah.transliteration}'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Center(
            child: SizedBox(
              width: 360,
              height: 56,
              child: SurahBanner(surah: surah),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget, reason: language);
    }
  });
}
