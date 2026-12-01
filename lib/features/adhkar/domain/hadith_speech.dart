import 'package:meta/meta.dart';

import '../../../core/search/search_folding.dart';

/// A run of a hadith's text: either the words spoken in it (the Prophet's ﷺ
/// words, or the dua itself) or the narration around them.
@immutable
class HadithRun {
  /// Creates a run of [text].
  const HadithRun(this.text, {required this.spoken});

  /// The words, exactly as in the source.
  final String text;

  /// Whether these are the words spoken, shown bold.
  final bool spoken;

  @override
  bool operator ==(Object other) =>
      other is HadithRun && other.text == text && other.spoken == spoken;

  @override
  int get hashCode => Object.hash(text, spoken);

  @override
  String toString() => 'HadithRun(${spoken ? 'spoken' : 'narration'}: $text)';
}

/// Splits [hadith] into the words spoken in it and the narration around them,
/// leaving every character of the source in place.
///
/// The hadith editions put what was said between straight quotes ("…"), and
/// the morning and evening dataset puts it between double brackets ((…)).
/// The editions' last closing quote is sometimes dropped where the text ends,
/// so a quote left open runs to the end.
///
/// A narration with no quoted words, such as one where a companion tells of a
/// dua in his own words, has [words] (the dhikr taken from it) marked where
/// they are found, ignoring tashkeel and the forms of alef and ya. When they
/// are not found either, the whole text is one plain run.
List<HadithRun> splitHadithSpeech(String hadith, {String? words}) {
  final quoted = _quoted(hadith);
  if (quoted != null) return quoted;
  if (words != null) {
    final found = _found(hadith, words);
    if (found != null) return found;
  }
  return [if (hadith.isNotEmpty) HadithRun(hadith, spoken: false)];
}

/// The runs between quotes or double brackets, or null when there are none.
/// The marks stay with the narration: only the words go bold.
List<HadithRun>? _quoted(String hadith) {
  final runs = <HadithRun>[];
  final buffer = StringBuffer();
  var spoken = false;
  var marked = false;
  void flush() {
    runs.add(HadithRun(buffer.toString(), spoken: spoken));
    buffer.clear();
  }

  for (var i = 0; i < hadith.length; i++) {
    final quote = hadith[i] == '"';
    if (!spoken && (quote || hadith.startsWith('((', i))) {
      final mark = quote ? 1 : 2;
      buffer.write(hadith.substring(i, i + mark));
      flush();
      spoken = marked = true;
      i += mark - 1;
    } else if (spoken && (quote || hadith.startsWith('))', i))) {
      final mark = quote ? 1 : 2;
      flush();
      spoken = false;
      buffer.write(hadith.substring(i, i + mark));
      i += mark - 1;
    } else {
      buffer.write(hadith[i]);
    }
  }
  flush();
  if (!marked) return null;
  return _merged([
    // Space alone between two marks is not words to bold.
    for (final run in runs)
      run.spoken && run.text.trim().isEmpty
          ? HadithRun(run.text, spoken: false)
          : run,
  ]);
}

/// [hadith] with the place of [words] marked, or null when they are not in it.
List<HadithRun>? _found(String hadith, String words) {
  final key = foldForSearch(words);
  if (key.isEmpty) return null;
  final folded = FoldedText.of(hadith);
  final at = folded.text.indexOf(key);
  if (at < 0) return null;
  final start = folded.origin[at];
  var end = folded.origin[at + key.length - 1] + 1;
  // Keep the last letter's marks with it.
  while (end < hadith.length && _isMark(hadith.codeUnitAt(end))) {
    end++;
  }
  return _merged([
    HadithRun(hadith.substring(0, start), spoken: false),
    HadithRun(hadith.substring(start, end), spoken: true),
    HadithRun(hadith.substring(end), spoken: false),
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
List<HadithRun> _merged(List<HadithRun> runs) {
  final out = <HadithRun>[];
  for (final run in runs) {
    if (run.text.isEmpty) continue;
    if (out.isNotEmpty && out.last.spoken == run.spoken) {
      out.last = HadithRun(out.last.text + run.text, spoken: run.spoken);
    } else {
      out.add(run);
    }
  }
  return out;
}
