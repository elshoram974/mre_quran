import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/domain/recitation_prefs.dart';
import 'package:mre_quran/features/recitation/presentation/full_player_sheet.dart';

import '../../../helpers/recitation_bar_app.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Pumps a screen with a button that opens the sheet, plays Al-Baqarah from
/// its start (286 ayahs) and opens the sheet.
Future<RecitationBarHarness> _open(
  WidgetTester tester, {
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 844),
  double textScale = 1,
  AyahRef from = const AyahRef(2, 1),
  bool play = true,
}) async {
  final h = await pumpRecitationBar(
    tester,
    locale: locale,
    theme: theme,
    size: size,
    textScale: textScale,
    body: (context) => Center(
      child: TextButton(
        onPressed: () => showFullPlayer(context),
        child: const Text('open'),
      ),
    ),
  );
  if (play) {
    unawaited(h.controller.playFromAyah(from));
    await _settle(tester);
  }
  await tester.tap(find.text('open'));
  await _settle(tester);
  return h;
}

Iterable<Element> _buttons(WidgetTester tester) => find
    .descendant(
      of: find.byType(FullPlayerSheet),
      matching: find.byType(IconButton),
    )
    .evaluate();

void main() {
  testWidgets('shows the surah, ayah, juz, reciter and the controls', (
    tester,
  ) async {
    await _open(tester);
    expect(find.byType(FullPlayerSheet), findsOneWidget);
    expect(find.text('سورة البقرة'), findsOneWidget);
    expect(find.textContaining('آية ١ · الجزء ١'), findsOneWidget);
    expect(find.text('مشاري راشد العفاسي'), findsOneWidget);
    expect(find.text('قائمة التشغيل'), findsOneWidget);
    expect(find.byTooltip('إيقاف مؤقت'), findsOneWidget);
    expect(find.byTooltip('الآية السابقة'), findsOneWidget);
    expect(find.byTooltip('الآية التالية'), findsOneWidget);
    expect(find.byTooltip('إيقاف'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
  });

  testWidgets('English LTR', (tester) async {
    await _open(tester, locale: const Locale('en'));
    expect(find.text('Surah Al-Baqara'), findsOneWidget);
    expect(find.text('Playlist'), findsOneWidget);
    expect(find.textContaining('Ayah 1 · Juz 1'), findsOneWidget);
  });

  testWidgets('the playlist title shows when the queue has one', (
    tester,
  ) async {
    final h = await pumpRecitationBar(
      tester,
      body: (context) => Center(
        child: TextButton(
          onPressed: () => showFullPlayer(context),
          child: const Text('open'),
        ),
      ),
    );
    final reciter = RecitersCatalogue.byId('alafasy')!;
    unawaited(
      h.controller.playQueue(
        RecitationQueue(<RecitationItem>[
          RecitationItem(reciter: reciter, surah: 1, ayah: 1),
          RecitationItem(reciter: reciter, surah: 1, ayah: 2),
        ], title: 'ورد الصباح'),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(find.text('قائمة التشغيل: ورد الصباح'), findsOneWidget);
  });

  testWidgets('the queue is lazy: far items are not built', (tester) async {
    await _open(tester);
    expect(find.text('سورة البقرة · آية ٢'), findsOneWidget);
    expect(find.text('سورة البقرة · آية ٢٨٦'), findsNothing);
  });

  testWidgets('the current item is marked, the others are not', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    expect(find.byIcon(Icons.graphic_eq_rounded), findsOneWidget);
    expect(
      find.bySemanticsLabel('سورة البقرة · آية ١, يُشغَّل الآن'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('شغّل')), findsWidgets);
    handle.dispose();
  });

  testWidgets('tapping a queue item jumps to it', (tester) async {
    final h = await _open(tester);
    await tester.tap(find.text('سورة البقرة · آية ٣'));
    await _settle(tester);
    expect(h.state.index, 2);
    expect(h.state.item!.ayah, 3);
    // The list now starts at the ayah that plays.
    expect(find.text('سورة البقرة · آية ٢'), findsNothing);
    expect(find.byType(FullPlayerSheet), findsOneWidget);
  });

  testWidgets('tapping the current item changes nothing', (tester) async {
    final h = await _open(tester);
    final calls = h.engine.setCalls.length;
    await tester.tap(find.text('سورة البقرة · آية ١').last);
    await _settle(tester);
    expect(h.state.index, 0);
    expect(h.engine.setCalls.length, calls);
  });

  testWidgets('seeking moves the current clip', (tester) async {
    final h = await _open(tester, from: const AyahRef(2, 5));
    h.engine.length(const Duration(seconds: 10));
    h.engine.tick(const Duration(seconds: 1));
    await _settle(tester);
    expect(find.text('٠:٠١'), findsOneWidget);
    expect(find.text('٠:١٠'), findsOneWidget);
    await tester.tap(find.byType(Slider));
    await _settle(tester);
    final seek = h.engine.lastSeek!;
    expect(seek.inMilliseconds, inInclusiveRange(4000, 6000));
  });

  testWidgets('the seek bar cannot be moved before the length is known', (
    tester,
  ) async {
    final h = await _open(tester);
    expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
    expect(h.engine.lastSeek, isNull);
  });

  testWidgets('seek bar semantics: label and position of total', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final h = await _open(tester, from: const AyahRef(2, 5));
    h.engine.length(const Duration(seconds: 125));
    h.engine.tick(const Duration(seconds: 5));
    await _settle(tester);
    expect(find.bySemanticsLabel('موضع التلاوة في هذه الآية'), findsOneWidget);
    expect(find.semantics.byValue('٠:٠٥ من ٢:٠٥'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('transport, repeat, speed and stop reach the controller', (
    tester,
  ) async {
    final h = await _open(tester);
    await tester.tap(find.byTooltip('الآية التالية'));
    await _settle(tester);
    expect(h.state.index, 1);
    await tester.tap(find.byTooltip('الآية السابقة'));
    await _settle(tester);
    expect(h.state.index, 0);

    await tester.tap(find.byTooltip('إيقاف مؤقت'));
    await _settle(tester);
    expect(h.state.status, RecitationStatus.paused);
    await tester.tap(find.byTooltip('تشغيل'));
    await _settle(tester);
    expect(h.state.status, RecitationStatus.playing);

    await tester.tap(find.byTooltip('تكرار كل آية'));
    await _settle(tester);
    expect(h.prefs.prefs.repeat, 2);
    await tester.tap(find.byTooltip('سرعة التلاوة'));
    await _settle(tester);
    expect(h.engine.speed, 1.25);

    await tester.tap(find.byTooltip('إيقاف'));
    await _settle(tester);
    expect(h.state.status, RecitationStatus.idle);
    // The sheet closes with the recitation.
    expect(find.byType(FullPlayerSheet), findsNothing);
  });

  testWidgets('the reciter chip opens the reciter picker', (tester) async {
    await _open(tester);
    await tester.tap(find.text('مشاري راشد العفاسي'));
    await _settle(tester);
    expect(find.text('القارئ'), findsWidgets);
    expect(find.text('قائمة التشغيل'), findsOneWidget);
  });

  testWidgets('a failure says why and offers a retry', (tester) async {
    final h = await pumpRecitationBar(
      tester,
      body: (context) => Center(
        child: TextButton(
          onPressed: () => showFullPlayer(context),
          child: const Text('open'),
        ),
      ),
    );
    h.store.failure = AyahAudioFailure.network;
    h.engine.failWhen = (_) => true;
    unawaited(h.controller.playFromAyah(const AyahRef(1, 1)));
    await _settle(tester);
    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(find.text('لا يوجد اتصال، هذه الآية غير محفوظة'), findsOneWidget);
    h.store.failure = null;
    h.engine.failWhen = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await _settle(tester);
    expect(h.state.status, RecitationStatus.playing);
  });

  testWidgets('a repeat of many shows the infinity sign', (tester) async {
    final h = await pumpRecitationBar(
      tester,
      prefs: const RecitationPrefs(repeat: RecitationPrefs.maxRepeat),
      body: (context) => Center(
        child: TextButton(
          onPressed: () => showFullPlayer(context),
          child: const Text('open'),
        ),
      ),
    );
    unawaited(h.controller.playFromAyah(const AyahRef(1, 1)));
    await _settle(tester);
    await tester.tap(find.text('open'));
    await _settle(tester);
    expect(find.text('∞'), findsOneWidget);
  });

  for (final locale in const [Locale('ar'), Locale('en')]) {
    final rtl = locale.languageCode == 'ar';
    group('seek bar in ${locale.languageCode}', () {
      Future<RecitationBarHarness> openWithLength(WidgetTester tester) async {
        final h = await _open(
          tester,
          locale: locale,
          from: const AyahRef(2, 5),
        );
        h.engine.length(const Duration(seconds: 100));
        h.engine.tick(const Duration(seconds: 10));
        await _settle(tester);
        return h;
      }

      /// The elapsed label: the first time text of the bar.
      String elapsed(WidgetTester tester) {
        final labels = find.byWidgetPredicate(
          (w) =>
              w is Text &&
              RegExp(r'^[0-9٠-٩]+:[0-9٠-٩]{2}$').hasMatch(w.data ?? ''),
        );
        return tester.widget<Text>(labels.first).data!;
      }

      String time(int seconds) {
        final text =
            '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
        return rtl
            ? text.replaceAllMapped(
                RegExp('[0-9]'),
                (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)],
              )
            : text;
      }

      testWidgets('elapsed at the start side, total at the end side', (
        tester,
      ) async {
        await openWithLength(tester);
        final start = tester.getCenter(find.text(time(10))).dx;
        final end = tester.getCenter(find.text(time(100))).dx;
        expect(rtl ? start > end : start < end, isTrue);
        // The thumb of the bar sits on the same side as the elapsed time.
        final slider = tester.getRect(find.byType(Slider));
        final thumbAtStart = rtl
            ? slider.right - slider.width * 0.1
            : slider.left + slider.width * 0.1;
        expect((start - thumbAtStart).abs(), lessThan(slider.width * 0.25));
      });

      testWidgets('drag: thumb and label agree, then the seek is the same', (
        tester,
      ) async {
        final h = await openWithLength(tester);
        final box = tester.getRect(find.byType(Slider));
        final gesture = await tester.startGesture(
          Offset(
            rtl ? box.right - box.width * 0.1 : box.left + box.width * 0.1,
            box.center.dy,
          ),
        );
        // Towards the end of the bar: left in Arabic, right in English.
        await gesture.moveBy(Offset((rtl ? -1 : 1) * box.width * 0.4, 0));
        await tester.pump();
        final shown = elapsed(tester);
        // While the finger is down, nothing has been sent to the player.
        expect(h.engine.lastSeek, isNull);
        await gesture.up();
        await _settle(tester);
        final sent = h.engine.lastSeek!;
        expect(sent.inSeconds, greaterThan(10));
        expect(sent.inSeconds, lessThanOrEqualTo(100));
        expect(shown, time(sent.inSeconds));
        // No snap back: the label stays on the target.
        expect(elapsed(tester), shown);
        expect(h.state.position, sent);
        // Back towards the start.
        final back = await tester.startGesture(
          tester.getCenter(find.byType(Slider)),
        );
        await back.moveBy(Offset((rtl ? 1 : -1) * box.width * 0.3, 0));
        await tester.pump();
        final shownBack = elapsed(tester);
        await back.up();
        await _settle(tester);
        expect(shownBack, time(h.engine.lastSeek!.inSeconds));
        expect(h.engine.lastSeek!, lessThan(sent));
      });

      testWidgets('tap on the track lands on its time', (tester) async {
        final h = await openWithLength(tester);
        final box = tester.getRect(find.byType(Slider));
        // A quarter of the way along the reading direction.
        final x = rtl
            ? box.right - box.width * 0.75
            : box.left + box.width * 0.75;
        await tester.tapAt(Offset(x, box.center.dy));
        await _settle(tester);
        final sent = h.engine.lastSeek!.inSeconds;
        expect(sent, inInclusiveRange(65, 85));
        expect(elapsed(tester), time(sent));
      });

      testWidgets('the label stays on the target until the player is there', (
        tester,
      ) async {
        final h = await openWithLength(tester);
        h.engine.seekGate = Completer<void>();
        final box = tester.getRect(find.byType(Slider));
        final x = rtl
            ? box.right - box.width * 0.5
            : box.left + box.width * 0.5;
        await tester.tapAt(Offset(x, box.center.dy));
        await tester.pump();
        expect(elapsed(tester), isNot(time(10)));
        final target = elapsed(tester);
        h.engine.tick(const Duration(seconds: 10));
        await tester.pump();
        expect(elapsed(tester), target);
        h.engine.seekGate!.complete();
        await _settle(tester);
        expect(elapsed(tester), target);
      });

      testWidgets('a screen reader can step forward and back', (tester) async {
        final handle = tester.ensureSemantics();
        final h = await openWithLength(tester);
        final slider = find.semantics.byAction(SemanticsAction.increase);
        tester.semantics.increase(slider);
        await _settle(tester);
        final up = h.engine.lastSeek!;
        expect(up.inSeconds, greaterThan(10));
        expect(elapsed(tester), time(up.inSeconds));
        tester.semantics.decrease(slider);
        await _settle(tester);
        expect(h.engine.lastSeek!, lessThan(up));
        expect(elapsed(tester), time(h.engine.lastSeek!.inSeconds));
        handle.dispose();
      });

      testWidgets('unknown length: disabled, shown as --:--', (tester) async {
        await _open(tester, locale: locale);
        expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
        expect(find.text('--:--'), findsNWidgets(2));
      });

      testWidgets('previous and next point the way reading goes', (
        tester,
      ) async {
        await _open(tester, locale: locale);
        IconData iconOf(String tooltip) => tester
            .widget<Icon>(
              find.descendant(
                of: find.byTooltip(tooltip),
                matching: find.byType(Icon),
              ),
            )
            .icon!;
        final previous = iconOf(rtl ? 'الآية السابقة' : 'Previous ayah');
        final next = iconOf(rtl ? 'الآية التالية' : 'Next ayah');
        // skip_next draws a triangle pointing right.
        expect(
          next,
          rtl ? Icons.skip_previous_rounded : Icons.skip_next_rounded,
        );
        expect(
          previous,
          rtl ? Icons.skip_next_rounded : Icons.skip_previous_rounded,
        );
        // And "next" lies at the end side, "previous" at the start side.
        final nextX = tester
            .getCenter(find.byTooltip(rtl ? 'الآية التالية' : 'Next ayah'))
            .dx;
        final prevX = tester
            .getCenter(find.byTooltip(rtl ? 'الآية السابقة' : 'Previous ayah'))
            .dx;
        expect(rtl ? nextX < prevX : nextX > prevX, isTrue);
      });
    });
  }

  for (final (name, size) in <(String, Size)>[
    ('compact', const Size(360, 700)),
    ('medium', const Size(700, 900)),
    ('expanded', const Size(1200, 800)),
  ]) {
    for (final (mode, theme, scale) in <(String, ThemeData, double)>[
      ('light', AppTheme.light, 1.0),
      ('dark 2.0 text', AppTheme.dark, 2.0),
    ]) {
      testWidgets('$name, $mode: 48 dp targets, no overflow', (tester) async {
        await _open(tester, size: size, theme: theme, textScale: scale);
        final buttons = _buttons(tester).toList();
        expect(buttons, hasLength(4));
        for (final element in buttons) {
          final box = tester.getSize(
            find.byElementPredicate((e) => e == element),
          );
          expect(box.width, greaterThanOrEqualTo(AppTokens.minTarget));
          expect(box.height, greaterThanOrEqualTo(AppTokens.minTarget));
        }
        final words = find.descendant(
          of: find.byType(FullPlayerSheet),
          matching: find.byType(TextButton),
        );
        expect(words, findsNWidgets(2));
        for (final element in words.evaluate()) {
          final box = tester.getSize(
            find.byElementPredicate((e) => e == element),
          );
          expect(box.width, greaterThanOrEqualTo(AppTokens.minTarget));
          expect(box.height, greaterThanOrEqualTo(AppTokens.minTarget));
        }
        final slider = tester.getSize(find.byType(Slider));
        expect(slider.height, greaterThanOrEqualTo(AppTokens.minTarget));
        final chip = find.descendant(
          of: find.byType(FullPlayerSheet),
          matching: find.byType(InkWell),
        );
        expect(
          tester.getSize(chip.first).height,
          greaterThanOrEqualTo(AppTokens.minTarget),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('expanded: the content column is constrained', (tester) async {
    await _open(tester, size: const Size(1200, 800));
    final play = tester.getSize(find.byTooltip('إيقاف مؤقت'));
    expect(play.width, AppTokens.fullPlayButton);
    final row = tester.getSize(find.text('سورة البقرة · آية ٢'));
    expect(row.width, lessThan(AppTokens.fullPlayerMaxWidth));
  });

  testWidgets('the big controls sit below the queue (at the foot)', (
    tester,
  ) async {
    await _open(tester);
    final play = tester.getCenter(find.byTooltip('إيقاف مؤقت')).dy;
    final title = tester.getCenter(find.text('سورة البقرة')).dy;
    final queue = tester.getCenter(find.text('سورة البقرة · آية ٢')).dy;
    expect(play, greaterThan(queue));
    expect(queue, greaterThan(title));
  });
}
