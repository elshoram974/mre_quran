import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';
import 'package:mre_quran/features/recitation/presentation/listen_page.dart';
import 'package:mre_quran/features/recitation/presentation/listen_repeat.dart';

import '../../../helpers/fake_ayah_audio_store.dart';
import '../../../helpers/listen_page_app.dart';

const _saved = LastPlayed(
  reciterId: 'alafasy',
  kind: LastPlayedKind.surah,
  surah: 18,
  ayah: 5,
  positionMs: 6000,
);

Finder _text(String text) => find.textContaining(text);

void main() {
  testWidgets('first time: an invitation and the quick starts, no continue', (
    tester,
  ) async {
    await pumpListenPage(tester);
    expect(_text('اختر ما تسمعه الآن'), findsOneWidget);
    expect(_text('تابع من حيث توقفت'), findsNothing);
    expect(_text('من البداية'), findsOneWidget);
    expect(_text('سورة الملك'), findsOneWidget);
    expect(_text('سورة الكهف'), findsOneWidget);
    expect(_text('آية الكرسي'), findsOneWidget);
  });

  testWidgets('with a last played: the continue card resumes it', (
    tester,
  ) async {
    final h = await pumpListenPage(tester, lastPlayed: _saved);
    expect(_text('تابع من حيث توقفت'), findsOneWidget);
    expect(_text('الكهف'), findsWidgets);
    await tester.tap(find.widgetWithText(FilledButton, 'تابع الاستماع'));
    await settle(tester);
    expect(h.state.item!.surah, 18);
    expect(h.state.item!.ayah, 5);
    expect(h.state.status, RecitationStatus.playing);
    // The place is gone to once the player knows how long the ayah is.
    h.engine.length(const Duration(seconds: 30));
    await settle(tester);
    expect(h.engine.lastSeek, const Duration(milliseconds: 6000));
  });

  testWidgets('now playing: live play and pause, next, and the card swaps', (
    tester,
  ) async {
    final h = await pumpListenPage(tester, lastPlayed: _saved);
    await h.controller.playSurah(67);
    await settle(tester);
    expect(_text('يُشغَّل الآن'), findsOneWidget);
    expect(_text('تابع من حيث توقفت'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    await tester.tap(find.byTooltip('إيقاف مؤقت'));
    await settle(tester);
    expect(h.state.status, RecitationStatus.paused);
    expect(find.byTooltip('تشغيل'), findsOneWidget);

    final ayah = h.state.item!.ayah;
    await tester.tap(find.byTooltip('الآية التالية'));
    await settle(tester);
    expect(h.state.item!.ayah, ayah + 1);
  });

  testWidgets('now playing: the play button wears the shared primary colours, '
      'the line follows the whole queue', (tester) async {
    final h = await pumpListenPage(tester);
    await h.controller.playSurah(67);
    await settle(tester);
    final scheme = Theme.of(tester.element(find.byType(ListenPage)))
        .colorScheme;
    final play = tester.widget<IconButton>(
      find
          .ancestor(
            of: find.byTooltip('إيقاف مؤقت'),
            matching: find.byType(IconButton),
          )
          .first,
    );
    expect(play.style!.backgroundColor!.resolve({}), scheme.primary);
    expect(play.style!.foregroundColor!.resolve({}), scheme.onPrimary);

    double fill() => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value!;
    final before = fill();
    h.engine.tick(const Duration(seconds: 5));
    await settle(tester);
    // Without a known length of the whole queue the line has no fill.
    expect(h.state.queueDuration, isNull);
    expect(fill(), before);
    expect(fill(), 0);
  });

  testWidgets('a quick start plays at once with the current reciter', (
    tester,
  ) async {
    final h = await pumpListenPage(tester);
    await tester.tap(_text('سورة الملك'));
    await settle(tester);
    expect(h.state.item!.surah, 67);
    expect(h.state.queue.continuesToNextSurah, isTrue);

    await tester.tap(_text('آية الكرسي'));
    await settle(tester);
    expect(h.state.item!.surah, 2);
    expect(h.state.item!.ayah, 255);
    expect(h.state.queue.length, 1);
  });

  testWidgets('tapping a surah plays it with the current reciter', (
    tester,
  ) async {
    final h = await pumpListenPage(tester);
    await tester.scrollUntilVisible(
      find.text('البقرة'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('البقرة'));
    await settle(tester);
    expect(h.state.item!.surah, 2);
    expect(h.state.queue.items.first.reciter, h.state.item!.reciter);
    expect(h.state.status, RecitationStatus.playing);
    expect(h.last.saves, isNotEmpty);
  });

  testWidgets('the surah search narrows the list, with an empty answer', (
    tester,
  ) async {
    await pumpListenPage(tester);
    await tester.enterText(find.byType(TextField), 'الملك');
    await settle(tester);
    expect(find.text('الملك'), findsWidgets);
    expect(find.text('البقرة'), findsNothing);
    await tester.enterText(find.byType(TextField), 'ؤؤؤؤؤ');
    await settle(tester);
    expect(_text('لا توجد سورة بهذا الاسم'), findsOneWidget);
  });

  testWidgets('saved state: a check when whole, a small line when partial', (
    tester,
  ) async {
    // Saved before the page is built, so the rows find it.
    final store = FakeAyahAudioStore();
    for (var a = 1; a <= 7; a++) {
      store.saved.add(FakeAyahAudioStore.key('alafasy', 1, a));
    }
    store.saved.add(FakeAyahAudioStore.key('alafasy', 2, 1));
    await pumpListenPage(tester, store: store);
    await tester.scrollUntilVisible(
      find.text('البقرة'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(_text('محفوظ جزئيًا'), findsOneWidget);
  });

  testWidgets('long press opens the passage sheet; it plays the range', (
    tester,
  ) async {
    final h = await pumpListenPage(tester);
    await tester.scrollUntilVisible(
      find.text('الملك'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.longPress(find.text('الملك'));
    await settle(tester);
    expect(_text('تشغيل مقطع من الملك'), findsOneWidget);
    // The whole surah to begin with: 30 ayahs.
    expect(_text('الآيات ١–٣٠'), findsOneWidget);
    await tester.tap(find.byTooltip('رقم الآية التالية').first);
    await tester.tap(find.byTooltip('رقم الآية التالية').first);
    await tester.tap(find.byTooltip('رقم الآية السابقة').last);
    await settle(tester);
    expect(_text('الآيات ٣–٢٩'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'ابدأ'));
    await settle(tester);
    expect(h.state.item!.surah, 67);
    expect(h.state.item!.ayah, 3);
    expect(h.state.queue.items.last.ayah, 29);
  });

  testWidgets('the range ends cannot cross', (tester) async {
    await pumpListenPage(tester);
    await tester.scrollUntilVisible(
      find.text('الفاتحة'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.longPress(find.text('الفاتحة'));
    await settle(tester);
    // 7 ayahs: pull the end down to the first, then the first stays at it.
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.byTooltip('رقم الآية السابقة').last);
    }
    await settle(tester);
    expect(_text('الآية ١'), findsWidgets);
    expect(_text('آية واحدة'), findsOneWidget);
  });

  testWidgets('the passage button of the card opens the sheet', (tester) async {
    await pumpListenPage(tester, lastPlayed: _saved);
    await tester.tap(find.widgetWithText(TextButton, 'مقطع'));
    await settle(tester);
    expect(_text('تشغيل مقطع من الكهف'), findsOneWidget);
  });

  testWidgets('the passage can repeat: the count is set before it plays', (
    tester,
  ) async {
    final h = await pumpListenPage(tester);
    await tester.scrollUntilVisible(
      find.text('الملك'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.longPress(find.text('الملك'));
    await settle(tester);
    await tester.tap(find.text('×٣'));
    await tester.tap(find.widgetWithText(FilledButton, 'ابدأ'));
    await settle(tester);
    expect(h.state.repeatQueue, 3);
  });

  group('whatever plays shows', () {
    testWidgets('a queue started from outside, and its row', (tester) async {
      final h = await pumpListenPage(tester);
      await h.controller.playRange(surah: 67, fromAyah: 4, toAyah: 6);
      await settle(tester);
      expect(_text('يُشغَّل الآن'), findsOneWidget);
      expect(find.byIcon(Icons.graphic_eq_rounded), findsWidgets);
      expect(_text('الآية ٤'), findsWidgets);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey(67)),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      debugPrint(
        'KEY ${find.byKey(const ValueKey(67)).evaluate().length} item=${h.state.item} ',
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey(67)),
          matching: find.byIcon(Icons.graphic_eq_rounded),
        ),
        findsOneWidget,
      );
      // The next ayah moves the line under the name.
      await h.controller.next();
      await settle(tester);
      expect(_text('الآية ٥'), findsWidgets);
    });

    testWidgets('a resumed one', (tester) async {
      final h = await pumpListenPage(tester, lastPlayed: _saved);
      await h.controller.resumeLastPlayed();
      await settle(tester);
      expect(_text('يُشغَّل الآن'), findsOneWidget);
      expect(_text('الآية ٥'), findsWidgets);
    });
  });

  group('repeat and speed', () {
    testWidgets('show the saved choices and apply them', (tester) async {
      final h = await pumpListenPage(tester);
      expect(_text('تكرار الآية · مرة'), findsOneWidget);
      expect(_text('تكرار المقطع · مرة'), findsOneWidget);
      expect(_text('السرعة · ×١'), findsOneWidget);
      await tester.tap(_text('تكرار الآية'));
      await settle(tester);
      await tester.tap(find.text('×٢'));
      await settle(tester);
      expect(h.state.repeatEach, 2);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      expect(_text('تكرار الآية · ×٢'), findsOneWidget);
      await tester.tap(_text('السرعة'));
      await settle(tester);
      await tester.tap(find.text('×١.٥'));
      await settle(tester);
      expect(h.container.read(recitationPrefsProvider).value!.speed, 1.5);
    });
  });

  group('passage repeat', () {
    Future<void> openMulkSheet(WidgetTester tester) async {
      await tester.scrollUntilVisible(
        find.text('الملك'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.longPress(find.text('الملك'));
      await settle(tester);
    }

    testWidgets('idle: the choice waits for the next passage only', (
      tester,
    ) async {
      final h = await pumpListenPage(tester);
      await tester.tap(_text('تكرار المقطع'));
      await settle(tester);
      await tester.tap(find.text('∞'));
      await settle(tester);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      expect(_text('تكرار المقطع · ∞'), findsOneWidget);
      expect(h.state.isActive, isFalse);
      // The sheet starts from it, and passes it to the range it plays.
      await openMulkSheet(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'ابدأ'));
      await settle(tester);
      expect(h.state.repeatQueue, 0);
    });

    testWidgets('a playing queue takes its own count, not the page choice', (
      tester,
    ) async {
      final h = await pumpListenPage(tester);
      await h.controller.playSurah(67);
      await settle(tester);
      await tester.tap(_text('تكرار المقطع'));
      await settle(tester);
      await tester.tap(find.text('×٢'));
      await settle(tester);
      expect(h.state.repeatQueue, 2);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      await h.controller.stop();
      await settle(tester);
      // Nothing was chosen for the next passage.
      expect(_text('تكرار المقطع · مرة'), findsOneWidget);
    });

    testWidgets('the sheet passes its choice to playRange', (tester) async {
      final h = await pumpListenPage(tester);
      await openMulkSheet(tester);
      await tester.tap(find.text('×٥'));
      await tester.tap(find.widgetWithText(FilledButton, 'ابدأ'));
      await settle(tester);
      expect(h.state.repeatQueue, 5);
    });

    test('forever is its own value, a real 99 is not shown as one', () {
      expect(ListenRepeat.ofEach(99).forever, isTrue);
      expect(const ListenRepeat.times(98).forever, isFalse);
      expect(const ListenRepeat.forever().eachCount, 99);
      expect(const ListenRepeat.forever().queueCount, 0);
      expect(ListenRepeat.ofQueue(0).forever, isTrue);
      expect(ListenRepeat.ofQueue(99).forever, isFalse);
      expect(ListenRepeat.ofQueue(99).times, 99);
    });
  });

  group('the Hafs note of the passage sheet', () {
    testWidgets('shows under another edition', (tester) async {
      await pumpListenPage(tester, edition: MushafEditions.warsh);
      await tester.scrollUntilVisible(
        find.text('الملك'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.longPress(find.text('الملك'));
      await settle(tester);
      expect(_text('الترقيم هنا بترقيم حفص'), findsOneWidget);
    });

    testWidgets('is absent under Hafs', (tester) async {
      await pumpListenPage(tester);
      await tester.scrollUntilVisible(
        find.text('الملك'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.longPress(find.text('الملك'));
      await settle(tester);
      expect(_text('تشغيل مقطع من الملك'), findsOneWidget);
      expect(_text('الترقيم هنا'), findsNothing);
    });
  });

  group('numbering', () {
    final warsh = ClipMap({
      const AyahRef(2, 255): [const AyahRef(2, 256)],
    });
    testWidgets('Ayat al-Kursi is the Hafs ayah under Hafs', (tester) async {
      final h = await pumpListenPage(tester);
      await tester.tap(_text('آية الكرسي'));
      await settle(tester);
      expect(h.state.item!.surah, 2);
      expect(h.state.item!.ayah, 255);
    });

    testWidgets('and under Warsh, whatever the edition maps', (tester) async {
      final h = await pumpListenPage(
        tester,
        edition: MushafEditions.warsh,
        clipMap: warsh,
      );
      await tester.tap(_text('آية الكرسي'));
      await settle(tester);
      expect(h.state.item!.surah, 2);
      expect(h.state.item!.ayah, 255);
      expect(h.state.queue.length, 1);
    });
  });

  testWidgets('English and dark', (tester) async {
    await pumpListenPage(
      tester,
      locale: const Locale('en'),
      theme: AppTheme.dark,
      lastPlayed: _saved,
    );
    expect(_text('Continue where you stopped'), findsOneWidget);
    expect(_text('Quick start'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(TextField),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(_text('Search for a surah'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('layouts', () {
    for (final (name, size, scale) in <(String, Size, double)>[
      ('compact', const Size(360, 740), 1.0),
      ('medium', const Size(700, 900), 1.0),
      ('expanded', const Size(1100, 800), 1.0),
      ('2.0 text, compact', const Size(360, 740), 2.0),
      ('2.0 text, expanded', const Size(1100, 800), 2.0),
    ]) {
      testWidgets('$name fits and its targets are 48 dp', (tester) async {
        await pumpListenPage(
          tester,
          size: size,
          textScale: scale,
          lastPlayed: _saved,
        );
        expect(tester.takeException(), isNull);
        final buttons = find.byWidgetPredicate(
          (w) => w is IconButton || w is ButtonStyleButton,
        );
        for (final element in buttons.evaluate()) {
          final box = element.renderObject! as RenderBox;
          expect(box.size.height, greaterThanOrEqualTo(AppTokens.minTarget));
          expect(box.size.width, greaterThanOrEqualTo(AppTokens.minTarget));
        }
        for (var i = 0; i < 3; i++) {
          await tester.fling(
            find.byType(CustomScrollView),
            const Offset(0, -2000),
            3000,
          );
          await settle(tester);
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('semantics: every control is named', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpListenPage(tester, lastPlayed: _saved);
    expect(find.bySemanticsLabel(RegExp('تابع الاستماع')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('استمع الآن')), findsNWidgets(4));
    expect(find.bySemanticsLabel(RegExp('القراءة والقارئ')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the page is the ListenPage', (tester) async {
    await pumpListenPage(tester);
    expect(find.byType(ListenPage), findsOneWidget);
  });
}
