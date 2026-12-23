import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/input/app_scroll_behavior.dart';
import 'package:mre_quran/core/input/scroll_anchor.dart';

void main() {
  const mouse = PointerDeviceKind.mouse;

  PointerScrollEvent wheel(double drift) => PointerScrollEvent(
    viewId: 3,
    device: 2,
    position: Offset(100, 200 + drift),
    scrollDelta: const Offset(0, 40),
  );

  test('wheel events stay where the mouse is, the mouse gone or not', () {
    final anchor = ScrollAnchor()
      ..place(
        const PointerHoverEvent(
          device: 1,
          kind: mouse,
          position: Offset(100, 200),
        ),
      )
      ..place(const PointerRemovedEvent(device: 1, kind: mouse));
    for (final drift in [40.0, 400.0, 4000.0]) {
      final placed = anchor.place(wheel(drift)) as PointerScrollEvent;
      expect(placed.position, const Offset(100, 200));
      expect(placed.scrollDelta, const Offset(0, 40));
      expect(placed.viewId, 3);
    }
  });

  test('a finger and the wheel\'s own hovers do not move the anchor', () {
    final anchor = ScrollAnchor()
      ..place(
        const PointerHoverEvent(
          device: 1,
          kind: mouse,
          position: Offset(100, 200),
        ),
      )
      ..place(wheel(40))
      ..place(
        const PointerHoverEvent(device: 2, kind: mouse, position: Offset(5, 5)),
      )
      ..place(const PointerDownEvent(position: Offset(9, 9)));
    expect(anchor.place(wheel(80)).position, const Offset(100, 200));
  });

  test('with no mouse seen, the event is left as it came', () {
    expect(ScrollAnchor().place(wheel(40)).position, const Offset(100, 240));
  });

  testWidgets('a mouse drags a list', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        scrollBehavior: const AppScrollBehavior(),
        home: ListView(
          controller: controller,
          children: [for (var i = 0; i < 60; i++) Text('row $i')],
        ),
      ),
    );
    await tester.drag(
      find.byType(ListView),
      const Offset(0, -200),
      kind: mouse,
    );
    expect(controller.offset, greaterThan(0));
  });
}
