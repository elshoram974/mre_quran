import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_hero_card.dart';
import 'package:mre_quran/features/prayer_guide/presentation/prayer_guide_page.dart';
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

const String _stepsTitle = 'صفة الصلاة خطوة بخطوة';
const String _firstStep = 'قف مستقبلًا القبلة، وانوِ الصلاة بقلبك.';

/// Opens the prayer step by step from the card at the top of the guide.
Future<void> _openStart(WidgetTester tester) async {
  await _tap(tester, find.byType(AppHeroCard));
  expect(find.byType(PrayerGuideTopicPage), findsOneWidget);
}

void main() {
  group('the guide page', () {
    testWidgets('Arabic RTL: one card says where to start, and the topics '
        'are plain titles without their summaries', (tester) async {
      await pumpPrayerGuide(tester);
      expect(find.text('ابدأ من هنا'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppHeroCard),
          matching: find.text(_stepsTitle),
        ),
        findsOneWidget,
      );
      expect(find.text('صلاة الفجر'), findsOneWidget);
      // The summary is on the topic's own page, not in the list.
      expect(
        find.text('ركعتان جهريتان، من طلوع الفجر الصادق إلى طلوع الشمس'),
        findsNothing,
      );
      // Section headings carry no line of their own under them.
      expect(
        find.text(
          'أوقاتها، وعدد ركعاتها، وما يُجهر فيه وما يُسَرّ، وصلاة الجمعة',
        ),
        findsNothing,
      );
      await _openStart(tester);
      expect(find.text('ابدأ خطوة بخطوة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('English: the interface is English, the guide Arabic', (
      tester,
    ) async {
      await pumpPrayerGuide(tester, locale: 'en');
      expect(find.text('Start here'), findsOneWidget);
      await _openStart(tester);
      expect(find.text('Go step by step'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final (name, size, twoColumns) in [
      ('compact', const Size(320, 640), false),
      ('medium', const Size(700, 900), true),
      ('expanded', const Size(1280, 900), true),
    ]) {
      testWidgets('$name: sections ${twoColumns ? 'two' : 'one'} across', (
        tester,
      ) async {
        await pumpPrayerGuide(tester, size: size);
        expect(tester.takeException(), isNull);
        final list = tester.getRect(find.byType(ListView));
        final first = find.byKey(const ValueKey('five'));
        await _scrollTo(tester, first);
        final section = tester.getRect(first);
        if (!twoColumns) {
          expect(section.width, greaterThan(list.width * 0.8));
          return;
        }
        expect(section.width, lessThan(list.width * 0.55));
        final second = tester.getRect(find.byKey(const ValueKey('how')));
        expect(second.top, section.top);
        // The first section is at the start: on the right in Arabic.
        expect(section.center.dx, greaterThan(second.center.dx));
      });
    }

    testWidgets('large text and dark mode lay out without overflow', (
      tester,
    ) async {
      await pumpPrayerGuide(
        tester,
        size: const Size(320, 640),
        textScale: 2,
        theme: AppTheme.dark,
      );
      expect(tester.takeException(), isNull);
      await _scrollTo(tester, find.text('صلاة المريض'));
      expect(tester.takeException(), isNull);
    });
  });

  group('step by step', () {
    testWidgets('one step at a time, with Previous and Next, and the note '
        'under the last step', (tester) async {
      await pumpPrayerGuide(tester);
      await _openStart(tester);
      await _tap(tester, find.text('ابدأ خطوة بخطوة'));
      expect(find.text('الخطوة ١ من ١٤'), findsOneWidget);
      expect(find.text(_firstStep), findsNWidgets(2), reason: 'page + sheet');
      final previous = find.widgetWithText(OutlinedButton, 'السابق');
      expect(tester.widget<OutlinedButton>(previous).onPressed, isNull);
      await tester.tap(find.widgetWithText(FilledButton, 'التالي'));
      await tester.pumpAndSettle();
      expect(find.text('الخطوة ٢ من ١٤'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(previous).onPressed, isNotNull);
      await tester.tap(previous);
      await tester.pumpAndSettle();
      expect(find.text('الخطوة ١ من ١٤'), findsOneWidget);
      for (var i = 1; i < 14; i++) {
        await tester.tap(find.widgetWithText(FilledButton, 'التالي'));
        await tester.pumpAndSettle();
      }
      expect(find.text('الخطوة ١٤ من ١٤'), findsOneWidget);
      expect(
        find.textContaining('في الفجر والجمعة والعيدين ونحوها ركعتان'),
        findsWidgets,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'تم'));
      await tester.pumpAndSettle();
      expect(find.text('الخطوة ١٤ من ١٤'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a swipe turns the step, with animations off too', (
      tester,
    ) async {
      await pumpPrayerGuide(tester);
      await _openStart(tester);
      await _tap(tester, find.text('ابدأ خطوة بخطوة'));
      // Arabic reads right to left: the next step comes from the left.
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('الخطوة ٢ من ١٤'), findsOneWidget);
    });

    testWidgets('English, dark, large text on a small phone fits', (
      tester,
    ) async {
      await pumpPrayerGuide(
        tester,
        locale: 'en',
        size: const Size(320, 640),
        textScale: 2,
        theme: AppTheme.dark,
      );
      await _openStart(tester);
      await _tap(tester, find.text('Go step by step'));
      expect(find.text('Step ١ of ١٤'), findsOneWidget);
      // The buttons stay in view, under the thumb.
      expect(
        tester.getRect(find.widgetWithText(FilledButton, 'Next')).bottom,
        lessThanOrEqualTo(640),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      expect(find.text('Step ٢ of ١٤'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an expanded window shows the sheet without error', (
      tester,
    ) async {
      await pumpPrayerGuide(tester, size: const Size(1280, 900));
      await _openStart(tester);
      await _tap(tester, find.text('ابدأ خطوة بخطوة'));
      expect(find.text('الخطوة ١ من ١٤'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a topic with a short list or none offers no steps sheet', (
      tester,
    ) async {
      await pumpPrayerGuide(tester);
      await _tap(tester, find.text('صلاة الاستخارة'));
      expect(find.text('ابدأ خطوة بخطوة'), findsNothing);
    });
  });

  group('the end of a topic', () {
    testWidgets('the evidence is one row that unfolds', (tester) async {
      await pumpPrayerGuide(tester);
      await _tap(tester, find.text('صلاة الفجر'));
      expect(find.text('أخرجه مسلم (612).'), findsNothing);
      await _tap(tester, find.text('الأدلة'));
      await _scrollTo(tester, find.text('أخرجه مسلم (612).'));
      await _tap(tester, find.text('الأدلة'));
      expect(find.text('أخرجه مسلم (612).'), findsNothing);
    });

    testWidgets('the next topic takes the place of this one', (tester) async {
      await pumpPrayerGuide(tester);
      await _tap(tester, find.text('صلاة الفجر'));
      final next = find.byKey(const ValueKey('nextTopic'));
      await _scrollTo(tester, next);
      expect(
        find.descendant(of: next, matching: find.text('صلاة الظهر')),
        findsOneWidget,
      );
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(
        find.byType(PrayerGuideTopicPage, skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('صلاة الظهر'), findsOneWidget, reason: 'its title');
      expect(find.byType(PrayerGuidePage, skipOffstage: false), findsOneWidget);
    });

    testWidgets('the last topic has no next', (tester) async {
      await pumpPrayerGuide(tester);
      await _tap(tester, find.text('صلاة المريض'));
      await _scrollTo(tester, find.text('الأدلة'));
      expect(find.byKey(const ValueKey('nextTopic')), findsNothing);
    });
  });
}
