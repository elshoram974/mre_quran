import 'package:meta/meta.dart';

/// When each word of an ayah starts, in milliseconds of its recording, and
/// when the last one ends.
@immutable
class WordTimes {
  /// Creates the times; [starts] rise, and [end] is after them.
  const WordTimes(this.starts, this.end);

  /// The times of [words] in a recording that says them from [from] to [to],
  /// for one no one has timed: by how long each word takes to say.
  factory WordTimes.estimated(
    List<String> words, {
    int from = 0,
    required int to,
  }) {
    final weights = [for (final word in words) _weight(word)];
    // The ayah's last word is drawn out.
    if (weights.isNotEmpty) weights.last += 2.5;
    final total = weights.fold(0.0, (sum, weight) => sum + weight);
    // A recording opens and closes with a breath of silence.
    final silence = ((to - from) * .04).clamp(0, 400).toDouble();
    final said = to - from - 2 * silence;
    var before = 0.0;
    final starts = <int>[];
    for (final weight in weights) {
      starts.add((from + silence + said * before / total).round());
      before += weight;
    }
    return WordTimes(starts, (to - silence).round());
  }

  /// When each word starts.
  final List<int> starts;

  /// When the last word ends.
  final int end;

  /// When word [index] ends: where the next one starts.
  int endOf(int index) => index + 1 < starts.length ? starts[index + 1] : end;

  /// These times, [by] milliseconds later.
  WordTimes shifted(int by) =>
      WordTimes([for (final start in starts) start + by], end + by);

  static final RegExp _letters = RegExp('[\u0621-\u063A\u0641-\u064A]');
  static final RegExp _drawn = RegExp('\u0653');
  static final RegExp _long = RegExp(
    '[\u0670\u0627\u0648\u0649](?![\u064B-\u0652])',
  );
  static final RegExp _doubled = RegExp('\u0651');
  static final RegExp _stop = RegExp('[\u06D6\u06D8\u06DA]');

  /// How long [word] takes to say, in letters: a madd is several, and so is a
  /// breath at a stop.
  static double _weight(String word) =>
      1 +
      _letters.allMatches(word).length +
      _drawn.allMatches(word).length * 3.5 +
      _long.allMatches(word).length * .6 +
      _doubled.allMatches(word).length * .8 +
      _stop.allMatches(word).length * 3;

  @override
  bool operator ==(Object other) =>
      other is WordTimes &&
      other.end == end &&
      other.starts.length == starts.length &&
      other.starts.indexed.every((e) => e.$2 == starts[e.$1]);

  @override
  int get hashCode => Object.hash(end, Object.hashAll(starts));
}
