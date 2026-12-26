import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/recitation/presentation/queue_seek_bar.dart';

import '../../../helpers/listen_page_app.dart';
import '../../../helpers/per_ayah_reciters.dart';

Slider _slider(WidgetTester tester) => tester.widget<Slider>(
  find.descendant(of: find.byType(QueueSeekBar), matching: find.byType(Slider)),
);

String _time(int seconds, bool rtl) {
  final text = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  return rtl
      ? text.replaceAllMapped(
          RegExp('[0-9]'),
          (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)],
        )
      : text;
}

void main() {
  usePerAyahReciters();
  for (final locale in const [Locale('ar'), Locale('en')]) {
    final rtl = locale.languageCode == 'ar';
    group('now-playing card in ${locale.languageCode}', () {
      Future<ListenPageHarness> playing(WidgetTester tester) async {
        final h = await pumpListenPage(tester, locale: locale);
        unawaited(h.controller.playSurah(1));
        await settle(tester);
        return h;
      }

      testWidgets('has a real slider, disabled until a length is known', (
        tester,
      ) async {
        await playing(tester);
        expect(find.byType(QueueSeekBar), findsOneWidget);
        expect(_slider(tester).onChanged, isNull);
        expect(find.text('--:--'), findsNWidgets(2));
      });

      testWidgets('the thumb and the elapsed label follow the player', (
        tester,
      ) async {
        final h = await playing(tester);
        h.engine.length(const Duration(seconds: 20));
        h.engine.tick(const Duration(seconds: 3));
        await settle(tester);
        expect(_slider(tester).onChanged, isNotNull);
        final first = _slider(tester).value;
        expect(first, h.state.queuePosition.inMilliseconds.toDouble());
        expect(find.text(_time(3, rtl)), findsOneWidget);

        h.engine.tick(const Duration(seconds: 8));
        await settle(tester);
        expect(_slider(tester).value, greaterThan(first));
        expect(find.text(_time(8, rtl)), findsOneWidget);
        expect(_slider(tester).max, h.state.queueDuration!.inMilliseconds);
      });

      testWidgets('on the hero card the bar is drawn in its own inks', (
        tester,
      ) async {
        final h = await playing(tester);
        h.engine.length(const Duration(seconds: 20));
        await settle(tester);
        final scheme = Theme.of(tester.element(find.byType(QueueSeekBar)))
            .colorScheme;
        final theme = SliderTheme.of(tester.element(find.byType(Slider)));
        expect(theme.activeTrackColor, scheme.onPrimaryContainer);
        expect(theme.thumbColor, scheme.onPrimaryContainer);
        expect(theme.valueIndicatorColor, scheme.onPrimaryContainer);
        expect(theme.valueIndicatorTextStyle!.color, scheme.primaryContainer);
      });

      testWidgets('dragging seeks and the label agrees with the target', (
        tester,
      ) async {
        final h = await playing(tester);
        h.engine.length(const Duration(seconds: 20));
        h.engine.tick(const Duration(seconds: 1));
        await settle(tester);
        final box = tester.getRect(find.byType(Slider));
        final start = Offset(
          rtl ? box.right - box.width * 0.1 : box.left + box.width * 0.1,
          box.center.dy,
        );
        final gesture = await tester.startGesture(start);
        await gesture.moveBy(Offset((rtl ? -1 : 1) * box.width * 0.3, 0));
        await tester.pump();
        final label = _slider(tester).label!;
        await gesture.up();
        await settle(tester);
        final sent = h.state.queuePosition;
        expect(sent.inSeconds, greaterThan(1));
        expect(label, startsWith(_time(sent.inSeconds, rtl)));
        expect(find.text(_time(sent.inSeconds, rtl)), findsOneWidget);
      });
    });
  }
}
