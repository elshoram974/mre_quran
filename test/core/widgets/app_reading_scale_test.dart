import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_reading_blocks.dart';
import 'package:mre_quran/core/widgets/app_reading_scale.dart';
import 'package:mre_quran/core/widgets/app_reading_text.dart';

/// The size the rich text reading [words] is set at.
double _sizeOf(WidgetTester tester, String words) => tester
    .widget<RichText>(
      find.byWidgetPredicate(
        (widget) => widget is RichText && widget.text.toPlainText() == words,
      ),
    )
    .text
    .style!
    .fontSize!;

Future<void> _pump(WidgetTester tester, {double? scale}) async {
  const content = Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppReadingHeading('عنوان'),
      AppReadingText('نص الشرح'),
      AppReadingText('نص محدد', style: TextStyle(fontSize: 20)),
      AppReadingBullet('سطر في قائمة'),
      AppReadingQuote(source: 'أخرجه مسلم', child: SizedBox.shrink()),
      Text('زر'),
    ],
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: scale == null
              ? content
              : AppReadingScale(scale: scale, child: content),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('with no scale above, explanatory text keeps its own size', (
    tester,
  ) async {
    await _pump(tester);
    final theme = Theme.of(tester.element(find.byType(Scaffold))).textTheme;
    expect(_sizeOf(tester, 'نص الشرح'), theme.bodyLarge!.fontSize);
    expect(_sizeOf(tester, 'نص محدد'), 20);
    expect(_sizeOf(tester, 'عنوان'), theme.titleLarge!.fontSize);
  });

  testWidgets('a scale sets the text, headings, bullets and sources at that '
      'multiple, and leaves other text alone', (tester) async {
    await _pump(tester);
    final plain = _sizeOf(tester, 'زر');
    final bulletDot = tester.getSize(
      find
          .descendant(
            of: find.byType(AppReadingBullet),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    final source = _sizeOf(tester, 'أخرجه مسلم');

    await _pump(tester, scale: 1.5);
    final theme = Theme.of(tester.element(find.byType(Scaffold))).textTheme;
    expect(
      _sizeOf(tester, 'نص الشرح'),
      closeTo(theme.bodyLarge!.fontSize! * 1.5, 0.01),
    );
    expect(_sizeOf(tester, 'نص محدد'), closeTo(30, 0.01));
    expect(
      _sizeOf(tester, 'عنوان'),
      closeTo(theme.titleLarge!.fontSize! * 1.5, 0.01),
    );
    expect(
      _sizeOf(tester, 'سطر في قائمة'),
      closeTo(theme.bodyLarge!.fontSize! * 1.5, 0.01),
    );
    expect(_sizeOf(tester, 'أخرجه مسلم'), closeTo(source * 1.5, 0.01));
    // The bullet's dot stays level with the first line, which grew.
    final grown = tester.getSize(
      find
          .descendant(
            of: find.byType(AppReadingBullet),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(grown.height, closeTo(bulletDot.height * 1.5, 0.01));
    expect(_sizeOf(tester, 'زر'), plain);
    expect(tester.takeException(), isNull);
  });
}
