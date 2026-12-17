import 'package:meta/meta.dart';

/// One of the forty hadith of an-Nawawi, in the three parts the edition gives
/// it in: who narrated it, what was said, and who collected it (`docs/ARBAEEN_SOURCES.md`).
@immutable
class Hadith {
  /// Creates a hadith.
  const Hadith({
    required this.number,
    required this.lead,
    required this.spoken,
    required this.takhrij,
  });

  /// Its place in the book, from 1.
  final int number;

  /// Who narrated it, up to where the words begin.
  final String lead;

  /// The words of the Prophet, or the story, to its end.
  final String spoken;

  /// Who collected it, and what an-Nawawi says of it.
  final String takhrij;

  /// The whole hadith, as copied and shared.
  String get text => '$lead $spoken $takhrij';

  /// The first words of [spoken], to tell this hadith from the others by: up
  /// to the first full stop or comma after [minWords] words (a colon, after
  /// three, as "يا عبادي:" is a call, not a title; a call's "!" or "؟" never
  /// ends it), or [maxWords] words and an ellipsis.
  String opening({int minWords = 2, int maxWords = 7}) {
    final words = spoken.replaceFirst(_openingQuotes, '').split(' ');
    final out = <String>[];
    for (final word in words) {
      if (out.length == maxWords) {
        // Never cut inside the blessing after the Prophet's name.
        if (out.last.replaceAll(_marks, '') == 'صلى') out.removeLast();
        return '${out.join(' ')}…';
      }
      final stops = _trailing.stringMatch(word) ?? '';
      out.add(word.replaceFirst(_trailing, ''));
      final ends =
          stops.contains(_ends) ||
          (stops.contains(':') && out.length >= minWords + 1);
      if (ends && out.length >= minWords) return out.join(' ');
    }
    return out.join(' ');
  }

  /// [spoken] in the pieces a person learns it by, each ending at a stop. A
  /// piece of one word goes with the next, so none is too small to be a clue,
  /// and one of more than [longPiece] words is cut into pieces of about six.
  List<String> get phrases {
    final pieces = <String>[
      for (final match in _piece.allMatches(spoken)) match.group(0)!.trim(),
    ]..removeWhere((piece) => piece.isEmpty);
    final joined = <String>[];
    var carried = '';
    for (final piece in pieces) {
      final both = carried.isEmpty ? piece : '$carried $piece';
      if (both.split(' ').length < 2) {
        carried = both;
        continue;
      }
      joined.add(both);
      carried = '';
    }
    if (carried.isNotEmpty) {
      joined.isEmpty
          ? joined.add(carried)
          : joined[joined.length - 1] += ' $carried';
    }
    return [for (final piece in joined) ..._cut(piece)];
  }

  /// Most words of a piece before it is cut.
  static const int longPiece = 9;

  static Iterable<String> _cut(String piece) sync* {
    final words = piece.split(' ');
    if (words.length <= longPiece) {
      yield piece;
      return;
    }
    final parts = (words.length / 6).round();
    final size = (words.length / parts).ceil();
    for (var at = 0; at < words.length; at += size) {
      yield words.skip(at).take(size).join(' ');
    }
  }

  static final RegExp _openingQuotes = RegExp('^["“«\\s]+');
  static final RegExp _marks = RegExp('[\u064B-\u065F\u0670]');
  static final RegExp _ends = RegExp('[.،؛]');
  static final RegExp _trailing = RegExp('[،.؛:؟!"“”«»]+\$');
  static final RegExp _piece = RegExp('[^،.؛:؟!]+[،.؛:؟!"“”«»]*');

  @override
  bool operator ==(Object other) =>
      other is Hadith &&
      other.number == number &&
      other.lead == lead &&
      other.spoken == spoken &&
      other.takhrij == takhrij;

  @override
  int get hashCode => Object.hash(number, lead, spoken, takhrij);
}

/// The book: the forty-two hadith, numbered from 1.
@immutable
class ArbaeenBook {
  /// Creates the book from [hadiths], in order.
  ArbaeenBook(List<Hadith> hadiths) : hadiths = List.unmodifiable(hadiths);

  /// How many hadith the book has: forty, and two the author added.
  static const int count = 42;

  /// The hadith, by number minus one.
  final List<Hadith> hadiths;

  /// The hadith numbered [number], or null.
  Hadith? byNumber(int number) =>
      number >= 1 && number <= hadiths.length ? hadiths[number - 1] : null;
}

/// What the person has done in the book, kept on the phone.
@immutable
class ArbaeenProgress {
  /// Creates progress.
  const ArbaeenProgress({this.memorised = const {}, this.last});

  /// The numbers of the hadith the person marked as learnt.
  final Set<int> memorised;

  /// The hadith read last, or null before the first.
  final int? last;

  /// A copy with [memorised] or [last] changed.
  ArbaeenProgress copyWith({Set<int>? memorised, int? last}) => ArbaeenProgress(
    memorised: memorised ?? this.memorised,
    last: last ?? this.last,
  );
}

/// The number of the hadith to offer on [day]: one each calendar day, round
/// the book in order. Days are counted on the calendar, not as 24 hours, so a
/// change of the clock never skips or repeats one.
int hadithOfTheDay(DateTime day, {int count = ArbaeenBook.count}) {
  final days = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(1970)).inDays;
  return days % count + 1;
}
