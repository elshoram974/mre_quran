/// The words of an ayah as it is written, each with the marks that go with it,
/// so that joining them with spaces gives the ayah back.
///
/// A sign that stands alone is no word: the quarter's (۞) goes with the word
/// after it, any other with the word before. The ayah's number, [mark], goes
/// with the last word, on its line.
List<String> ayahWords(String text, {String? mark}) {
  final words = <String>[];
  var before = '';
  for (final part in text.trim().split(RegExp(r'\s+'))) {
    if (_letter.hasMatch(part)) {
      words.add('$before$part');
      before = '';
    } else if (part.startsWith('\u06DE') || words.isEmpty) {
      before += '$part ';
    } else {
      words.last += ' $part';
    }
  }
  if (words.isNotEmpty && mark != null) words.last += '\u00A0$mark';
  return words;
}

final RegExp _letter = RegExp('[\u0621-\u063A\u0641-\u064A\u0671]');

/// The signs after which a reciter may stop: م ط ج ق and the pair of three
/// dots. Not لا, where he may not.
final RegExp _stops = RegExp('[\u06D6\u06D7\u06D8\u06DA\u06DB]');

/// Whether a reciter may stop after [word].
bool isStop(String word) => _stops.hasMatch(word);
