import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/presentation/player_controls.dart';

import '../../../helpers/recitation_bar_app.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

void main() {
  for (final (locale, forward, back, next) in [
    ('ar', 'تقديم ١٠ ثوانٍ', 'رجوع ١٠ ثوانٍ', 'الآية التالية'),
    ('en', 'Forward 10 seconds', 'Back 10 seconds', 'Next ayah'),
  ]) {
    testWidgets('$locale: ten seconds by default, and what the buttons do can '
        'be changed', (tester) async {
      final h = await pumpRecitationBar(
        tester,
        locale: Locale(locale),
        size: const Size(320, 640),
        textScale: 2,
        body: (context) => Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Consumer(
              builder: (context, ref, _) => PlayerTransport(
                status: ref.watch(
                  recitationControllerProvider.select((s) => s.status),
                ),
                playSize: AppTokens.fullPlayButton,
              ),
            ),
            TextButton(
              onPressed: () => showPlayerButtonsSheet(context),
              child: const Text('choose'),
            ),
          ],
        ),
      );
      unawaited(h.controller.playFromAyah(const AyahRef(1, 1)));
      await _settle(tester);
      expect(find.byTooltip(forward), findsOneWidget);
      expect(find.byTooltip(back), findsOneWidget);
      expect(find.byTooltip(next), findsOneWidget);
      // Back is at the start of the row, forward toward its end.
      final backX = tester.getCenter(find.byTooltip(back)).dx;
      final forwardX = tester.getCenter(find.byTooltip(forward)).dx;
      expect(backX < forwardX, locale == 'en');

      // Ten seconds on, then back again across the end of an ayah.
      final start = h.state.queuePosition;
      await tester.tap(find.byTooltip(forward));
      await _settle(tester);
      expect(h.state.queuePosition - start, const Duration(seconds: 10));
      final ayah = h.state.item!.ayah;
      await tester.tap(find.byTooltip(back));
      await _settle(tester);
      expect(h.state.queuePosition, start);
      expect(h.state.item!.ayah, lessThanOrEqualTo(ayah));

      await tester.tap(find.text('choose'));
      await _settle(tester);
      for (final choice in [
        if (locale == 'ar') ...['١٥ ث', 'سورة'] else ...['15s', 'Surah'],
      ]) {
        await tester.ensureVisible(find.text(choice));
        await _settle(tester);
        await tester.tap(find.text(choice));
        await _settle(tester);
      }
      await _settle(tester);
      final prefs = h.container.read(recitationPrefsProvider).value!;
      expect(prefs.skipSeconds, 15);
      expect(prefs.stepBySurah, isTrue);
      expect(
        find.byTooltip(locale == 'ar' ? 'السورة التالية' : 'Next surah'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
