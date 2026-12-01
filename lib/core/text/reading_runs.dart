import 'package:meta/meta.dart';

import '../search/search_folding.dart';

/// How a run of explanatory text is set, so a long page reads in layers: what
/// was said stands out from the narration around it, the Quran from the
/// prose, a reference steps back.
enum ReadingMark {
  /// Ordinary prose.
  plain,

  /// Words spoken or quoted: the Prophet's ﷺ words, a dua, a phrase the text
  /// discusses. Bold.
  spoken,

  /// Words of the Quran between ﴿ ﴾. In the accent colour.
  ayah,

  /// A reference between brackets made only of numbers, such as a hadith's
  /// number «(1067)» or an ayah's «[٢٦]». Muted.
  reference,

  /// The term a paragraph opens with, before its colon («الشرط الأول:»). Bold,
  /// in the accent colour.
  term,
}

/// A run of text and how it is set.
@immutable
class ReadingRun {
  /// Creates a run of [text] set as [mark].
  const ReadingRun(this.text, this.mark);

  /// The words, exactly as in the source.
  final String text;

  /// How they are set.
  final ReadingMark mark;

  @override
  bool operator ==(Object other) =>
      other is ReadingRun && other.text == text && other.mark == mark;

  @override
  int get hashCode => Object.hash(text, mark);

  @override
  String toString() => 'ReadingRun(${mark.name}: $text)';
}

/// Splits explanatory [text] into runs to set apart, leaving every character
/// of the source in place (joined, the runs are [text]).
///
/// - A short term before a colon at the very start (at most four words, no
///   full stop) is a [ReadingMark.term].
/// - ﴿…﴾ is [ReadingMark.ayah], brackets included.
/// - «…», "…" and ((…)) hold [ReadingMark.spoken] words; the marks themselves
///   stay plain. The hadith editions sometimes drop the last closing quote
///   where the text ends, so a straight quote left open runs to the end.
/// - Brackets, round or square, holding only numbers and separators are a
///   [ReadingMark.reference].
///
/// A narration with nothing quoted, such as one where a companion tells of a
/// dua in his own words, has [spoken] (the dhikr taken from it) marked where it
/// is found, ignoring tashkeel and the forms of alef and ya.
///
/// With [term] false no opening term is looked for: for text that does not
/// start a paragraph, such as the words after a quoted ayah.
List<ReadingRun> readingRuns(String text, {String? spoken, bool term = true}) {
  final runs = <ReadingRun>[];
  var start = 0;
  final opening = term ? _term.firstMatch(text) : null;
  if (opening != null &&
      opening.end < text.length &&
      opening[1]!.trim().split(RegExp(r'\s+')).length <= 4) {
    runs.add(ReadingRun(opening[0]!, ReadingMark.term));
    start = opening.end;
  }
  final body = _body(text, start);
  final quoted = body.any((run) => run.mark == ReadingMark.spoken);
  if (!quoted && spoken != null) {
    final found = _found(text, spoken);
    if (found != null) return found;
  }
  return _merged([...runs, ...body]);
}

/// "Term:" at the start, without a full stop, a newline, or a bracket in it.
final RegExp _term = RegExp(r'^([^:.\n()«»"﴿﴾]{1,40}):\s*');

/// A bracket's contents that make a reference: numbers and separators only.
final RegExp _reference = RegExp(r'^[0-9٠-٩۰-۹،,\s\-–/.]+$');

List<ReadingRun> _body(String text, int from) {
  final runs = <ReadingRun>[];
  final buffer = StringBuffer();
  var mark = ReadingMark.plain;
  void flush() {
    runs.add(ReadingRun(buffer.toString(), mark));
    buffer.clear();
  }

  // What closes the spoken words being read: «, " or ((.
  String? closer;
  var i = from;
  while (i < text.length) {
    final char = text[i];
    if (closer != null) {
      if (text.startsWith(closer, i)) {
        flush();
        mark = ReadingMark.plain;
        buffer.write(closer);
        i += closer.length;
        closer = null;
      } else {
        buffer.write(char);
        i++;
      }
      continue;
    }
    if (char == '﴿') {
      final end = text.indexOf('﴾', i);
      final stop = end < 0 ? text.length : end + 1;
      flush();
      runs.add(ReadingRun(text.substring(i, stop), ReadingMark.ayah));
      i = stop;
      continue;
    }
    final opens = text.startsWith('((', i)
        ? ('((', '))')
        : char == '«'
        ? ('«', '»')
        : char == '"'
        ? ('"', '"')
        : null;
    if (opens != null) {
      buffer.write(opens.$1);
      flush();
      mark = ReadingMark.spoken;
      closer = opens.$2;
      i += opens.$1.length;
      continue;
    }
    if (char == '(' || char == '[') {
      final end = text.indexOf(char == '(' ? ')' : ']', i);
      if (end > i + 1 && _reference.hasMatch(text.substring(i + 1, end))) {
        flush();
        runs.add(ReadingRun(text.substring(i, end + 1), ReadingMark.reference));
        i = end + 1;
        continue;
      }
    }
    buffer.write(char);
    i++;
  }
  flush();
  // Space alone between two marks is not words to set apart.
  return [
    for (final run in runs)
      run.mark == ReadingMark.spoken && run.text.trim().isEmpty
          ? ReadingRun(run.text, ReadingMark.plain)
          : run,
  ];
}

/// [text] with the place of [words] marked spoken, or null when they are not
/// in it.
List<ReadingRun>? _found(String text, String words) {
  final key = foldForSearch(words);
  if (key.isEmpty) return null;
  final folded = FoldedText.of(text);
  final at = folded.text.indexOf(key);
  if (at < 0) return null;
  final start = folded.origin[at];
  var end = folded.origin[at + key.length - 1] + 1;
  // Keep the last letter's marks with it.
  while (end < text.length && _isMark(text.codeUnitAt(end))) {
    end++;
  }
  return _merged([
    ReadingRun(text.substring(0, start), ReadingMark.plain),
    ReadingRun(text.substring(start, end), ReadingMark.spoken),
    ReadingRun(text.substring(end), ReadingMark.plain),
  ]);
}

/// Whether [code] is a mark written over or under a letter (harakat, shadda,
/// sukun, superscript alef, Quranic marks).
bool _isMark(int code) =>
    (code >= 0x0610 && code <= 0x061A) ||
    (code >= 0x064B && code <= 0x065F) ||
    code == 0x0670 ||
    (code >= 0x06D6 && code <= 0x06ED);

/// [runs] without empty runs, neighbours of one kind joined.
List<ReadingRun> _merged(List<ReadingRun> runs) {
  final out = <ReadingRun>[];
  for (final run in runs) {
    if (run.text.isEmpty) continue;
    if (out.isNotEmpty && out.last.mark == run.mark) {
      out.last = ReadingRun(out.last.text + run.text, run.mark);
    } else {
      out.add(run);
    }
  }
  return out;
}
