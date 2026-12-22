/// [text] set to read right to left wherever it is pasted: each line starts
/// with a right-to-left mark, so an app that takes a line's direction from its
/// first letter (or from its own language) still lays Arabic and its reference
/// out from the right.
String rightToLeft(String text) =>
    text.split('\n').map((line) => '$_rightToLeftMark$line').join('\n');

const String _rightToLeftMark = '\u200f';
