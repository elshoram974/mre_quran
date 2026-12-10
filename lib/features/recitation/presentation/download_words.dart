import '../../quran_index/domain/quran_metadata.dart';
import '../domain/audio_download.dart';
import '../domain/playlist.dart';
import 'playlist_words.dart';

/// The ayahs of juz [number] (1 to 30), in Hafs numbering.
AyahSpan juzSpan(QuranMetadata metadata, int number) {
  final juz = metadata.juzs[number - 1];
  final from = AyahRef(juz.surah, juz.ayah);
  if (number >= metadata.juzs.length) return (from: from, to: _last(metadata));
  final next = metadata.juzs[number];
  final to = next.ayah > 1
      ? AyahRef(next.surah, next.ayah - 1)
      : AyahRef(next.surah - 1, metadata.surahs[next.surah - 2].ayahCount);
  return (from: from, to: to);
}

/// The whole Quran.
AyahSpan wholeSpan(QuranMetadata metadata) =>
    (from: const AyahRef(1, 1), to: _last(metadata));

AyahRef _last(QuranMetadata metadata) =>
    AyahRef(metadata.surahs.length, metadata.surahs.last.ayahCount);

/// What a run is called: the whole Mushaf, a juz, or as a playlist passage is.
String downloadName(PlaylistWords words, AyahSpan span) {
  final metadata = words.metadata;
  if (metadata != null) {
    if (span == wholeSpan(metadata)) return words.l10n.dlWhole;
    for (var n = 1; n <= metadata.juzs.length; n++) {
      if (span == juzSpan(metadata, n)) {
        return words.l10n.dlJuz(words.digits(n));
      }
    }
  }
  return words.range(PlaylistEntry(id: '', from: span.from, to: span.to));
}
