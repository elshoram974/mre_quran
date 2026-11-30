import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer_guide/data/prayer_guide_source.dart';
import 'package:mre_quran/features/prayer_guide/domain/prayer_guide_search.dart';

void main() {
  final guide = PrayerGuideSource.decode(
    File(PrayerGuideSource.assetPath).readAsBytesSync(),
  );
  final search = PrayerGuideSearch(guide);

  test('a blank query finds nothing', () {
    expect(search.search(''), isEmpty);
    expect(search.search('   '), isEmpty);
  });

  test('titles come first', () {
    final hits = search.search('الوتر');
    expect(hits.first.topicId, 'witr');
    expect(hits.map((hit) => hit.topicId), contains('shaf'));
    expect(hits.first.sectionTitle, 'الوتر وقيام الليل');
  });

  test('words typed without hamza or ta marbuta still match', () {
    expect(search.search('صلاه الاستخاره').first.topicId, 'istikhara');
    expect(search.search('الجنازه').first.topicId, 'janazah');
  });

  test('a word inside a topic is found, with a snippet around it', () {
    final hits = search.search('التكبيرات الزوائد');
    expect(hits.map((hit) => hit.topicId), contains('eid'));
    final eid = hits.firstWhere((hit) => hit.topicId == 'eid');
    expect(eid.snippet, contains('الزوائد'));
    expect(eid.snippet, isNot(contains('\n')));
  });

  test('every word must appear', () {
    expect(search.search('الوتر الجنازة الضحى'), isEmpty);
  });

  test('only the guide is searched: every hit is one of its topics', () {
    final ids = {for (final topic in guide.topics) topic.id};
    for (final query in ['صلاة', 'سنة', 'ركعتان', 'الفجر']) {
      final hits = search.search(query);
      expect(hits, isNotEmpty, reason: query);
      for (final hit in hits) {
        expect(ids, contains(hit.topicId));
        expect(guide.topicById(hit.topicId)!.title, hit.title);
      }
    }
  });
}
