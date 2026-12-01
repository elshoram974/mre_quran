import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_hero_card.dart';
import 'package:mre_quran/core/widgets/app_reading_text.dart';
import 'package:mre_quran/features/prayer_guide/presentation/prayer_guide_topic_page.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';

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

/// Two fingers spread [from] to [to] apart, around the middle of [target].
Future<void> _pinch(
  WidgetTester tester,
  Finder target,
  double from,
  double to,
) async {
  final centre = tester.getCenter(target);
  final a = await tester.startGesture(centre - Offset(from / 2, 0));
  final b = await tester.startGesture(centre + Offset(from / 2, 0));
  for (var step = 1; step <= 5; step++) {
    final span = from + (to - from) * step / 5;
    await a.moveTo(centre - Offset(span / 2, 0));
    await b.moveTo(centre + Offset(span / 2, 0));
    await tester.pump();
  }
  await a.up();
  await b.up();
  await tester.pumpAndSettle();
}

const String _summary = 'ركعتان جهريتان، من طلوع الفجر الصادق إلى طلوع الشمس';
const String _firstStep = 'قف مستقبلًا القبلة، وانوِ الصلاة بقلبك.';

/// The size the first (or [last]) [AppReadingText] reading [text] is set at.
double _readingSize(WidgetTester tester, String text, {bool last = false}) {
  final found = find.descendant(
    of: find.byWidgetPredicate(
      (widget) => widget is AppReadingText && widget.text == text,
    ),
    matching: find.byType(RichText),
  );
  return tester
      .widget<RichText>(last ? found.last : found.first)
      .text
      .style!
      .fontSize!;
}

/// The size of the summary at the standard reading size.
double _leadSize(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(PrayerGuideTopicPage)))
        .textTheme
        .bodyLarge!
        .fontSize! *
    AppTokens.readingLeadScale;

void main() {
  group('the guide\'s text size', () {
    testWidgets('two fingers resize the words of a topic as they move and '
        'keep the size; tiles and the app\'s text stay', (tester) async {
      await pumpPrayerGuide(tester);
      await _tap(tester, find.text('صلاة الفجر'));
      final page = find.byType(PrayerGuideTopicPage);
      final container = ProviderScope.containerOf(tester.element(page));
      final lead = _leadSize(tester);
      expect(_readingSize(tester, _summary), closeTo(lead, 0.01));

      final next = find.byKey(const ValueKey('nextTopic'));
      await _scrollTo(tester, next);
      double tileSize() => tester
          .widget<RichText>(
            find.descendant(of: next, matching: find.byType(RichText)).first,
          )
          .text
          .style!
          .fontSize!;
      final tile = tileSize();

      await _pinch(tester, page, 100, 140);
      // Kept, with the adhkar's, for the next time the words are read.
      expect(
        container.read(settingsProvider).value!.adhkarFontScale,
        closeTo(1.4, 0.03),
      );
      // Only the words being read changed; the words grew, so the tile is
      // further down now.
      await _scrollTo(tester, next);
      expect(tileSize(), tile);
      expect(MediaQuery.textScalerOf(tester.element(page)).scale(10), 10);
      await tester.drag(find.byType(ListView).first, const Offset(0, 20000));
      await tester.pumpAndSettle();
      expect(_readingSize(tester, _summary), closeTo(lead * 1.4, lead * 0.03));

      await _pinch(tester, page, 140, 100);
      expect(
        container.read(settingsProvider).value!.adhkarFontScale,
        lessThan(1.4),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the size kept is the size a topic and its steps open at', (
      tester,
    ) async {
      await pumpPrayerGuide(tester, readingFontScale: 1.5);
      await _tap(tester, find.byType(AppHeroCard));
      final theme = Theme.of(tester.element(find.byType(PrayerGuideTopicPage)))
          .textTheme;
      expect(
        _readingSize(tester, _firstStep),
        closeTo(theme.bodyLarge!.fontSize! * 1.5, 0.01),
      );
      await _tap(tester, find.text('ابدأ خطوة بخطوة'));
      // The sheet's step, a size above the page's.
      expect(
        _readingSize(tester, _firstStep, last: true),
        closeTo(theme.titleLarge!.fontSize! * 1.5, 0.01),
      );
      expect(tester.takeException(), isNull);
    });

    for (final (name, locale, theme, stepByStep) in [
      ('Arabic RTL, light', 'ar', AppTheme.light, 'ابدأ خطوة بخطوة'),
      ('English, dark', 'en', AppTheme.dark, 'Go step by step'),
    ]) {
      Future<void> pump(WidgetTester tester) => pumpPrayerGuide(
        tester,
        locale: locale,
        theme: theme,
        textScale: 2,
        readingFontScale: 1.6,
      );

      testWidgets('$name: the largest size with large text lays out a whole '
          'topic and its evidence', (tester) async {
        await pump(tester);
        await _tap(tester, find.text('صلاة الفجر'));
        await _tap(tester, find.byIcon(Icons.expand_more));
        await tester.drag(find.byType(ListView).first, const Offset(0, -20000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('$name: the largest size with large text lays out the '
          'steps one at a time', (tester) async {
        await pump(tester);
        await _tap(tester, find.byType(AppHeroCard));
        await _tap(tester, find.text(stepByStep));
        expect(find.byType(PageView), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
