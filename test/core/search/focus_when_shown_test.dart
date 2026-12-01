import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/search/focus_when_shown.dart';

/// A search page whose field takes the focus once the page has come in.
class _SearchPage extends StatefulWidget {
  const _SearchPage();

  @override
  State<_SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<_SearchPage> with FocusWhenShown {
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: TextField(focusNode: searchFocus));
}

const Duration _transition = Duration(milliseconds: 300);

/// Pushes the search page with a [duration] transition and returns the
/// navigator.
Future<NavigatorState> _push(
  WidgetTester tester, {
  Duration duration = _transition,
}) async {
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(navigatorKey: navigator, home: const Text('reader')),
  );
  navigator.currentState!.push(
    PageRouteBuilder<void>(
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (context, animation, secondaryAnimation) =>
          const _SearchPage(),
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
  return navigator.currentState!;
}

bool _focused(WidgetTester tester) => tester
    .state<_SearchPageState>(find.byType(_SearchPage))
    .searchFocus
    .hasFocus;

void main() {
  testWidgets('the field takes the focus once the page has come in', (
    tester,
  ) async {
    await _push(tester);
    await tester.pump();
    await tester.pump(_transition ~/ 2);
    // No keyboard while the page underneath is still drawn.
    expect(_focused(tester), isFalse);
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.pumpAndSettle();
    expect(_focused(tester), isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('without a transition the field takes the focus at once', (
    tester,
  ) async {
    // As with animations turned off: the app's routes then take no time.
    await _push(tester, duration: Duration.zero);
    await tester.pump();
    await tester.pump();
    expect(_focused(tester), isTrue);
  });

  testWidgets('a page closed while coming in never takes the focus', (
    tester,
  ) async {
    final navigator = await _push(tester);
    await tester.pump();
    await tester.pump(_transition ~/ 3);
    final state = tester.state<_SearchPageState>(find.byType(_SearchPage));
    navigator.pop();
    await tester.pump();
    expect(state.searchFocus.hasFocus, isFalse);
    await tester.pumpAndSettle();
    expect(find.byType(_SearchPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a rebuild after the focus is taken does not ask again', (
    tester,
  ) async {
    await _push(tester);
    await tester.pumpAndSettle();
    final state = tester.state<_SearchPageState>(find.byType(_SearchPage));
    state.searchFocus.unfocus();
    await tester.pump();
    // New dependencies, as when the theme or the window changes.
    tester.view.physicalSize = const Size(900, 900);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpAndSettle();
    expect(state.searchFocus.hasFocus, isFalse);
  });
}
