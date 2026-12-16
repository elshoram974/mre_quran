import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/search/search_query.dart';
import 'package:mre_quran/core/widgets/app_reading_blocks.dart';
import 'package:mre_quran/core/widgets/app_search_button.dart';
import 'package:mre_quran/features/prayer_guide/presentation/prayer_comparison_table.dart';
import 'package:mre_quran/features/prayer_guide/presentation/prayer_guide_page.dart';
import 'package:mre_quran/features/prayer_guide/presentation/prayer_guide_topic_page.dart';
import 'package:mre_quran/features/tools/presentation/tools_search_page.dart';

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

/// Opens the guide's own search and types [query].
Future<void> _search(WidgetTester tester, String query) async {
  if (find.byType(ToolsSearchPage).evaluate().isEmpty) {
    await tester.tap(find.byType(AppSearchButton));
    await tester.pumpAndSettle();
  }
  await tester.enterText(find.byType(MRETextField), query);
  await tester.pump(searchPause);
  await tester.pumpAndSettle();
}

void main() {
  group('the guide', () {
    testWidgets('Arabic RTL lists the table, the sections, and the topics', (
      tester,
    ) async {
      await pumpPrayerGuide(tester);
      expect(
        Directionality.of(tester.element(find.byType(PrayerGuidePage))),
        TextDirection.rtl,
      );
      expect(find.text('دليل الصلاة'), findsOneWidget);
      expect(find.text('ابحث في دليل الصلاة'), findsOneWidget);
      expect(find.text('الصلوات الخمس في جدول'), findsOneWidget);
      expect(find.text('الصلوات الخمس'), findsOneWidget);
      expect(find.text('صلاة الفجر'), findsOneWidget);
      await _scrollTo(tester, find.text('صلاة الجنازة'));
      await _scrollTo(tester, find.text('صلاة المريض'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('English keeps the interface English and the guide Arabic', (
      tester,
    ) async {
      await pumpPrayerGuide(tester, locale: 'en');
      expect(
        Directionality.of(tester.element(find.byType(PrayerGuidePage))),
        TextDirection.ltr,
      );
      expect(find.text('Prayer guide'), findsOneWidget);
      expect(find.text('Search the prayer guide'), findsOneWidget);
      expect(find.text('The five prayers at a glance'), findsOneWidget);
      expect(find.text('صلاة الفجر'), findsOneWidget);
    });

    testWidgets('large text on a phone lays out without overflow', (
      tester,
    ) async {
      await pumpPrayerGuide(tester, textScale: 2);
      expect(tester.takeException(), isNull);
      await _scrollTo(tester, find.text('صلاة العيدين'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('an expanded window keeps a readable column', (tester) async {
      await pumpPrayerGuide(tester, size: const Size(1280, 900));
      final tile = find.text('صلاة الفجر');
      expect(tile, findsOneWidget);
      expect(tester.getSize(find.byType(ListView)).width, lessThan(1000));
      expect(tester.takeException(), isNull);
    });
  });

  group('search', () {
    testWidgets('finds topics of the guide only', (tester) async {
      await pumpPrayerGuide(tester);
      await _search(tester, 'الاستخارة');
      expect(find.byType(ToolsSearchPage), findsOneWidget);
      expect(find.text('صلاة الاستخارة'), findsOneWidget);
      // The adhkar have a list with the same word; the guide's own search
      // does not show it.
      expect(find.text(kIstikharaList), findsNothing);
    });

    testWidgets('before typing it says what it looks for; no match says so', (
      tester,
    ) async {
      await pumpPrayerGuide(tester);
      await _search(tester, '');
      expect(
        find.text('اكتب اسم صلاة مثل «الوتر»، أو كلمات من الشرح.'),
        findsOneWidget,
      );
      await _search(tester, 'كلمةغيرموجودة');
      expect(find.text('لا توجد نتائج'), findsOneWidget);
    });

    testWidgets('a result opens its topic', (tester) async {
      await pumpPrayerGuide(tester);
      await _search(tester, 'الوتر');
      await tester.tap(find.text('صلاة الوتر').first);
      await tester.pumpAndSettle();
      expect(find.byType(PrayerGuideTopicPage), findsOneWidget);
      expect(find.text('الأدلة'), findsNothing, reason: 'below the text');
    });
  });

  group('a topic', () {
    testWidgets('shows its text, the adhkar that go with it, and evidence', (
      tester,
    ) async {
      await pumpPrayerGuide(tester);
      await _tap(tester, find.text('صلاة الاستخارة'));
      expect(find.byType(PrayerGuideTopicPage), findsOneWidget);
      await _scrollTo(tester, find.text('أذكار وأدعية متصلة'));
      expect(find.text(kIstikharaList), findsOneWidget);
      // The evidence is folded under one row that says how much there is.
      expect(find.text('أخرجه البخاري (1166).'), findsNothing);
      await _tap(tester, find.text('دليل واحد من القرآن والسنة'));
      // Unfolded in place: the hadith's words quoted, its source under them.
      await _scrollTo(tester, find.text('أخرجه البخاري (1166).'));
      final quote = find.byType(AppReadingQuote);
      expect(quote, findsOneWidget);
      expect(
        find.descendant(
          of: quote,
          matching: find.textContaining('أَسْتَخِيرُكَ'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: quote,
          matching: find.text('أخرجه البخاري (1166).'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Quran evidence is drawn from the verified text', (
      tester,
    ) async {
      await pumpPrayerGuide(tester);
      await _tap(tester, find.text('فرض الصلوات الخمس ومكانتها'));
      await _tap(tester, find.text('الأدلة'));
      final quran = find.textContaining('النساء');
      await _scrollTo(tester, quran);
      // The ayahs are quoted in place, whole, in the Quran's font.
      final ayahs = find.descendant(
        of: find.byType(AppReadingQuote),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SelectableText && (widget.data ?? '').startsWith('﴿'),
        ),
      );
      expect(ayahs, findsWidgets);
      expect(
        tester.widget<SelectableText>(ayahs.first).style?.fontFamily,
        isNotEmpty,
      );
    });

    testWidgets('a note on the schools is shown and large text fits', (
      tester,
    ) async {
      await pumpPrayerGuide(tester, textScale: 2);
      await _tap(tester, find.text('سجود السهو'));
      await _scrollTo(tester, find.textContaining('اختلف الفقهاء في موضعه'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark theme in English', (tester) async {
      await pumpPrayerGuide(tester, locale: 'en', theme: AppTheme.dark);
      await _tap(tester, find.text('صلاة الجنازة'));
      expect(find.text('Evidence'), findsNothing, reason: 'below the text');
      await _scrollTo(tester, find.text('Evidence'));
      expect(tester.takeException(), isNull);
    });
  });

  group('the comparison', () {
    Future<void> openTable(WidgetTester tester) async {
      await _tap(
        tester,
        find.text(
          Localizations.localeOf(tester.element(find.byType(PrayerGuidePage)))
                      .languageCode ==
                  'ar'
              ? 'الصلوات الخمس في جدول'
              : 'The five prayers at a glance',
        ),
      );
    }

    testWidgets('is a table on a phone, read right to left in Arabic', (
      tester,
    ) async {
      await pumpPrayerGuide(tester);
      await openTable(tester);
      expect(find.byType(Table), findsOneWidget);
      final prayer = tester.getCenter(find.text('الصلاة').first);
      final after = tester.getCenter(find.text('السنة بعدها'));
      expect(prayer.dx, greaterThan(after.dx));
      expect(find.text('جهرية في الأوليين'), findsNWidgets(2));
      expect(find.text('مؤكدة'), findsWidgets);
      expect(find.text('غير مؤكدة'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a row opens its prayer', (tester) async {
      await pumpPrayerGuide(tester);
      await openTable(tester);
      await tester.tap(find.text('الفجر'));
      await tester.pumpAndSettle();
      expect(find.byType(PrayerGuideTopicPage), findsOneWidget);
      expect(find.text('صلاة الفجر'), findsOneWidget);
    });

    testWidgets('with large text each prayer gets a card', (tester) async {
      await pumpPrayerGuide(tester, textScale: 2);
      await openTable(tester);
      expect(find.byType(PrayerComparisonTable), findsOneWidget);
      expect(find.byType(Table), findsNothing);
      await _scrollTo(tester, find.text('الجمعة'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('English on an expanded window reads left to right', (
      tester,
    ) async {
      await pumpPrayerGuide(tester, locale: 'en', size: const Size(1280, 900));
      await openTable(tester);
      expect(find.byType(Table), findsOneWidget);
      final prayer = tester.getCenter(find.text('Prayer'));
      final after = tester.getCenter(find.text('Sunnah after'));
      expect(prayer.dx, lessThan(after.dx));
      expect(find.text('Aloud in the first two'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  });
}
