import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_late.dart';
import 'package:mre_quran/core/widgets/app_progress_ring.dart';

void main() {
  Widget host(Widget child, {TextDirection direction = TextDirection.rtl}) =>
      MaterialApp(
        theme: AppTheme.light,
        home: Directionality(
          textDirection: direction,
          child: Scaffold(body: Center(child: child)),
        ),
      );

  testWidgets('a ring holds its child and says its label', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        const AppProgressRing(
          value: 0.4,
          semanticsLabel: 'Two fifths',
          child: Icon(Icons.menu_book_outlined),
        ),
      ),
    );
    expect(find.byIcon(Icons.menu_book_outlined), findsOneWidget);
    expect(find.bySemanticsLabel('Two fifths'), findsOneWidget);
    expect(tester.getSize(find.byType(AppProgressRing)), const Size.square(36));
    semantics.dispose();
  });

  for (final value in [0.0, 0.01, 0.5, 1.0, 2.0]) {
    testWidgets('draws $value in both directions', (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          host(AppProgressRing(value: value), direction: direction),
        );
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('a late placeholder shows nothing for a short wait', (
    tester,
  ) async {
    await tester.pumpWidget(host(const AppLate(child: Text('loading'))));
    expect(find.text('loading'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('loading'), findsNothing);
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('loading'), findsOneWidget);
  });

  testWidgets('a late placeholder gone before its time leaves no timer', (
    tester,
  ) async {
    await tester.pumpWidget(host(const AppLate(child: Text('loading'))));
    await tester.pumpWidget(host(const SizedBox()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('loading'), findsNothing);
  });
}
