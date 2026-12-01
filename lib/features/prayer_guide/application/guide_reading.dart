import '../domain/prayer_guide.dart';

/// The topic the guide's page offers first, to someone who wants to learn
/// how to pray: the prayer step by step.
const String prayerGuideStartTopicId = 'steps';

/// Fewest numbered steps a list needs to be offered one step at a time.
/// Shorter lists read at a glance on the page.
const int guideWalkMinSteps = 4;

/// A topic's numbered steps, read one at a time, with the notes that follow
/// them in the topic (where the schools differ, or how a shorter prayer
/// ends), shown after the last step.
typedef GuideWalk = ({List<String> steps, List<String> notes});

/// The topic after [id] in the guide's reading order, across sections; null
/// for the last topic or an unknown id.
GuideTopic? topicAfter(PrayerGuide guide, String id) {
  final topics = guide.topics.toList();
  final at = topics.indexWhere((topic) => topic.id == id);
  if (at < 0 || at + 1 >= topics.length) return null;
  return topics[at + 1];
}

/// The first list of at least [guideWalkMinSteps] steps in [topic], with the
/// notes right after it; null when the topic has none.
GuideWalk? guideWalk(GuideTopic topic) {
  final blocks = topic.blocks;
  for (var i = 0; i < blocks.length; i++) {
    final block = blocks[i];
    if (block is! GuideSteps || block.items.length < guideWalkMinSteps) {
      continue;
    }
    final notes = <String>[
      for (final next in blocks.skip(i + 1).takeWhile((b) => b is GuideNote))
        (next as GuideNote).text,
    ];
    return (steps: block.items, notes: notes);
  }
  return null;
}
