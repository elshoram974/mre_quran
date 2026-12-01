import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../quran_text/domain/quran_text.dart';
import '../domain/dhikr.dart';
import '../domain/quran_passage.dart';
import 'dua_addressee_provider.dart';

/// One piece of a recited passage, as a card lays it out.
sealed class PassagePart {
  const PassagePart();
}

/// A formula said before reciting and not an ayah of the surah's text: the
/// isti'adha or the basmala, centred on a line of its own.
final class PassageFormula extends PassagePart {
  /// Creates the formula [text].
  const PassageFormula(this.text);

  /// The words.
  final String text;
}

/// The name of a surah, heading its ayahs when one dhikr recites several
/// surahs (Al-Ikhlas, Al-Falaq and An-Nas), so each reads as its own.
final class PassageSurahTitle extends PassagePart {
  /// Creates the heading of surah [surah], called [title].
  const PassageSurahTitle(this.surah, this.title);

  /// Surah number.
  final int surah;

  /// "سورة الإخلاص".
  final String title;
}

/// A run of ayahs, each followed by its number as the Mushaf marks it, so the
/// ayahs never read as one sentence.
final class PassageAyahs extends PassagePart {
  /// Creates the run of [ayahs].
  const PassageAyahs(this.ayahs);

  /// Each ayah's words and its number mark.
  final List<({AyahRef ref, String words, String mark})> ayahs;
}

/// The recitation of [passage], read from the verified Quran text in the
/// script the reader shows ([QuranText.mushaf]).
///
/// Nothing is typed here. In order: the isti'adha when the passage starts one
/// (always when it begins inside a surah, as an ayah is recited; and when the
/// data asks for it before a surah); then for each span, its surah's name when
/// the passage recites more than one surah, the basmala when the span opens a
/// surah that has one (not Al-Fatiha, whose basmala is its first ayah, and not
/// At-Tawba), and its ayahs, each ending in its number ([ayahMark]).
List<PassagePart> passageParts(QuranPassage passage, QuranText text) {
  // An ayah from inside a surah is recited after the isti'adha; a surah from
  // its beginning after its basmala.
  final insideSurah =
      passage.spans.isNotEmpty && !passage.spans.first.opensSurah;
  final surahs = {for (final span in passage.spans) span.surah};
  final parts = <PassagePart>[
    if (passage.istiadha || insideSurah)
      const PassageFormula(Recitation.istiadha),
  ];
  int? lastSurah;
  for (final span in passage.spans) {
    if (surahs.length > 1 && span.surah != lastSurah) {
      parts.add(
        PassageSurahTitle(
          span.surah,
          Recitation.surahTitle(text.metadata.surah(span.surah).arabicName),
        ),
      );
    }
    lastSurah = span.surah;
    if (span.opensSurah && text.hasBasmala(span.surah)) {
      parts.add(PassageFormula(text.mushafBasmala));
    }
    parts.add(
      PassageAyahs([
        for (var ayah = span.from; ayah <= span.to; ayah++)
          (
            ref: AyahRef(span.surah, ayah),
            words: text.mushaf(AyahRef(span.surah, ayah)),
            mark: ayahMark(text, AyahRef(span.surah, ayah)),
          ),
      ]),
    );
  }
  return parts;
}

/// The recitation of [passage] as plain text, each part on its own line and
/// each ayah followed by its number: what a screen reader and a test read.
String composePassage(QuranPassage passage, QuranText text) => [
  for (final part in passageParts(passage, text))
    switch (part) {
      PassageFormula(:final text) => text,
      PassageSurahTitle(:final title) => title,
      PassageAyahs(:final ayahs) => [
        for (final ayah in ayahs) '${ayah.words}\u00A0${ayah.mark}',
      ].join(' '),
    },
].join('\n');

/// The ayah [ref] followed by its number, tied to its last word by a no-break
/// space, so a line never starts with a number.
String ayahWithMark(QuranText text, AyahRef ref) =>
    '${text.mushaf(ref)}\u00A0${ayahMark(text, ref)}';

/// The number of ayah [ref] as the Mushaf marks it: the Mushaf font's
/// ornament, or, without the Mushaf script, the end-of-ayah sign (U+06DD)
/// before the number in Arabic-Indic digits, which the Quran font draws as the
/// number inside the ornament.
String ayahMark(QuranText text, AyahRef ref) =>
    text.mark(ref) ??
    '\u06DD${String.fromCharCodes([for (final digit in '${ref.ayah}'.codeUnits) digit - 0x30 + 0x0660])}';

/// "البقرة ٢٥٥" or "آل عمران ١٩٠–٢٠٠" for each span, joined by Arabic commas.
String describePassage(
  QuranPassage passage,
  QuranText text,
  String Function(int) digits,
) => [
  for (final span in passage.spans)
    '${text.metadata.surah(span.surah).arabicName} '
        '${digits(span.from)}${span.to == span.from ? '' : '–${digits(span.to)}'}',
].join('، ');

/// The words of a dhikr and the font that draws them; for a Quran dhikr, the
/// [PassagePart]s the card lays out (null for any other dhikr).
typedef DhikrWords = ({
  String text,
  String fontFamily,
  List<PassagePart>? passage,
});

/// The words to show for a dhikr: its own text (for a woman when it is said
/// for one, `duaAddresseeProvider`), or the passage it recites once the Quran
/// text has loaded, which is drawn in the Quran's own font.
final dhikrTextProvider = Provider.family<AsyncValue<DhikrWords>, Dhikr>((
  ref,
  dhikr,
) {
  final passage = dhikr.quran;
  if (passage == null) {
    final text = dhikr.hasFeminine
        ? dhikr.textFor(ref.watch(duaAddresseeProvider))
        : dhikr.text;
    return AsyncData((
      text: text,
      fontFamily: AppTokens.quranFontFamily,
      passage: null,
    ));
  }
  return ref
      .watch(quranTextProvider)
      .whenData(
        (text) => (
          text: composePassage(passage, text),
          fontFamily: appQuranFont(text),
          passage: passageParts(passage, text),
        ),
      );
});
