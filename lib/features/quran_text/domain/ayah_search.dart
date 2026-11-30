import '../../../core/search/search_folding.dart';
import '../../quran_index/domain/quran_metadata.dart';
import 'quran_text.dart';

/// One ayah that matched a search.
class AyahMatch {
  /// Creates a match.
  const AyahMatch({required this.ref, required this.page});

  /// The matching ayah.
  final AyahRef ref;

  /// Mushaf page the ayah begins on.
  final int page;
}

/// Matches for a query, capped at the requested limit.
class AyahSearchResult {
  /// Creates a result.
  const AyahSearchResult({required this.matches, required this.total});

  /// No matches.
  static const AyahSearchResult empty = AyahSearchResult(matches: [], total: 0);

  /// The first matches, phrase matches before word matches.
  final List<AyahMatch> matches;

  /// How many ayahs matched in all.
  final int total;
}

/// Searches the Quran text without needing tashkeel.
///
/// The query and every ayah are folded with [foldForSearch] (diacritics,
/// letter forms, digits, and word breaks). Each ayah has up to three folded
/// keys: the plain spelling ("العالمين"), the Uthmani spelling, which writes
/// some alefs as dagger alefs ("العلمين"), and the King Fahd Complex's own
/// plain spelling. A query written any of these ways matches. Keys are built
/// once, off the main isolate, with [buildKeys].
///
/// A search reads every ayah, so run it off the main isolate too.
class AyahSearchIndex {
  /// Creates an index over [text] using keys made by [buildKeys].
  /// [plainKeys] is the optional third spelling.
  AyahSearchIndex({
    required this.text,
    required List<String> keys,
    required List<String> uthmaniKeys,
    List<String>? plainKeys,
  }) : _keys = _distinct(text.length, [keys, uthmaniKeys, ?plainKeys]);

  /// The text being searched.
  final QuranText text;

  /// One list of keys per spelling. A key that is the same as an earlier
  /// spelling's key of the same ayah is empty, so it is not read twice.
  final List<List<String>> _keys;

  static List<List<String>> _distinct(int length, List<List<String>> lists) {
    for (final list in lists) {
      if (list.length != length) {
        throw ArgumentError('Expected $length keys; got ${list.length}.');
      }
    }
    return [
      for (var spelling = 0; spelling < lists.length; spelling++)
        [
          for (var i = 0; i < length; i++)
            _seenBefore(lists, spelling, i) ? '' : lists[spelling][i],
        ],
    ];
  }

  static bool _seenBefore(List<List<String>> lists, int spelling, int i) {
    for (var earlier = 0; earlier < spelling; earlier++) {
      if (lists[earlier][i] == lists[spelling][i]) return true;
    }
    return false;
  }

  /// Folded search keys for [lines] of Quran text: single-spaced, with a
  /// space at either end, so a whole word is found as " word " without
  /// building a string for each ayah.
  static List<String> buildKeys(List<String> lines) => [
    for (final line in lines) ' ${foldForSearch(line)} ',
  ];

  /// Finds ayahs containing [query], best matches first:
  ///
  /// 1. the words together, in order, as whole words;
  /// 2. the words together as part of longer words ("من" inside "المؤمنين");
  /// 3. every word somewhere in the ayah.
  ///
  /// Each group keeps Quran order.
  AyahSearchResult search(String query, {int limit = 100}) {
    final phrase = foldForSearch(query);
    if (phrase.isEmpty || limit <= 0) return AyahSearchResult.empty;
    final words = phrase.split(' ');
    // Most verses miss the longest word. Reject them before testing the
    // complete phrase or checking the other words in each spelling.
    final longest = words.reduce((a, b) => a.length >= b.length ? a : b);
    final remaining = words.where((word) => word != longest).toList();
    final singleWord = words.length == 1;
    final wholePhrase = ' $phrase ';

    final whole = <int>[];
    final partial = <int>[];
    final loose = <int>[];
    for (var i = 0; i < text.length; i++) {
      var best = _Rank.none;
      for (final keys in _keys) {
        final key = keys[i];
        if (!key.contains(longest)) continue;
        if (singleWord || key.contains(phrase)) {
          // Only check word boundaries on verses that contain the phrase.
          if (key.contains(wholePhrase)) {
            best = _Rank.whole;
            break;
          }
          best = _Rank.partial;
        } else if (best == _Rank.none && remaining.every(key.contains)) {
          best = _Rank.loose;
        }
      }
      switch (best) {
        case _Rank.whole:
          whole.add(i);
        case _Rank.partial:
          partial.add(i);
        case _Rank.loose:
          loose.add(i);
        case _Rank.none:
      }
    }
    return AyahSearchResult(
      total: whole.length + partial.length + loose.length,
      matches: [
        for (final index in [...whole, ...partial, ...loose].take(limit))
          _match(index),
      ],
    );
  }

  AyahMatch _match(int index) {
    final ref = text.refAt(index);
    return AyahMatch(ref: ref, page: text.metadata.pageOf(ref.surah, ref.ayah));
  }
}

/// How well an ayah fits a query.
enum _Rank { whole, partial, loose, none }
