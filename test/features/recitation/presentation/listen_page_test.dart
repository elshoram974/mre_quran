import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';
import 'package:mre_quran/features/recitation/presentation/listen_page.dart';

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
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(_text('محفوظ جزئيًا'), findsOneWidget);
  });

  testWidgets('long press asks for an ayah and starts from it', (tester) async {
    final h = await pumpListenPage(tester);
    await tester.scrollUntilVisible(
      find.text('الملك'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.longPress(find.text('الملك'));
    await settle(tester);
    expect(_text('ابدأ الملك من آية'), findsOneWidget);
    await tester.tap(find.byTooltip('رقم الآية التالية'));
    await tester.tap(find.byTooltip('رقم الآية التالية'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'ابدأ'));
    await settle(tester);
    expect(h.state.item!.surah, 67);
    expect(h.state.item!.ayah, 3);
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
