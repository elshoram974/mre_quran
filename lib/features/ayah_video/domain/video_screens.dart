import 'dart:math' as math;

import 'ayah_words.dart';

/// Words `from` up to, not including, `to`.
typedef WordSpan = ({int from, int to});

/// Lays the words of a video out: which are on the screen together, and on
/// which lines, at most [maxLines] at a time.
///
/// It takes the fewest screens that hold them, and among those the ones that
/// change where a reciter may stop, else before a «و», else evenly. The lines
/// of a screen are as few as hold its words, and as even as they can be.
class VideoScreens {
  /// Creates the layout of [words], [widths] wide each and [space] apart, on
  /// lines at most [width] wide.
  VideoScreens({
    required this.words,
    required List<double> widths,
    required this.space,
    required this.width,
    this.maxLines = 3,
    Set<int> ayahStarts = const {},
  }) : _ayahStarts = ayahStarts {
    var at = 0.0;
    for (final width in widths) {
      _before.add(at);
      at += width + space;
    }
    _before.add(at);
  }

  /// The words, in order.
  final List<String> words;

  /// The width of a space between two words.
  final double space;

  /// The width of a line.
  final double width;

  /// The most lines on the screen together.
  final int maxLines;

  /// The words that open an ayah: it starts on a new screen where it can.
  final Set<int> _ayahStarts;

  final List<double> _before = [];

  double _widthOf(int from, int to) => _before[to] - _before[from] - space;

  /// How many lines hold the words from [from] to [to]; a word wider than a
  /// line has one to itself.
  int _lineCount(int from, int to) {
    var lines = 1;
    var first = from;
    for (var i = from + 1; i < to; i++) {
      if (_widthOf(first, i + 1) > width) {
        lines++;
        first = i;
      }
    }
    return lines;
  }

  /// The screens, each a list of lines.
  List<List<WordSpan>> get screens {
    final count = words.length;
    if (count == 0) return const [];
    final cost = List<double>.filled(count + 1, double.infinity)..[0] = 0;
    final from = List<int>.filled(count + 1, 0);
    final ideal = count / math.max(1, (_lineCount(0, count) / maxLines).ceil());
    for (var to = 1; to <= count; to++) {
      for (var first = to - 1; first >= 0; first--) {
        if (first < to - 1 && _lineCount(first, to) > maxLines) break;
        final off = (to - first - ideal) / ideal;
        final all = cost[first] + 3 + _breakCost(to) + off * off * 3;
        if (all < cost[to]) {
          cost[to] = all;
          from[to] = first;
        }
      }
    }
    final out = <List<WordSpan>>[];
    for (var to = count; to > 0; to = from[to]) {
      out.add(_lines(from[to], to));
    }
    return out.reversed.toList();
  }

  /// How bad it is to change the screen before word [at].
  double _breakCost(int at) {
    if (at == words.length) return 0;
    if (_ayahStarts.contains(at)) return -2;
    if (isStop(words[at - 1])) return 0;
    return words[at].startsWith('و') ? 2 : 6;
  }

  List<WordSpan> _lines(int from, int to) {
    final count = _lineCount(from, to);
    // The least sum of squares is the most even.
    final best = <(int, int), ({double cost, int first})>{};
    double solve(int end, int lines) {
      if (end == from) return lines == 0 ? 0 : double.infinity;
      if (lines == 0) return double.infinity;
      final known = best[(end, lines)];
      if (known != null) return known.cost;
      var cost = double.infinity;
      var first = end - 1;
      for (var i = end - 1; i >= from; i--) {
        final its = _widthOf(i, end);
        if (its > width && i < end - 1) break;
        final all = solve(i, lines - 1) + its * its;
        if (all < cost) {
          cost = all;
          first = i;
        }
      }
      best[(end, lines)] = (cost: cost, first: first);
      return cost;
    }

    solve(to, count);
    final out = <WordSpan>[];
    var end = to;
    for (var lines = count; lines > 0; lines--) {
      final first = best[(end, lines)]!.first;
      out.add((from: first, to: end));
      end = first;
    }
    return out.reversed.toList();
  }
}
