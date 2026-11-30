import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/text_size_slider.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

void main() {
  final changes = <double>[];
  final ends = <double>[];

  Future<void> pump(
    WidgetTester tester, {
    bool arabicDigits = true,
    String locale = 'ar',
  }) async {
    changes.clear();
    ends.clear();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: Locale(locale),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(
          body: TextSizeSlider(
            title: 'Text',
            // The owner keeps the size it was given: only the end of a change
            // would be saved.
            value: 1,
            min: 0.8,
            max: 1.6,
            formatDigits: (value) =>
                formatDisplayDigits(value, arabic: arabicDigits),
            onChanged: changes.add,
            onChangeEnd: ends.add,
          ),
        ),
      ),
    );
  }

  testWidgets('the percentage takes the chosen digits', (tester) async {
    await pump(tester);
    expect(find.text('١٠٠٪'), findsOneWidget);
    await pump(tester, arabicDigits: false, locale: 'en');
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets('a drag shows each size and hands over only the last one', (
    tester,
  ) async {
    await pump(tester, arabicDigits: false, locale: 'en');
    final slider = find.byType(Slider);
    final gesture = await tester.startGesture(tester.getCenter(slider));
    await tester.pump();
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    // The slider follows the finger although its owner has not saved yet.
    expect(find.text('100%'), findsNothing);
    expect(ends, isEmpty);
    await gesture.up();
    await tester.pump();
    expect(changes, isNotEmpty);
    expect(ends, hasLength(1));
    expect(ends.single, changes.last);
  });

  testWidgets('a screen reader hears the size of the next and previous steps', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    SemanticsData? slider;
    bool visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      if (data.value == '١٠٠٪' && data.increasedValue.isNotEmpty) {
        slider = data;
        return false;
      }
      node.visitChildren(visit);
      return slider == null;
    }

    visit(
      tester
          .binding
          .renderViews
          .first
          .owner!
          .semanticsOwner!
          .rootSemanticsNode!,
    );
    expect(slider, isNotNull);
    expect(slider!.increasedValue, '١١٠٪');
    expect(slider!.decreasedValue, '٩٠٪');
    semantics.dispose();
  });
}
