import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_hero_card.dart';
import 'package:mre_quran/core/widgets/app_reading_blocks.dart';
import 'package:mre_quran/core/widgets/app_reading_text.dart';
import 'package:mre_quran/features/prayer_guide/presentation/prayer_guide_topic_page.dart';

import '../../helpers/prayer_guide_app.dart';

/// Scrolls the page's list until [finder] is built and on screen.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _scrollTo(tester, finder);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

/// The [AppReadingText] whose words are [text].
Finder _reading(String text) => find.byWidgetPredicate(
  (widget) => widget is AppReadingText && widget.text == text,
);

/// Opens the topic titled [title], unfolds its evidence and scrolls to the
/// end, checking nothing overflows on the way.
Future<void> _readWhole(WidgetTester tester, String title) async {
  await _tap(tester, find.text(title));
  expect(find.byType(PrayerGuideTopicPage), findsOneWidget);
  expect(tester.takeException(), isNull);
  await _tap(tester, find.byIcon(Icons.expand_more));
  expect(find.byType(AppReadingQuote), findsWidgets);
  await tester.drag(find.byType(Scrollable).last, const Offset(0, -20000));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

const String _summary = 'ركعتان جهريتان، من طلوع الفجر الصادق إلى طلوع الشمس';
const String _bardain =
    'من فضلها أنها أحد «البردين»، وهما الفجر والعصر، ومن صلاهما دخل الجنة.';

void main() {
  group('a topic reads in layers', () {
    testWidgets('Arabic RTL: a lead summary, facts, and bullets with marks', (
      tester,
    ) async {
      await pumpPrayerGuide(tester);
      await _tap(tester, find.text('صلاة الفجر'));
      final summary = tester.widget<AppReadingText>(_reading(_summary));
      final body = Theme.of(tester.element(_reading(_summary)))
          .textTheme
          .bodyLarge!;
      expect(summary.style!.fontSize, greaterThan(body.fontSize!));
      // A fact's label is in the accent colour above its value.
      final label = tester.widget<Text>(find.text('عدد الركعات'));
      expect(
        label.style?.color,
        Theme.of(tester.element(find.text('عدد الركعات'))).colorScheme.primary,
      );
      // A bullet sets the quoted word in bold.
      await _scrollTo(tester, _reading(_bardain));
      expect(
        find.descendant(
          of: find.byType(AppReadingBullet),
          matching: _reading(_bardain),
        ),
        findsOneWidget,
      );
      final rich = tester.widget<RichText>(
        find.descendant(
          of: _reading(_bardain),
          matching: find.byType(RichText),
        ),
      );
      final bold = <String>[];
      rich.text.visitChildren((span) {
        if (span is TextSpan && span.style?.fontWeight == FontWeight.w700) {
          bold.add(span.text ?? '');
        }
        return true;
      });
      expect(bold, contains('البردين'));
    });

    testWidgets('headings carry the accent bar, notes are set apart', (
      tester,
    ) async {
      await pumpPrayerGuide(tester);
      await _tap(tester, find.text('سجود السهو'));
      expect(find.byType(AppReadingHeading), findsWidgets);
      final note = find.descendant(
        of: find.byType(AppReadingCallout),
        matching: find.textContaining('اختلف الفقهاء في موضعه'),
      );
      await _scrollTo(tester, note);
      expect(note, findsOneWidget);
    });

    testWidgets('steps are numbered on a line', (tester) async {
      await pumpPrayerGuide(tester);
      await _tap(tester, find.text('صلاة المريض'));
      await _scrollTo(tester, find.text('١'));
      expect(find.text('٢'), findsOneWidget);
    });

    testWidgets('a wide window keeps the lines short', (tester) async {
      await pumpPrayerGuide(tester, size: const Size(1280, 900));
      await _tap(tester, find.text('صلاة الفجر'));
      expect(
        tester.getSize(find.byType(ListView)).width,
        lessThanOrEqualTo(AppTokens.readingMaxWidth),
      );
    });
  });

  group('the whole topic with its evidence fits', () {
    for (final (name, size) in [
      ('compact', const Size(320, 640)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1280, 900)),
    ]) {
      testWidgets('$name, Arabic RTL', (tester) async {
        await pumpPrayerGuide(tester, size: size);
        await _readWhole(tester, 'صلاة الجمعة وما تختلف به عن الظهر');
      });
    }

    testWidgets('English, dark, twice the text size on a phone', (
      tester,
    ) async {
      await pumpPrayerGuide(
        tester,
        locale: 'en',
        size: const Size(320, 640),
        textScale: 2,
        theme: AppTheme.dark,
      );
      await _readWhole(tester, 'الأركان والواجبات والسنن');
      // The guide stays Arabic, right to left, in an English interface.
      expect(
        Directionality.of(tester.element(find.byType(AppReadingQuote).first)),
        TextDirection.rtl,
      );
    });

    testWidgets('dark: the quotation stands on a tinted surface', (
      tester,
    ) async {
      await pumpPrayerGuide(tester, theme: AppTheme.dark);
      await _readWhole(tester, 'صلاة الفجر');
      final quote = find.byType(AppReadingQuote).first;
      final fill = tester.widget<ColoredBox>(
        find.descendant(of: quote, matching: find.byType(ColoredBox)).first,
      );
      final scheme = Theme.of(tester.element(quote)).colorScheme;
      expect(fill.color, scheme.surfaceContainerLow);
      expect(fill.color, isNot(scheme.surface));
    });
  });

  group('step by step', () {
    testWidgets('the step is set in layers and the note is set apart', (
      tester,
    ) async {
      await pumpPrayerGuide(tester);
      await _tap(tester, find.byType(AppHeroCard));
      await _tap(tester, find.text('ابدأ خطوة بخطوة'));
      expect(find.byType(AppReadingText), findsWidgets);
      for (var i = 1; i < 14; i++) {
        await tester.tap(find.widgetWithText(FilledButton, 'التالي'));
        await tester.pumpAndSettle();
      }
      expect(find.byType(AppReadingCallout), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
