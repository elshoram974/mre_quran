import '../../../core/search/search_folding.dart';
import 'quran_metadata.dart';

/// Matches index entries against a query using search keys computed once.
///
/// Folding every name on every keystroke allocates heavily; building the keys
/// up front keeps typing smooth.
class IndexSearcher {
  /// Precomputes the search keys for [metadata].
  IndexSearcher(this.metadata)
    : _surahKeys = [
        for (final surah in metadata.surahs)
          [
            foldForSearch(surah.arabicName),
            foldForSearch(surah.transliteration),
            foldForSearch(surah.englishName),
          ],
      ];

  /// The data being searched.
  final QuranMetadata metadata;

  final List<List<String>> _surahKeys;

  /// Names of each surah as folded keys, plus the Arabic name without the
  /// leading "ال", for exact matching.
  late final List<Set<String>> _exactKeys = [
    for (final keys in _surahKeys)
      {
        ...keys,
        if (keys.first.startsWith('ال') && keys.first.length > 2)
          keys.first.substring(2),
      },
  ];

  /// The surah named exactly [name] (Arabic with or without "ال", transliteration,
  /// or English), or null when no surah, or more than one, fits.
  Surah? resolveSurah(String name) {
    final key = foldForSearch(name);
    if (key.isEmpty) return null;
    final exact = [
      for (var i = 0; i < _exactKeys.length; i++)
        if (_exactKeys[i].contains(key)) metadata.surahs[i],
    ];
    if (exact.length == 1) return exact.single;
    if (exact.length > 1) return null;
    final partial = surahs(key);
    return partial.length == 1 ? partial.single : null;
  }

  /// Surahs matching [query] by Arabic name, transliteration, English name, or
  /// number. An empty query returns every surah.
  List<Surah> surahs(String query) {
    final key = foldForSearch(query);
    if (key.isEmpty) return metadata.surahs;
    return [
      for (var i = 0; i < metadata.surahs.length; i++)
        if ('${metadata.surahs[i].number}' == key ||
            _surahKeys[i].any((name) => name.contains(key)))
          metadata.surahs[i],
    ];
  }

  /// Juz matching [query] by number, or by the name of the surah it starts in.
  List<Juz> juzs(String query) {
    final key = foldForSearch(query);
    if (key.isEmpty) return metadata.juzs;
    return [
      for (final juz in metadata.juzs)
        if ('${juz.number}' == key ||
            _surahKeys[juz.surah - 1].take(2).any((name) => name.contains(key)))
          juz,
    ];
  }

  /// Sajdas matching [query] by number, or by the name of the surah they are
  /// in.
  List<Sajda> sajdas(String query) {
    final key = foldForSearch(query);
    if (key.isEmpty) return metadata.sajdas;
    return [
      for (final sajda in metadata.sajdas)
        if ('${sajda.number}' == key ||
            _surahKeys[sajda.surah - 1]
                .take(2)
                .any((name) => name.contains(key)))
          sajda,
    ];
  }

  /// Hizb matching [query] by number, or by the name of the surah it starts
  /// in.
  List<Hizb> hizbs(String query) {
    final key = foldForSearch(query);
    if (key.isEmpty) return metadata.hizbs;
    return [
      for (final hizb in metadata.hizbs)
        if ('${hizb.number}' == key ||
            _surahKeys[hizb.surah - 1]
                .take(2)
                .any((name) => name.contains(key)))
          hizb,
    ];
  }
}
