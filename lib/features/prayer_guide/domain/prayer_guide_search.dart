import 'package:meta/meta.dart';

import '../../../core/search/search_folding.dart';
import 'prayer_guide.dart';

/// A topic of the prayer guide that matches a search.
@immutable
class PrayerGuideHit {
  /// Creates the hit.
  const PrayerGuideHit({
    required this.topicId,
    required this.title,
    required this.sectionTitle,
    required this.snippet,
  });

  /// The topic's id; its page is `AppRoute.prayerGuideTopicPath(topicId)`.
  final String topicId;

  /// The topic's title.
  final String title;

  /// The title of its section.
  final String sectionTitle;

  /// About 120 characters of its text around the first word that matched,
  /// or its summary when the title matched.
  final String snippet;

  @override
  bool operator ==(Object other) =>
      other is PrayerGuideHit &&
      other.topicId == topicId &&
      other.snippet == snippet;

  @override
  int get hashCode => Object.hash(topicId, snippet);
}

/// Search over the guide's topics only: titles first, then their text.
///
/// Matching uses [foldForSearch], so words typed without tashkeel, or with
/// another form of alef or ya, still match. Every word typed must appear.
class PrayerGuideSearch {
  /// Builds the index of [guide].
  PrayerGuideSearch(PrayerGuide guide)
    : _entries = [
        for (final section in guide.sections)
          for (final topic in section.topics)
            _Entry(
              section,
              topic,
              title: foldForSearch(topic.title),
              body: FoldedText.of(topic.plainText),
              source: topic.plainText,
            ),
      ];

  final List<_Entry> _entries;

  /// Topics matching [query], best first; empty for a blank query.
  List<PrayerGuideHit> search(String query) {
    final tokens = foldForSearch(query).split(' ')
      ..removeWhere((token) => token.isEmpty);
    if (tokens.isEmpty) return const [];
    final phrase = tokens.join(' ');
    final ranked = <(int, int, PrayerGuideHit)>[];
    for (var i = 0; i < _entries.length; i++) {
      final entry = _entries[i];
      final int rank;
      final String snippet;
      if (tokens.every(entry.title.contains)) {
        rank = entry.title.startsWith(phrase) ? 0 : 1;
        snippet = entry.topic.summary;
      } else if (tokens.every(entry.body.text.contains)) {
        final at = entry.body.text.indexOf(phrase);
        rank = at >= 0 ? 2 : 3;
        snippet = _snippet(
          entry,
          at >= 0 ? at : entry.body.text.indexOf(tokens.first),
        );
      } else {
        continue;
      }
      ranked.add((
        rank,
        i,
        PrayerGuideHit(
          topicId: entry.topic.id,
          title: entry.topic.title,
          sectionTitle: entry.section.title,
          snippet: snippet,
        ),
      ));
    }
    ranked.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return [for (final (_, _, hit) in ranked) hit];
  }

  /// About 120 characters of the original text around folded position [at],
  /// cut at spaces, on one line.
  static String _snippet(_Entry entry, int at) {
    final source = entry.source;
    final origin = entry.body.origin;
    var from = at <= 24 ? 0 : origin[at - 24];
    while (from > 0 && source[from] != ' ' && source[from] != '\n') {
      from--;
    }
    var to = (from + 120).clamp(0, source.length);
    while (to < source.length && source[to] != ' ' && source[to] != '\n') {
      to++;
    }
    final words = source.substring(from, to).replaceAll('\n', ' ').trim();
    return '${from > 0 ? '… ' : ''}$words${to < source.length ? ' …' : ''}';
  }
}

class _Entry {
  const _Entry(
    this.section,
    this.topic, {
    required this.title,
    required this.body,
    required this.source,
  });

  final GuideSection section;
  final GuideTopic topic;
  final String title;
  final FoldedText body;
  final String source;
}
