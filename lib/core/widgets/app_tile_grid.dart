import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../layout/adaptive_layout.dart';
import '../theme/app_tokens.dart';

/// Lays tiles out in rows of equal columns, as many as the width it is given
/// allows (`docs/UI_RULES.md`, section 4: by the constraints, never by the
/// device).
///
/// The first tile is at the start of the first row, so in Arabic it is on the
/// right.
class AppTileGrid extends StatelessWidget {
  /// Creates a grid of [children].
  const AppTileGrid({
    super.key,
    required this.children,
    this.columns = cards,
    this.spreadShortRow = false,
    this.equalHeights = false,
  });

  /// The tiles, in reading order.
  final List<Widget> children;

  /// How many columns a width of this size class gets.
  final int Function(WindowSize size) columns;

  /// Whether a row that the tiles cannot fill goes first, its tiles sharing
  /// its whole width, so no row ends in a gap. For a handful of tiles of equal
  /// weight, such as the sections of a tab.
  final bool spreadShortRow;

  /// Whether the tiles of a row are as tall as its tallest, so a name that
  /// takes a second line does not leave its neighbour short.
  final bool equalHeights;

  /// Cards that hold a row of text: one across on a phone, two wider.
  static int cards(WindowSize size) => size == WindowSize.compact ? 1 : 2;

  /// Small tiles: two across on a phone, so many show at once, then three and
  /// four.
  static int tiles(WindowSize size) => switch (size) {
    WindowSize.compact => 2,
    WindowSize.medium => 3,
    WindowSize.expanded => 4,
  };

  /// The columns for exactly [count] tiles, so that however many are shown
  /// (a feature switched off takes its tile away) they make a block: as many
  /// as [tiles] gives, or the most below that which fill every row (four are
  /// a square, six are two rows of three). A count nothing fills (five, seven)
  /// keeps [tiles]'s columns, and [spreadShortRow] puts the odd row first.
  static int Function(WindowSize size) forCount(
    int count, [
    int Function(WindowSize size) widest = tiles,
  ]) => (size) {
    final most = widest(size);
    for (var across = most; across >= 2; across--) {
      if (count % across == 0) return across;
    }
    return most;
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final across = math.max(
        1,
        columns(WindowSize.fromWidth(constraints.maxWidth)),
      );
      // The rows, each as many tiles as it holds.
      final sizes = <int>[];
      var left = children.length;
      if (spreadShortRow && left % across != 0) {
        sizes.add(left % across);
        left -= sizes.first;
      }
      for (; left > 0; left -= across) {
        sizes.add(left < across ? left : across);
      }
      var next = 0;
      // A row as tall as its tallest tile when they are to match.
      Widget level(Widget row) =>
          equalHeights ? IntrinsicHeight(child: row) : row;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTokens.spaceMedium,
        children: [
          for (final size in sizes)
            level(
              Row(
                crossAxisAlignment: equalHeights
                    ? CrossAxisAlignment.stretch
                    : CrossAxisAlignment.start,
                spacing: AppTokens.spaceMedium,
                children: [
                  for (var i = 0; i < size; i++)
                    Expanded(child: children[next++]),
                  // A last row that is not full keeps the columns above it.
                  if (!spreadShortRow)
                    for (var i = size; i < across; i++)
                      const Expanded(child: SizedBox.shrink()),
                ],
              ),
            ),
        ],
      );
    },
  );
}
