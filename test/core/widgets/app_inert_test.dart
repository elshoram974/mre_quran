import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_inert.dart';

void main() {
  Widget host(bool inert, VoidCallback onTap, {bool still = false}) =>
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: child!,
        ),
        home: Scaffold(
          body: AppInert(
            inert: inert,
            child: Center(
              child: FilledButton(onPressed: onTap, child: const Text('Go')),
            ),
          ),
        ),
      );

  double opacity(WidgetTester tester) => tester
      .widget<AnimatedOpacity>(
        find
            .descendant(
              of: find.byType(AppInert),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      )
      .opacity;

  testWidgets('inert, it is drawn dimmed, deaf and silent', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(host(true, () => taps++));
    expect(find.text('Go'), findsOneWidget);
    expect(opacity(tester), AppTokens.inertOpacity);
    await tester.tap(find.text('Go'), warnIfMissed: false);
    expect(taps, 0);
    expect(find.bySemanticsLabel('Go'), findsNothing);
    semantics.dispose();
  });

  testWidgets('it comes alive where it stands', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(host(true, () => taps++));
    final before = tester.getRect(find.text('Go'));
    await tester.pumpWidget(host(false, () => taps++));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Go')), before);
    expect(opacity(tester), 1);
    await tester.tap(find.text('Go'));
    expect(taps, 1);
    expect(find.bySemanticsLabel('Go'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('with animations off it changes at once', (tester) async {
    await tester.pumpWidget(host(true, () {}, still: true));
    await tester.pumpWidget(host(false, () {}, still: true));
    final fade = tester.widget<AnimatedOpacity>(
      find
          .descendant(
            of: find.byType(AppInert),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    );
    expect(fade.duration, Duration.zero);
  });
}
