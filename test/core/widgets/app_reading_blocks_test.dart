import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_reading_blocks.dart';
import 'package:mre_quran/core/widgets/app_reading_text.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  TextDirection direction = TextDirection.rtl,
  ThemeData? theme,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: direction,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsetsDirectional.all(AppTokens.gutterCompact),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('AppReadingQuote', () {
    for (final direction in TextDirection.values) {
      testWidgets('its accent edge is at the start (${direction.name})', (
        tester,
      ) async {
        await _pump(
          tester,
          const AppReadingQuote(
            source: 'أخرجه مسلم (612).',
            child: AppReadingText('وَوَقْتُ صَلاَةِ الصُّبْحِ'),
          ),
          direction: direction,
        );
        final quote = tester.getRect(find.byType(AppReadingQuote));
        final edge = tester.getRect(find.byType(PositionedDirectional));
        expect(edge.width, AppTokens.readingEdge);
        expect(edge.height, quote.height);
        if (direction == TextDirection.rtl) {
          expect(edge.right, quote.right);
        } else {
          expect(edge.left, quote.left);
        }
        // The source is muted under the words.
        final source = find.text('أخرجه مسلم (612).');
        expect(
          tester.getRect(source).top,
          greaterThan(
            tester.getRect(find.text('وَوَقْتُ صَلاَةِ الصُّبْحِ')).bottom,
          ),
        );
        final style = tester.widget<AppReadingText>(
          find.ancestor(of: source, matching: find.byType(AppReadingText)),
        );
        expect(
          style.style?.color,
          Theme.of(tester.element(source)).colorScheme.onSurfaceVariant,
        );
      });
    }
  });

  testWidgets('AppReadingHeading is announced as a heading', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, const AppReadingHeading('سجود السهو'));
    expect(
      tester.getSemantics(find.text('سجود السهو')),
      matchesSemantics(isHeader: true, label: 'سجود السهو'),
    );
    semantics.dispose();
  });

  testWidgets('dark, twice the text size: a bullet and a callout fit', (
    tester,
  ) async {
    await _pump(
      tester,
      const Column(
        children: [
          AppReadingBullet('تُسمّى أيضًا صلاة الصبح.'),
          AppReadingCallout(
            icon: Icons.balance_outlined,
            child: AppReadingText(
              'المالكية: يسجد قبل السلام للنقص وبعده للزيادة.',
            ),
          ),
        ],
      ),
      theme: AppTheme.dark,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    final dot = find.descendant(
      of: find.byType(AppReadingBullet),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is SizedBox &&
            widget.width == AppTokens.readingBullet &&
            widget.height == AppTokens.readingBullet,
      ),
    );
    expect(dot, findsOneWidget);
    // The dot sits level with the first line, not the middle of the item.
    final text = tester.getRect(find.byType(AppReadingText).first);
    expect(tester.getRect(dot).center.dy, lessThan(text.center.dy + 1));
  });
}
