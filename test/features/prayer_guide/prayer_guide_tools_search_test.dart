import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/prayer_guide/application/prayer_guide_providers.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/tools/application/tools_search_providers.dart';
import 'package:mre_quran/features/tools/domain/tools_search.dart';
import 'package:mre_quran/features/tools/domain/tools_section.dart';

import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/fake_prayer_guide_source.dart';
import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';

ProviderContainer _container() {
  final container = ProviderContainer(
    overrides: [
      prayerGuideSourceProvider.overrideWithValue(FakePrayerGuideSource()),
      adhkarSourceProvider.overrideWithValue(FakeAdhkarSource()),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<List<ToolsSearchGroup>> _search(
  ProviderContainer container,
  String text, {
  ToolsSection? section,
}) => container.read(
  toolsSearchProvider((text: text, languageCode: 'ar', section: section))
      .future,
);

void main() {
  test('the prayer section searches the guide and opens the topic', () async {
    final groups = await _search(
      _container(),
      'الوتر',
      section: ToolsSection.prayer,
    );
    final hits = groups.single.hits;
    expect(groups.single.section, ToolsSection.prayer);
    expect(hits.first.title, 'صلاة الوتر');
    expect(hits.first.arabicSnippet, isTrue);
    expect(
      (hits.first.target as OpenLocation).location,
      AppRoute.prayerGuideTopicPath('witr'),
    );
  });

  test(
    'the tab search lists the guide first, in the order of sections',
    () async {
      final groups = await _search(_container(), 'ال');
      expect(groups.first.section, ToolsSection.prayer);
    },
  );

  test(
    'prayerGuideSearchProvider returns the guide\'s hits for a query',
    () async {
      final container = _container();
      final hits = await container.read(
        prayerGuideSearchProvider('الجنازة').future,
      );
      expect(hits.first.topicId, 'janazah');
      expect(hits.first.sectionTitle, 'العيدان والجنازة');
      expect(
        await container.read(prayerGuideSearchProvider(' ').future),
        isEmpty,
      );
    },
  );
}
