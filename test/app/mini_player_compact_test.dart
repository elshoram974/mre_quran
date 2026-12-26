import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/shell/mini_player_layer.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/presentation/mini_player.dart';

import '../helpers/recitation_bar_app.dart';

double _room = 0;
final ValueNotifier<int> _page = ValueNotifier(0);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

Future<RecitationBarHarness> _pump(WidgetTester tester) async {
  _page.value = 0;
  final h = await pumpRecitationBar(
    tester,
    // Wide enough that the test font's words leave the pill room to hug.
    size: const Size(600, 844),
    body: (_) => ValueListenableBuilder<int>(
      valueListenable: _page,
      builder: (context, page, _) => MiniPlayerLayer(
        enabled: true,
        page: page,
        child: Builder(
          builder: (context) {
            _room = MediaQuery.paddingOf(context).bottom;
            return ListView(
              children: [
                SizedBox(
                  height: 100,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: const [SizedBox(width: 2000, key: Key('row'))],
                  ),
                ),
                const SizedBox(height: 3000),
              ],
            );
          },
        ),
      ),
    ),
  );
  unawaited(h.controller.playFromAyah(const AyahRef(1, 1)));
  await _settle(tester);
  return h;
}

Size _size(WidgetTester tester) => tester.getSize(find.byType(MiniPlayer));

Future<void> _down(WidgetTester tester) async {
  await tester.dragFrom(const Offset(200, 500), const Offset(0, -400));
  await _settle(tester);
}

void main() {
  testWidgets('folds as the page is read down, full again scrolling up', (
    tester,
  ) async {
    await _pump(tester);
    final full = _size(tester);
    final room = _room;
    await tester.dragFrom(const Offset(200, 500), const Offset(0, -400));
    // The page's room never moves, so nothing under the player is laid out.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(_room, room);
    }
    final small = _size(tester);
    expect(small.width, lessThan(full.width - 80));
    expect(small.height, lessThan(full.height));
    expect(small.height, greaterThanOrEqualTo(AppTokens.minTarget));
    expect(find.text('مشاري راشد العفاسي'), findsNothing);
    expect(find.text('سورة الفاتحة · آية ١'), findsOneWidget);
    expect(find.byTooltip('إيقاف مؤقت'), findsOneWidget);

    await tester.dragFrom(const Offset(200, 400), const Offset(0, 100));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(_room, room);
    }
    expect(_size(tester), full);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a sideways swipe leaves it, another tab fills it', (
    tester,
  ) async {
    await _pump(tester);
    final full = _size(tester);
    await tester.drag(find.byKey(const Key('row')), const Offset(300, 0));
    await _settle(tester);
    expect(_size(tester), full);
    await _down(tester);
    expect(_size(tester).width, lessThan(full.width));
    _page.value = 1;
    await _settle(tester);
    expect(_size(tester), full);
  });

  testWidgets('a finger settling on the page does not fold it', (tester) async {
    await _pump(tester);
    final full = _size(tester);
    await tester.dragFrom(const Offset(200, 500), const Offset(0, -45));
    await _settle(tester);
    expect(_size(tester), full);
  });

  testWidgets('play or pause glides to its new place', (tester) async {
    await _pump(tester);
    final button = find.byTooltip('إيقاف مؤقت');
    Offset shown() => tester.getCenter(button);
    final from = shown();
    await tester.dragFrom(const Offset(200, 500), const Offset(0, -400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    final between = shown();
    await _settle(tester);
    final to = shown();
    // On its way: well clear of both ends.
    expect((to - from).distance, greaterThan(40));
    expect((between - from).distance, greaterThan(20));
    expect((between - to).distance, greaterThan(20));
  });

  testWidgets('a little scroll back up does not fill it', (tester) async {
    await _pump(tester);
    final full = _size(tester);
    await _down(tester);
    final small = _size(tester);
    await tester.dragFrom(const Offset(200, 400), const Offset(0, 30));
    await _settle(tester);
    expect(_size(tester), small);
    await tester.dragFrom(const Offset(200, 400), const Offset(0, 100));
    await _settle(tester);
    expect(_size(tester), full);
  });

  testWidgets('a new recitation starts the count again', (tester) async {
    final h = await _pump(tester);
    final full = _size(tester);
    await _down(tester);
    unawaited(h.controller.stop());
    await _settle(tester);
    unawaited(h.controller.playFromAyah(const AyahRef(1, 1)));
    await _settle(tester);
    await tester.dragFrom(const Offset(200, 500), const Offset(0, -45));
    await _settle(tester);
    expect(_size(tester), full);
  });
}
