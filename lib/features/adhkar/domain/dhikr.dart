import 'package:meta/meta.dart';

import 'quran_passage.dart';

/// Whom a dua said for another person is said for: a man or a woman. A dua
/// with no words for a woman ([Dhikr.feminineText] null) reads the same for
/// both.
enum DuaAddressee {
  /// A man: the words as the evidence gives them.
  man,

  /// A woman: the words with their pronouns and verbs made feminine.
  woman,
}

/// One dhikr or dua with the number of times to say it and its evidence.
@immutable
class Dhikr {
  /// Creates a dhikr.
  const Dhikr({
    required this.order,
    required this.text,
    required this.repeat,
    required this.repeatLabel,
    this.source,
    required this.variant,
    this.label,
    this.feminineText,
    this.virtue,
    this.hadithText,
    this.vocabulary,
    this.quran,
    this.onlyAfter = const {},
  });

  /// Position in its source file. Unique inside one file.
  final int order;

  /// The words to say, with tashkeel, exactly as in the source file. Empty
  /// for a [quran] dhikr, whose words come from the Quran text.
  final String text;

  /// The words said for a woman, for a dua said for another person (the
  /// deceased, the sick, one who sneezed). Made by the build tool from [text]
  /// by swapping listed words; null when the dua is the same for both.
  final String? feminineText;

  /// Whether the dua has words for a woman as well as a man.
  bool get hasFeminine => feminineText != null;

  /// The words to say for [addressee].
  String textFor(DuaAddressee addressee) => switch (addressee) {
    DuaAddressee.woman => feminineText ?? text,
    DuaAddressee.man => text,
  };

  /// How many times to say it. At least 1.
  final int repeat;

  /// [repeat] written in words, with tashkeel.
  final String repeatLabel;

  /// The evidence: the Quran reference or the hadith reference and its grading.
  ///
  /// Required of an adhkar entry (the parser refuses one without it); a dua
  /// may have none, and then it is null.
  final String? source;

  /// Whether there is evidence to show: a source line or Quran ayahs.
  bool get hasEvidence => source != null || quran != null;

  /// Which part of a shared file this belongs to. The collection filters by it
  /// (for the morning and evening file: 0 both, 1 morning only, 2 evening only).
  final int variant;

  /// A short line above the words saying when or by whom they are said ("when
  /// he sneezes", "the dua of Yunus"), when the words alone would not tell.
  final String? label;

  /// The reward or benefit mentioned in the evidence, if the source states one.
  final String? virtue;

  /// The hadith the dhikr is taken from, with its chain, if the source has it.
  final String? hadithText;

  /// Prayers (`fajr`, `dhuhr`, `asr`, `maghrib`, `isha`) it is said after,
  /// when it is not said after every prayer. Empty means after any.
  final Set<String> onlyAfter;

  /// Whether a list said after [prayer] (`fajr`, `dhuhr`, `asr`, `maghrib`,
  /// `isha`; null when it is not known which was prayed last) needs this
  /// dhikr to be finished.
  ///
  /// One said after every prayer always is. One said only after some prayers
  /// is when [prayer] is among them. When [prayer] is unknown, as when no
  /// place is set and so there are no prayer times, it is not: it still shows
  /// with its note and can be counted, but the list does not wait for it.
  bool isRequiredAfter(String? prayer) =>
      onlyAfter.isEmpty || (prayer != null && onlyAfter.contains(prayer));

  /// Whether this dhikr is surely not said after [prayer]: it names other
  /// prayers and [prayer] is known. The steps leave such a dhikr out.
  bool isExcludedAfter(String? prayer) =>
      prayer != null && onlyAfter.isNotEmpty && !onlyAfter.contains(prayer);

  /// The ayahs to recite, for a dhikr that is a passage of the Quran.
  final QuranPassage? quran;

  /// This dhikr reciting [passage] from the verified Quran text in place of
  /// the words its source typed (a dataset that writes the ayahs without their
  /// numbers). Everything else is kept.
  Dhikr reciting(QuranPassage passage) => Dhikr(
    order: order,
    text: '',
    repeat: repeat,
    repeatLabel: repeatLabel,
    source: source,
    variant: variant,
    label: label,
    virtue: virtue,
    hadithText: hadithText,
    vocabulary: vocabulary,
    quran: passage,
    onlyAfter: onlyAfter,
  );

  /// Explanation of difficult words in [hadithText], if the source has it.
  final String? vocabulary;
}
