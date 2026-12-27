import '../domain/audio_download.dart';
import '../domain/download_groups.dart';
import '../domain/playlist.dart';
import 'playlist_words.dart';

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
