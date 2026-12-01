import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/text/reading_runs.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_reading_text.dart';

/// The style of the span of [tester]'s only rich text that reads [words].
TextStyle? _styleOf(WidgetTester tester, String words) {
  final rich = tester.widget<RichText>(find.byType(RichText));
  TextStyle? found;
  rich.text.visitChildren((span) {
    if (span is TextSpan && span.text == words) found = span.style;
    return found == null;
  });
  return found;
}

void main() {
  testWidgets('runs marked by their source are set as they are marked, the '
      'Quran in a font of its own', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: AppReadingText.runs(const [
            ReadingRun('[1] ', ReadingMark.reference),
            ReadingRun('أبتدئ قراءة القرآن ', ReadingMark.plain),
            ReadingRun('ﵡ ٱللَّهِﵠ', ReadingMark.ayah),
          ], ayahStyle: const TextStyle(fontFamily: 'KfgqpcHafs')),
        ),
      ),
    );
    final scheme = AppTheme.dark.colorScheme;
    expect(
      find.text('[1] أبتدئ قراءة القرآن ﵡ ٱللَّهِﵠ', findRichText: true),
      findsOneWidget,
    );
    final ayah = _styleOf(tester, 'ﵡ ٱللَّهِﵠ')!;
    expect(ayah.fontFamily, 'KfgqpcHafs');
    expect(ayah.color, scheme.primary);
    expect(_styleOf(tester, '[1] ')!.color, scheme.onSurfaceVariant);
  });

  testWidgets('without an ayah style the Quran keeps the text\'s font', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AppReadingText('قال تعالى ﴿الم﴾ (5)')),
      ),
    );
    expect(_styleOf(tester, '﴿الم﴾')!.fontFamily, isNull);
  });
}
