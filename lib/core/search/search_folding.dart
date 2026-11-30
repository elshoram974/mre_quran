import 'dart:typed_data';

/// Text folded for matching, with the place in the source of each folded
/// character.
///
/// The folded text is a derived search key. It never replaces the verbatim
/// text shown to the reader; [origin] leads a match found in it back to that
/// text, for highlighting the words that matched.
class FoldedText {
  const FoldedText._(this.text, this.origin);

  /// Folds [source] with the rules of [foldForSearch].
  factory FoldedText.of(String source) {
    final out = Uint16List(source.length);
    final origin = Int32List(source.length);
    var length = 0;
    // True at the start, so leading separators are dropped.
    var lastSpace = true;
    for (var i = 0; i < source.length; i++) {
      final code = source.codeUnitAt(i);
      if (_isSilent(code)) continue;
      final folded = _fold(code);
      if (folded < 0) {
        if (!lastSpace) {
          out[length] = _space;
          origin[length] = i;
          length++;
          lastSpace = true;
        }
        continue;
      }
      out[length] = folded;
      origin[length] = i;
      length++;
      lastSpace = false;
    }
    // A separator at the end is dropped too.
    if (length > 0 && lastSpace) length--;
    return FoldedText._(
      String.fromCharCodes(out, 0, length),
      Int32List.sublistView(origin, 0, length),
    );
  }

  /// The folded text: single spaces between words, none at either end.
  final String text;

  /// For each code unit of [text], the index in the source of the code unit
  /// it came from.
  final Int32List origin;
}

/// Folds [source] for matching only, the same way for every search in the
/// app (the Quran text, the index, and the adhkar), so a word typed one way
/// finds it written another way:
///
/// - Arabic diacritics, Quranic marks, and tatweel are removed.
/// - Invisible format characters (zero-width joiners, direction marks, the
///   byte-order mark, the soft hyphen) are removed.
/// - Alef forms (أ إ آ ٱ) become ا; ى, ئ, Persian ی and Urdu ے become ي;
///   ؤ becomes و; ة and the Persian and Urdu heh forms become ه; Persian
///   ک becomes ك.
/// - Arabic-Indic and Persian digits become Latin digits.
/// - Latin letters become lower case.
/// - Anything that is not a letter or a digit (spaces, punctuation, symbols)
///   is a word break: one space between words, none at either end.
///
/// The result is a derived search key, never shown in place of the source.
String foldForSearch(String source) => FoldedText.of(source).text;

const int _space = 0x20;

/// Characters dropped without leaving a word break.
bool _isSilent(int code) =>
    // Arabic signs above and below letters, and harakat.
    (code >= 0x0610 && code <= 0x061A) ||
    (code >= 0x064B && code <= 0x065F) ||
    code == 0x0670 ||
    // Quranic annotation signs, small letters, and pause marks.
    (code >= 0x06D6 && code <= 0x06ED) ||
    (code >= 0x08CA && code <= 0x08FF) ||
    // Tatweel.
    code == 0x0640 ||
    // Format characters: soft hyphen, Arabic letter mark, Mongolian vowel
    // separator, zero-width space and joiners, direction marks and
    // embeddings, word joiner and isolates, byte-order mark.
    code == 0x00AD ||
    code == 0x061C ||
    code == 0x180E ||
    (code >= 0x200B && code <= 0x200F) ||
    (code >= 0x202A && code <= 0x202E) ||
    (code >= 0x2060 && code <= 0x206F) ||
    code == 0xFEFF;

/// The folded form of a letter or digit, or -1 for a word break.
int _fold(int code) {
  // ASCII.
  if (code < 0x80) {
    if (code >= 0x61 && code <= 0x7A) return code;
    if (code >= 0x30 && code <= 0x39) return code;
    if (code >= 0x41 && code <= 0x5A) return code + 0x20;
    return -1;
  }
  // Arabic.
  if (code >= 0x0620 && code <= 0x06FF) {
    return switch (code) {
      // أ إ آ and the wasla, wavy hamza, and high hamza alefs.
      0x0622 || 0x0623 || 0x0625 || 0x0671 || 0x0672 || 0x0673 => 0x0627,
      // ى ئ, Persian ی, Urdu ے and ۓ.
      0x0649 || 0x0626 || 0x06CC || 0x06D2 || 0x06D3 => 0x064A,
      // ؤ.
      0x0624 => 0x0648,
      // ة, Urdu ہ ھ ۃ ۂ, Persian ۀ, Kurdish ە.
      0x0629 ||
      0x06C1 ||
      0x06BE ||
      0x06C3 ||
      0x06C2 ||
      0x06C0 ||
      0x06D5 => 0x0647,
      // Persian ک and Sindhi ڪ.
      0x06A9 || 0x06AA => 0x0643,
      // Arabic-Indic and Persian digits.
      >= 0x0660 && <= 0x0669 => code - 0x0660 + 0x30,
      >= 0x06F0 && <= 0x06F9 => code - 0x06F0 + 0x30,
      // Letters.
      (>= 0x0620 && <= 0x063F) ||
      (>= 0x0641 && <= 0x064A) ||
      0x066E ||
      0x066F ||
      (>= 0x0674 && <= 0x06D3) ||
      0x06EE ||
      0x06EF ||
      (>= 0x06FA && <= 0x06FC) ||
      0x06FF => code,
      // Punctuation and signs: ، ؛ ؟ ٪ ٫ ٬ ٭ ۔ ۞ and the like.
      _ => -1,
    };
  }
  // Arabic Supplement and Extended-A letters.
  if ((code >= 0x0750 && code <= 0x077F) ||
      (code >= 0x08A0 && code <= 0x08C9)) {
    return code;
  }
  // Latin-1 and Latin Extended letters, in lower case.
  if (code >= 0x00C0 && code <= 0x024F && code != 0x00D7 && code != 0x00F7) {
    final lower = String.fromCharCode(code).toLowerCase();
    return lower.length == 1 ? lower.codeUnitAt(0) : code;
  }
  return -1;
}
