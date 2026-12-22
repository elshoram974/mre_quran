import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/layout/adaptive_layout.dart';
import 'package:mre_quran/core/widgets/app_search_button.dart';
import 'package:mre_quran/core/widgets/app_tile_grid.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 390,
  TextDirection direction = TextDirection.rtl,
}) => tester.pumpWidget(
  MaterialApp(
    home: Directionality(
      textDirection: direction,
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: SizedBox(width: width, child: child),
      ),
    ),
  ),
);

List<Widget> _tiles(int count) => [
  for (var i = 0; i < count; i++) SizedBox(height: 40, child: Text('$i')),
];

void main() {
  group('AppTileGrid.forCount', () {
    int across(int count, WindowSize size) => AppTileGrid.forCount(count)(size);

    test('makes a block of every count it can, up to the size\'s columns', () {
      // A phone: two across whatever the count; an odd one cannot be filled.
      for (var n = 0; n <= 7; n++) {
        expect(across(n, WindowSize.compact), 2, reason: '$n');
      }
      // A tablet: three across when that fills the rows, else two.
      expect(across(6, WindowSize.medium), 3);
      expect(across(4, WindowSize.medium), 2);
      expect(across(9, WindowSize.medium), 3);
      // A wide window: four across, six is two rows of three.
      expect(across(4, WindowSize.expanded), 4);
      expect(across(8, WindowSize.expanded), 4);
      expect(across(6, WindowSize.expanded), 3);
      expect(across(3, WindowSize.expanded), 3);
    });

    test('a count nothing fills keeps the size\'s columns', () {
      expect(
        across(5, WindowSize.expanded),
        AppTileGrid.tiles(WindowSize.expanded),
      );
      expect(
        across(7, WindowSize.medium),
        AppTileGrid.tiles(WindowSize.medium),
      );
      expect(
        across(1, WindowSize.medium),
        AppTileGrid.tiles(WindowSize.medium),
      );
    });

    test('never fewer than one column, whatever the count', () {
      for (var n = 0; n <= 12; n++) {
        for (final size in WindowSize.values) {
          expect(across(n, size), greaterThanOrEqualTo(1), reason: '$n $size');
        }
      }
    });
  });

  group('AppTileGrid', () {
    testWidgets('tiles two across on a phone, the first at the start', (
      tester,
    ) async {
      await _pump(
        tester,
        AppTileGrid(columns: AppTileGrid.tiles, children: _tiles(3)),
      );
      final first = tester.getRect(find.text('0'));
      final second = tester.getRect(find.text('1'));
      final third = tester.getRect(find.text('2'));
      expect(first.top, second.top);
      // Right to left: the first tile is on the right.
      expect(first.center.dx, greaterThan(second.center.dx));
      // A last row that is not full keeps the columns above it.
      expect(third.top, greaterThan(first.top));
      expect(third.width, first.width);
    });

    testWidgets('more columns on a wider window', (tester) async {
      await _pump(
        tester,
        AppTileGrid(columns: AppTileGrid.tiles, children: _tiles(4)),
        width: 700,
      );
      expect(
        tester.getRect(find.text('2')).top,
        tester.getRect(find.text('0')).top,
      );
      expect(
        tester.getRect(find.text('3')).top,
        greaterThan(tester.getRect(find.text('0')).top),
      );
    });

    testWidgets('a short row goes first and its tiles share it', (
      tester,
    ) async {
      await _pump(
        tester,
        AppTileGrid(
          columns: AppTileGrid.tiles,
          spreadShortRow: true,
          children: _tiles(3),
        ),
        direction: TextDirection.ltr,
      );
      final lone = tester.getRect(find.text('0'));
      final pair = tester.getRect(find.text('1'));
      expect(lone.width, 390);
      expect(pair.top, greaterThan(lone.top));
      expect(tester.getRect(find.text('2')).top, pair.top);
      expect(pair.width, lessThan(390 / 2));
    });
  });

  testWidgets('AppSearchButton reads as a button named by its hint and grows '
      'with large text', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(3)),
          child: Scaffold(
            body: SizedBox(
              width: 200,
              child: AppSearchButton(
                hint: 'Search the adhkar by name or by words',
                onTap: () => taps++,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSemantics(find.byType(AppSearchButton)),
      isSemantics(
        label: 'Search the adhkar by name or by words',
        isButton: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.byType(AppSearchButton));
    expect(taps, 1);
    semantics.dispose();
  });
}
