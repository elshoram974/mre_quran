import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer_guide/application/guide_reading.dart';
import 'package:mre_quran/features/prayer_guide/data/prayer_guide_source.dart';
import 'package:mre_quran/features/prayer_guide/domain/prayer_guide.dart';

void main() {
  final guide = PrayerGuideSource.decode(
    File(PrayerGuideSource.assetPath).readAsBytesSync(),
  );

  test('the topic the guide starts with exists and can be walked', () {
    final start = guide.topicById(prayerGuideStartTopicId);
    expect(start, isNotNull);
    expect(guideWalk(start!), isNotNull);
  });

  group('topicAfter', () {
    test('follows the reading order, across sections', () {
      final topics = guide.topics.toList();
      for (var i = 0; i + 1 < topics.length; i++) {
        expect(topicAfter(guide, topics[i].id)?.id, topics[i + 1].id);
      }
      final lastOfFirst = guide.sections.first.topics.last;
      expect(
        topicAfter(guide, lastOfFirst.id)?.id,
        guide.sections[1].topics.first.id,
      );
    });

    test('is null after the last topic and for an unknown id', () {
      expect(topicAfter(guide, guide.topics.last.id), isNull);
      expect(topicAfter(guide, 'no_such_topic'), isNull);
    });
  });

  group('guideWalk', () {
    GuideTopic topic(List<GuideBlock> blocks) => GuideTopic(
      id: 't',
      title: 't',
      summary: 's',
      blocks: blocks,
      evidence: const [],
    );

    test('takes the first long list of steps and the notes right after', () {
      final walk = guideWalk(
        topic(const [
          GuideParagraph('intro'),
          GuideSteps(['a', 'b']),
          GuideSteps(['1', '2', '3', '4']),
          GuideNote('n1'),
          GuideNote('n2'),
          GuideBullets(['x']),
          GuideNote('later'),
        ]),
      );
      expect(walk?.steps, ['1', '2', '3', '4']);
      expect(walk?.notes, ['n1', 'n2']);
    });

    test('is null when no list is long enough', () {
      expect(
        guideWalk(
          topic(const [
            GuideSteps(['a', 'b', 'c']),
            GuideNote('n'),
          ]),
        ),
        isNull,
      );
    });

    test('the prayer step by step keeps its note on shorter prayers', () {
      final walk = guideWalk(guide.topicById('steps')!)!;
      expect(walk.steps.length, greaterThanOrEqualTo(guideWalkMinSteps));
      expect(walk.notes, isNotEmpty);
    });
  });
}
