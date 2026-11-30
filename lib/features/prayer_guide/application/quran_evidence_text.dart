import '../../adhkar/application/passage_text.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/domain/quran_text.dart';
import '../domain/prayer_guide.dart';

/// The words of [evidence], read from the verified Quran text: the ayahs
/// between ﴿ ﴾, each followed by its number as the Mushaf marks it. Nothing is
/// typed here.
String quranEvidenceWords(QuranEvidence evidence, QuranText text) {
  final ayahs = [
    for (var ayah = evidence.from; ayah <= evidence.to; ayah++)
      ayahWithMark(text, AyahRef(evidence.surah, ayah)),
  ];
  return '﴿${ayahs.join(' ')}﴾';
}

/// Where [evidence] is: "النساء ١٠٣" or "An-Nisa 103–104", the surah named in
/// [languageCode] and the numbers in [digits].
String quranEvidencePlace(
  QuranEvidence evidence,
  QuranText text,
  String languageCode,
  String Function(int) digits,
) {
  final name = text.metadata.surah(evidence.surah).nameIn(languageCode);
  final ayahs = evidence.to == evidence.from
      ? digits(evidence.from)
      : '${digits(evidence.from)}–${digits(evidence.to)}';
  return '$name $ayahs';
}
