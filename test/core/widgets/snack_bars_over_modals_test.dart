import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/widgets/app_snack_bar.dart';
import 'package:mre_quran/core/widgets/snack_bars_over_modals.dart';

void main() {
  const message = 'Saved';
  late ModalRoutes modals;
  late int undone;
  late int pressed;
  late int below;

  setUp(() {
    modals = ModalRoutes();
    undone = pressed = below = 0;
  });

  Future<BuildContext> pump(
    WidgetTester tester,
    TargetPlatform platform,
  ) async {
    late BuildContext page;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: platform),
        navigatorObservers: [modals],
        builder: (context, child) =>
            SnackBarsOverModals(modals: modals, child: child!),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              page = context;
              return Center(
                child: TextButton(
                  onPressed: () => below++,
                  child: const Text('On the page'),
                ),
              );
            },
          ),
        ),
      ),
    );
    return page;
  }

  void say(BuildContext context) => ScaffoldMessenger.of(context).showSnackBar(
    AppSnackBar(
      message,
      action: SnackBarAction(label: 'Undo', onPressed: () => undone++),
    ),
  );

  Future<void> openSheet(WidgetTester tester, BuildContext context) async {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SizedBox(
        height: 400,
        width: double.infinity,
        child: Align(
          alignment: AlignmentDirectional.topCenter,
          child: TextButton(
            onPressed: () => pressed++,
            child: const Text('In the sheet'),
          ),
        ),
      ),
    ).ignore();
    await tester.pumpAndSettle();
  }

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('a snack bar shows above an open sheet, on $platform', (
      tester,
    ) async {
      final page = await pump(tester, platform);
      await openSheet(tester, page);
      say(page);
      await tester.pumpAndSettle();
      // The sheet still takes its touches around the snack bar.
      await tester.tap(find.text('In the sheet'));
      expect(pressed, 1);
      // The page's copy lies under the sheet; the one on top is pressed.
      expect(find.text(message), findsNWidgets(2));
      await tester.tap(find.text('Undo').last);
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text(message), findsNothing);
    });
  }

  testWidgets('with nothing open the page shows it, once', (tester) async {
    final page = await pump(tester, TargetPlatform.android);
    say(page);
    await tester.pumpAndSettle();
    expect(find.text(message), findsOneWidget);
    await tester.tap(find.text('On the page'));
    expect(below, 1);
  });

  testWidgets('closing the sheet leaves the page\'s own', (tester) async {
    final page = await pump(tester, TargetPlatform.android);
    await openSheet(tester, page);
    say(page);
    await tester.pumpAndSettle();
    Navigator.of(page).pop();
    await tester.pumpAndSettle();
    expect(modals.open.value, isFalse);
    expect(find.text(message), findsOneWidget);
  });
}
