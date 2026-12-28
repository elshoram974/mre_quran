import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/arbaeen/domain/arbaeen.dart';

import 'package:mre_quran/core/widgets/app_action_strip.dart';

import '../../helpers/arbaeen_app.dart';

void main() {
  group('the list', () {
    testWidgets('names the book, the hadith of the day and the first hadith', (
      tester,
    ) async {
      await pumpArbaeen(tester);
      expect(find.text('الأربعون النووية'), findsOneWidget);
      expect(find.text('ابدأ بالحديث الأول'), findsOneWidget);
      expect(find.text('حديث اليوم'), findsOneWidget);
      // 17 December 2026 is the 15th hadith of the book's round.
      expect(hadithOfTheDay(DateTime(2026, 12, 17, 9)), 15);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('arbaeen-today')),
          matching: find.text('١٥'),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('إنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ'),
        findsOneWidget,
      );
    });

    testWidgets('counts what is learnt and goes on from where it stopped', (
      tester,
    ) async {
      await pumpArbaeen(
        tester,
        repository: MemoryArbaeen(
          const ArbaeenProgress(memorised: {1, 2}, last: 5),
        ),
      );
      expect(find.text('المحفوظ ٢ من ٤٢ حديثًا'), findsOneWidget);
      expect(find.text('أكمل من الحديث ٥'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(2));
    });

    testWidgets('finds a hadith by its words and says when none has them', (
      tester,
    ) async {
      await pumpArbaeen(tester);
      await tester.enterText(find.byType(TextField), 'لا ضرر ولا ضرار');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey(32)), findsOneWidget);
      expect(find.byKey(const ValueKey(1)), findsNothing);
      await tester.enterText(find.byType(TextField), 'كلمة ليست هناك أبدا');
      await tester.pumpAndSettle();
      expect(find.text('لا حديث فيه هذه الكلمات'), findsOneWidget);
    });

    testWidgets('opens a hadith, and the button opens the first', (
      tester,
    ) async {
      await pumpArbaeen(tester);
      await tester.tap(find.byKey(const ValueKey('arbaeen-go')));
      await tester.pumpAndSettle();
      expect(find.text('الحديث ١'), findsOneWidget);
    });

    for (final (name, size) in [
      ('phone', const Size(360, 640)),
      ('tablet', const Size(800, 1000)),
      ('wide', const Size(1280, 800)),
    ]) {
      for (final locale in ['ar', 'en']) {
        for (final dark in [false, true]) {
          testWidgets('fits a $name in $locale${dark ? ' dark' : ''} at the '
              'largest text', (tester) async {
            await pumpArbaeen(
              tester,
              size: size,
              locale: locale,
              textScale: 2,
              theme: dark ? AppTheme.dark : AppTheme.light,
            );
            expect(tester.takeException(), isNull);
            expect(find.byKey(const ValueKey('arbaeen-go')), findsOneWidget);
          });
        }
      }
    }
  });

  group('a hadith', () {
    testWidgets('shows who narrated it, what was said and who collected it', (
      tester,
    ) async {
      // Tall, so that the takhrij, below the words, is built.
      await pumpArbaeen(
        tester,
        at: AppRoute.arbaeenHadithPath(1),
        size: const Size(390, 2400),
      );
      expect(find.text('الحديث ١'), findsOneWidget);
      expect(
        find.textContaining('إنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ'),
        findsOneWidget,
      );
      expect(find.text('تخريج الحديث'), findsOneWidget);
      expect(find.textContaining('عُمَرَ بْنِ الْخَطَّابِ'), findsOneWidget);
      expect(
        find.textContaining('رَوَاهُ إِمَامَا الْمُحَدِّثِينَ'),
        findsOneWidget,
      );
    });

    testWidgets('goes to the next hadith, by its button and by a swipe', (
      tester,
    ) async {
      final repository = await pumpArbaeen(
        tester,
        at: AppRoute.arbaeenHadithPath(1),
      );
      await tester.tap(find.byTooltip('الحديث التالي'));
      await tester.pumpAndSettle();
      expect(find.text('الحديث ٢'), findsOneWidget);
      // In Arabic the pages run from the right: a drag to the left goes back.
      await tester.fling(
        find.byKey(const ValueKey('arbaeen-pages')),
        const Offset(-300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('الحديث ١'), findsOneWidget);
      expect(repository.progress.last, 1);
    });

    testWidgets('has no hadith before the first or after the last', (
      tester,
    ) async {
      IconButton button(String tooltip) => tester.widget<IconButton>(
        find.byWidgetPredicate((w) => w is IconButton && w.tooltip == tooltip),
      );
      await pumpArbaeen(tester, at: AppRoute.arbaeenHadithPath(1));
      expect(button('الحديث السابق').onPressed, isNull);
      expect(button('الحديث التالي').onPressed, isNotNull);
      await pumpArbaeen(tester, at: AppRoute.arbaeenHadithPath(42));
      expect(button('الحديث السابق').onPressed, isNotNull);
      expect(button('الحديث التالي').onPressed, isNull);
    });

    testWidgets('is marked as learnt, and the mark is taken back', (
      tester,
    ) async {
      final repository = await pumpArbaeen(
        tester,
        at: AppRoute.arbaeenHadithPath(3),
      );
      await tester.tap(find.text('حفظته'));
      await tester.pumpAndSettle();
      expect(repository.progress.memorised, {3});
      expect(repository.progress.last, 3);
      await tester.tap(find.text('حفظته'));
      await tester.pumpAndSettle();
      expect(repository.progress.memorised, isEmpty);
    });

    testWidgets('is copied under its place in the book', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpArbaeen(tester, at: AppRoute.arbaeenHadithPath(7));
      await tester.tap(find.text('نسخ'));
      await tester.pumpAndSettle();
      expect(copied, contains('الأربعون النووية · الحديث ٧'));
      expect(copied, contains('الدِّينُ النَّصِيحَةُ'));
      expect(find.text('نُسخ الحديث'), findsOneWidget);
    });

    testWidgets('is shared with the book and the number above it', (
      tester,
    ) async {
      final sharer = RecordingSharer();
      await pumpArbaeen(
        tester,
        at: AppRoute.arbaeenHadithPath(7),
        sharer: sharer,
      );
      await tester.tap(find.text('مشاركة'));
      await tester.pumpAndSettle();
      expect(sharer.texts, hasLength(1));
      expect(sharer.texts.single, contains('الحديث ٧'));
      expect(sharer.texts.single, contains('الدِّينُ النَّصِيحَةُ'));
    });

    testWidgets('can be tested: its parts hide, and show when they are '
        'touched', (tester) async {
      await pumpArbaeen(tester, at: AppRoute.arbaeenHadithPath(7));
      await tester.tap(find.text('اختبر حفظك'));
      await tester.pumpAndSettle();
      expect(find.text('إنهاء الاختبار'), findsOneWidget);
      expect(find.byKey(const ValueKey('phrase-0')), findsOneWidget);
      expect(find.textContaining('الدِّينُ النَّصِيحَةُ'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('phrase-0')));
      await tester.pumpAndSettle();
      expect(find.textContaining('الدِّينُ النَّصِيحَةُ'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('arbaeen-reveal-all')));
      await tester.pumpAndSettle();
      expect(find.text('أخفِ الكل'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('arbaeen-reveal-all')));
      await tester.pumpAndSettle();
      expect(find.textContaining('الدِّينُ النَّصِيحَةُ'), findsNothing);

      await tester.tap(find.text('إنهاء الاختبار'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('phrase-0')), findsNothing);
    });

    for (final (name, size) in [
      ('phone', const Size(360, 640)),
      ('tablet', const Size(800, 1000)),
      ('wide', const Size(1280, 800)),
    ]) {
      for (final locale in ['ar', 'en']) {
        for (final dark in [false, true]) {
          testWidgets('fits a $name in $locale${dark ? ' dark' : ''} at the '
              'largest text, reading and testing', (tester) async {
            await pumpArbaeen(
              tester,
              at: AppRoute.arbaeenHadithPath(2),
              size: size,
              locale: locale,
              textScale: 2,
              theme: dark ? AppTheme.dark : AppTheme.light,
            );
            expect(tester.takeException(), isNull);
            // At this size the actions come after the hadith's words.
            await tester.drag(
              find.byType(ListView).first,
              const Offset(0, -20000),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.byIcon(Icons.psychology_alt_outlined));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    testWidgets('reads right to left in English too', (tester) async {
      await pumpArbaeen(tester, at: '/tools/arbaeen/1', locale: 'en');
      final words = tester.widgetList<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('arbaeen-pages')),
          matching: find.byType(Text),
        ),
      );
      for (final word in words) {
        final element = tester.element(find.byWidget(word));
        final direction = word.textDirection ?? Directionality.of(element);
        final arabic = RegExp('[\u0600-\u06FF]').hasMatch(word.data ?? '');
        if (arabic) expect(direction, TextDirection.rtl, reason: word.data);
      }
    });

    testWidgets('at large text the actions scroll with the words', (
      tester,
    ) async {
      await pumpArbaeen(
        tester,
        at: '/tools/arbaeen/1',
        size: const Size(360, 640),
        textScale: 2,
      );
      expect(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byType(AppActionStrip),
          skipOffstage: false,
        ),
        findsNothing,
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, -20000));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byType(AppActionStrip),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the English page says the same in English', (tester) async {
      await pumpArbaeen(
        tester,
        at: AppRoute.arbaeenHadithPath(1),
        locale: 'en',
        size: const Size(390, 2400),
      );
      expect(find.text('Hadith ١'), findsOneWidget);
      expect(find.text('Where it is from'), findsOneWidget);
      expect(find.text('I learnt it'), findsOneWidget);
      expect(find.text('Test myself'), findsOneWidget);
    });
  });
}
