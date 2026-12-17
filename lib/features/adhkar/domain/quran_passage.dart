import 'package:meta/meta.dart';

/// A run of ayahs of one surah, inclusive at both ends.
@immutable
class AyahSpan {
  /// Creates the span of surah [surah] from ayah [from] to ayah [to].
  const AyahSpan({required this.surah, required this.from, required this.to});

  /// Surah number, 1 to 114.
  final int surah;

  /// First ayah.
  final int from;

  /// Last ayah. Equals [from] for a single ayah.
  final int to;

  /// Whether the span starts at the beginning of its surah.
  bool get opensSurah => from == 1;

  @override
  bool operator ==(Object other) =>
      other is AyahSpan &&
      other.surah == surah &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(surah, from, to);
}

/// What a Quran dhikr recites: only references. The words come from the
/// verified Quran text, never from the adhkar data.
@immutable
class QuranPassage {
  /// Creates a passage of [spans], read in order.
  const QuranPassage({required this.spans, required this.recited});

  /// The ayahs, in reading order.
  final List<AyahSpan> spans;

  /// Whether the ayahs are recited as the Quran is, or said in their words as
  /// a supplication or a phrase of dhikr.
  ///
  /// A recitation begins with the isti'adha, once (An-Nahl 16:98), and at the
  /// start of each surah that has one, with the basmala. Said as a
  /// supplication ("ربنا آتنا في الدنيا حسنة") neither is said: the words
  /// are not read as Quran, so they are not put there (`docs/DECISIONS.md`,
  /// D-163).
  final bool recited;
}

/// Recitation formulas that are not ayahs of any surah's text.
abstract final class Recitation {
  /// The isti'adha said before reciting the Quran.
  static const String istiadha =
      'أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ';

  /// The heading of a surah by its Arabic [name]: "سورة الإخلاص". Arabic
  /// whatever the interface language, like the ayahs it heads.
  static String surahTitle(String name) => 'سورة $name';
}
