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
import 'package:mre_quran/features/recitation/presentation/queue_seek_bar.dart';

import '../../../helpers/recitation_bar_app.dart';
import '../../../helpers/per_ayah_reciters.dart';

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

/// Opens the sheet over a queue of five ayahs of Al-Fatiha (2 to 6), each
/// [each] long, with the player [at] into the first: so the whole queue is
/// five times [each].
Future<RecitationBarHarness> _openFive(
  WidgetTester tester, {
  Locale locale = const Locale('ar'),
  Duration each = const Duration(seconds: 20),
  Duration at = const Duration(seconds: 10),
}) async {
  final h = await pumpRecitationBar(
    tester,
    locale: locale,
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
        for (var a = 2; a <= 6; a++)
          RecitationItem(reciter: reciter, surah: 1, ayah: a),
      ]),
    ),
  );
  await _settle(tester);
  h.engine.length(each);
  h.engine.tick(at);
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
  usePerAyahReciters();
  test('the item at a time is kept inside the queue', () {
    expect(QueueSeekBar.safeItemIndex(3, 0), isNull);
    expect(QueueSeekBar.safeItemIndex(9, 5), 4);
    expect(QueueSeekBar.safeItemIndex(-1, 5), 0);
    expect(QueueSeekBar.safeItemIndex(2, 5), 2);
  });

  testWidgets('shows the surah, ayah, juz, reciter and the controls', (
    tester,
  ) async {
    await _open(tester);
    expect(find.byType(FullPlayerSheet), findsOneWidget);
    expect(find.text('سورة البقرة'), findsNWidgets(2));
    // A surah opens with its basmala, which is named as itself.
    expect(find.textContaining('البسملة · الجزء ١'), findsOneWidget);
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
    expect(find.text('Surah Al-Baqara'), findsNWidgets(2));
    expect(find.text('Playlist'), findsOneWidget);
    expect(find.textContaining('Basmala · Juz 1'), findsOneWidget);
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

  testWidgets('it lists surahs; the ayahs left of this one are behind a '
      'button, built as they come into view', (tester) async {
    await _open(tester);
    expect(find.text('سورة البقرة'), findsNWidgets(2));
    expect(find.text('آية ١ من ٢٨٦'), findsOneWidget);
    expect(find.text('ثم سورة آل عمران'), findsOneWidget);
    expect(find.text('آية ٢'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('player-ayahs')));
    await _settle(tester);
    expect(find.text('آية ٢'), findsOneWidget);
    expect(find.text('آية ٢٨٦'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('player-ayahs')));
    await _settle(tester);
    expect(find.text('آية ٢'), findsNothing);
  });

  testWidgets('a queue that ends says no next surah', (tester) async {
    await _openFive(tester);
    expect(find.textContaining('ثم '), findsNothing);
  });

  testWidgets('the current surah is marked, the others are not', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    expect(find.byIcon(Icons.graphic_eq_rounded), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^سورة البقرة, آية ١ من ٢٨٦.*يُشغَّل الآن')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('شغّل')), findsWidgets);
    handle.dispose();
  });

  testWidgets('tapping an ayah jumps to it', (tester) async {
    final h = await _open(tester);
    await tester.tap(find.byKey(const ValueKey('player-ayahs')));
    await _settle(tester);
    await tester.ensureVisible(find.text('آية ٣'));
    await _settle(tester);
    await tester.tap(find.text('آية ٣'));
    await _settle(tester);
    expect(h.state.index, 2);
    expect(h.state.item!.ayah, 3);
    // The list now starts after the ayah that plays.
    expect(find.text('آية ٢'), findsNothing);
    expect(find.byType(FullPlayerSheet), findsOneWidget);
  });

  testWidgets('tapping the current surah plays nothing: it shows its ayahs', (
    tester,
  ) async {
    final h = await _open(tester);
    final calls = h.engine.setCalls.length;
    await tester.tap(find.text('سورة البقرة').last);
    await _settle(tester);
    expect(h.state.index, 0);
    expect(h.engine.setCalls.length, calls);
    expect(find.text('آية ٢'), findsOneWidget);
  });

  testWidgets('the seek bar spans the whole queue', (tester) async {
    final h = await _openFive(tester);
    expect(h.state.queueDuration, const Duration(seconds: 100));
    expect(h.state.queuePosition, const Duration(seconds: 10));
    expect(find.text('٠:١٠'), findsOneWidget);
    // Not all lengths are heard yet, so the whole is marked as an estimate.
    expect(find.text('نحو ١:٤٠'), findsOneWidget);
    expect(tester.widget<Slider>(find.byType(Slider)).max, 100000);
    await tester.tap(find.byType(Slider));
    await _settle(tester);
    // Half way through the queue is in the third ayah, 10 s into it.
    expect(h.state.index, 2);
    expect(h.state.queuePosition.inSeconds, inInclusiveRange(48, 52));
  });

  testWidgets('no known length: the bar is disabled and shows --:--', (
    tester,
  ) async {
    final h = await _open(tester);
    expect(h.state.queueDuration, isNull);
    expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
    expect(find.text('--:--'), findsNWidgets(2));
  });

  testWidgets('seek bar semantics: label and position of total', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _openFive(tester, at: const Duration(seconds: 5));
    expect(find.bySemanticsLabel('موضع التلاوة في السورة'), findsOneWidget);
    expect(find.semantics.byValue('٠:٠٥ من ١:٤٠'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('transport, repeat, speed and stop reach the controller', (
    tester,
  ) async {
    final h = await _open(tester);
    // After the basmala comes the ayah it opens, then the next one.
    await tester.tap(find.byTooltip('الآية التالية'));
    await _settle(tester);
    expect(h.state.index, 0);
    expect(h.state.basmalaPlaying, isFalse);
    expect(find.textContaining('آية ١ من ٢٨٦ · الجزء ١'), findsOneWidget);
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
      /// The elapsed label: the first plain time text of the bar.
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

      Offset at(Rect box, double share) => Offset(
        rtl ? box.right - box.width * share : box.left + box.width * share,
        box.center.dy,
      );

      testWidgets('elapsed at the start side, total at the end side', (
        tester,
      ) async {
        await _openFive(tester, locale: locale);
        final start = tester.getCenter(find.text(time(10))).dx;
        final end = tester
            .getCenter(find.textContaining(time(100), findRichText: false))
            .dx;
        expect(rtl ? start > end : start < end, isTrue);
      });

      testWidgets('drag: thumb, floating label and elapsed agree, and so '
          'does the seek', (tester) async {
        final h = await _openFive(tester, locale: locale);
        final box = tester.getRect(find.byType(Slider));
        final gesture = await tester.startGesture(at(box, 0.1));
        // Towards the end of the bar: left in Arabic, right in English.
        await gesture.moveBy(Offset((rtl ? -1 : 1) * box.width * 0.5, 0));
        await tester.pump();
        final shown = elapsed(tester);
        final label = tester.widget<Slider>(find.byType(Slider)).label!;
        // The floating label names the time and the ayah the thumb is on.
        expect(label, startsWith(shown));
        expect(label, contains(rtl ? 'آية' : 'Ayah'));
        // While the finger is down, nothing has been sent to the player.
        expect(h.state.index, 0);
        await gesture.up();
        await _settle(tester);
        final sent = h.state.queuePosition;
        expect(sent.inSeconds, greaterThan(10));
        expect(sent.inSeconds, lessThanOrEqualTo(100));
        expect(shown, time(sent.inSeconds));
        // No snap back: the label stays on the target.
        expect(elapsed(tester), shown);
        expect(tester.widget<Slider>(find.byType(Slider)).label, isNull);
        // Back towards the start.
        final back = await tester.startGesture(
          tester.getCenter(find.byType(Slider)),
        );
        await back.moveBy(Offset((rtl ? 1 : -1) * box.width * 0.3, 0));
        await tester.pump();
        final shownBack = elapsed(tester);
        await back.up();
        await _settle(tester);
        expect(shownBack, time(h.state.queuePosition.inSeconds));
        expect(h.state.queuePosition, lessThan(sent));
      });

      testWidgets('tap on the track lands on its time', (tester) async {
        final h = await _openFive(tester, locale: locale);
        final box = tester.getRect(find.byType(Slider));
        await tester.tapAt(at(box, 0.75));
        await _settle(tester);
        final sent = h.state.queuePosition.inSeconds;
        expect(sent, inInclusiveRange(65, 85));
        expect(elapsed(tester), time(sent));
        // The item it falls in is the one that plays.
        expect(h.state.index, 3);
      });

      testWidgets('the label stays on the target until the player is there', (
        tester,
      ) async {
        final h = await _openFive(tester, locale: locale);
        h.engine.loadGate = Completer<void>();
        final box = tester.getRect(find.byType(Slider));
        await tester.tapAt(at(box, 0.5));
        await tester.pump();
        final target = elapsed(tester);
        expect(target, isNot(time(10)));
        h.engine.tick(const Duration(seconds: 1));
        await tester.pump();
        expect(elapsed(tester), target);
        h.engine.loadGate!.complete();
        await _settle(tester);
        expect(elapsed(tester), target);
      });

      testWidgets('neither the bar nor the thumb moves when another length is '
          'heard under the finger', (tester) async {
        final h = await _openFive(tester, locale: locale);
        final box = tester.getRect(find.byType(Slider));
        final gesture = await tester.startGesture(at(box, 0.1));
        await gesture.moveBy(Offset((rtl ? -1 : 1) * box.width * 0.4, 0));
        await tester.pump();
        Slider slider() => tester.widget<Slider>(find.byType(Slider));
        final before = slider().value / slider().max;
        // The item is twice as long as it was laid out: the bar keeps its
        // length.
        h.engine.length(const Duration(seconds: 40));
        await tester.pump();
        expect(slider().max, 100000);
        expect(slider().value / slider().max, closeTo(before, 0.001));
        await gesture.up();
        await _settle(tester);
      });

      testWidgets('a target the player never reaches is dropped after a '
          'short while, not held for ever', (tester) async {
        final h = await _openFive(tester, locale: locale);
        h.engine.loadGate = Completer<void>();
        final box = tester.getRect(find.byType(Slider));
        await tester.tapAt(at(box, 0.5));
        await tester.pump();
        final target = elapsed(tester);
        await tester.pump(const Duration(seconds: 1));
        expect(elapsed(tester), target);
        await tester.pump(const Duration(seconds: 3));
        expect(elapsed(tester), time(h.state.queuePosition.inSeconds));
        h.engine.loadGate!.complete();
        await _settle(tester);
      });

      testWidgets('a screen reader can step forward and back', (tester) async {
        final handle = tester.ensureSemantics();
        final h = await _openFive(tester, locale: locale);
        tester.semantics.increase(
          find.semantics.byAction(SemanticsAction.increase),
        );
        await _settle(tester);
        final up = h.state.queuePosition;
        expect(up.inSeconds, greaterThan(10));
        expect(elapsed(tester), time(up.inSeconds));
        tester.semantics.decrease(
          find.semantics.byAction(SemanticsAction.decrease),
        );
        await _settle(tester);
        expect(h.state.queuePosition, lessThan(up));
        expect(elapsed(tester), time(h.state.queuePosition.inSeconds));
        handle.dispose();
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
        expect(buttons, hasLength(10));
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
        // The ayahs' button may stand below the fold at the largest text.
        expect(words, findsAtLeastNWidgets(2));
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
    final row = tester.getSize(find.text('ثم سورة آل عمران'));
    expect(row.width, lessThan(AppTokens.fullPlayerMaxWidth));
  });

  testWidgets('the big controls sit below the queue (at the foot)', (
    tester,
  ) async {
    await _open(tester);
    final play = tester.getCenter(find.byTooltip('إيقاف مؤقت')).dy;
    final title = tester.getCenter(find.text('سورة البقرة').first).dy;
    final queue = tester.getCenter(find.text('سورة البقرة').last).dy;
    expect(play, greaterThan(queue));
    expect(queue, greaterThan(title));
  });
}
