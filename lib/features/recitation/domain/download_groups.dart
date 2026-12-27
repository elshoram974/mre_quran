import '../../quran_index/domain/quran_metadata.dart';
import 'audio_download.dart';

/// What a download is of, for the person to find it by (D-268).
enum DownloadKind {
  /// One surah or more, whole.
  surahs,

  /// A juz, or the whole Mushaf.
  juz,

  /// Some ayahs of a surah, or a passage across two.
  ayahs,
}

/// What [span] is of.
DownloadKind downloadKind(QuranMetadata metadata, AyahSpan span) {
  if (span == wholeSpan(metadata)) return DownloadKind.juz;
  for (var n = 1; n <= metadata.juzs.length; n++) {
    if (span == juzSpan(metadata, n)) return DownloadKind.juz;
  }
  return span.from.ayah == 1 &&
          span.to.ayah == metadata.surahs[span.to.surah - 1].ayahCount
      ? DownloadKind.surahs
      : DownloadKind.ayahs;
}

/// [items] under each key [keysOf] gives them, the groups in the order they
/// are first met and what is in each in the order of the Mushaf.
Map<K, List<T>> groupInMushafOrder<K, T>(
  Iterable<T> items, {
  required Iterable<K> Function(T item) keysOf,
  required AyahRef Function(T item) at,
}) {
  final groups = <K, List<T>>{};
  for (final item in items) {
    for (final key in keysOf(item)) {
      (groups[key] ??= []).add(item);
    }
  }
  for (final group in groups.values) {
    group.sort((a, b) => at(a).compareTo(at(b)));
  }
  return groups;
}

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
