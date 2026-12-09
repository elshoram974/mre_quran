import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhkar/application/adhkar_providers.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/tools/application/tools_search_providers.dart';
import 'package:mre_quran/features/tools/application/tools_feature_search.dart';
import 'package:mre_quran/features/tools/domain/tools_feature.dart';
import 'package:mre_quran/features/tools/domain/tools_search.dart';
import 'package:mre_quran/features/tools/domain/tools_section.dart';

import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';

/// A section's content as the prayer guide would add it.
class _Guide implements ToolsSearchSource {
  @override
  ToolsSection get section => ToolsSection.prayer;

  @override
  Future<List<ToolsSearchHit>> search(
    String query, {
    required String languageCode,
  }) async => [
    if (query.contains('ال'))
      ToolsSearchHit(
        title: languageCode == 'ar' ? 'صلاة الفجر' : 'The Fajr prayer',
        target: const OpenLocation('/tools/prayer'),
      ),
  ];
}

ProviderContainer _container({bool withGuide = false}) {
  final container = ProviderContainer(
    overrides: [
      adhkarSourceProvider.overrideWithValue(
        FakeAdhkarSource(fixtureCatalogWithDuas()),
      ),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
      toolsSearchSourcesProvider.overrideWith(
        (ref) => [
          for (final section in AdhkarSection.values)
            AdhkarToolsSearchSource(
              section,
              () => ref.read(adhkarSearchIndexProvider.future),
            ),
          if (withGuide) _Guide(),
        ],
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<List<ToolsSearchGroup>> _search(
  ProviderContainer container,
  String text, {
  ToolsSection? section,
  String languageCode = 'ar',
}) => container.read(
  toolsSearchProvider((
    text: text,
    languageCode: languageCode,
    section: section,
  )).future,
);

void main() {
  group('the Listen feature is found by', () {
    for (final (query, language) in [
      ('استماع', 'ar'),
      ('الاستماع للقرآن', 'ar'),
      ('تلاوة', 'ar'),
      ('قارئ', 'ar'),
      ('قراءة', 'ar'),
      ('listen', 'en'),
      ('recitation', 'en'),
      ('reciter', 'en'),
      // Either language finds it, whatever the app's own.
      ('listen', 'ar'),
      ('تلاوة', 'en'),
    ]) {
      test('"$query" ($language)', () async {
        final hits = await const FeaturesToolsSearchSource().search(
          query,
          languageCode: language,
        );
        expect(
          hits.map((hit) => hit.target),
          contains(
            isA<OpenFeature>().having(
              (t) => t.feature,
              'feature',
              ToolsFeature.listen,
            ),
          ),
        );
      });
    }

    test('its title is in the language of the app', () async {
      final ar = await const FeaturesToolsSearchSource().search(
        'استماع',
        languageCode: 'ar',
      );
      final en = await const FeaturesToolsSearchSource().search(
        'listen',
        languageCode: 'en',
      );
      expect(ar.first.title, 'الاستماع للقرآن');
      expect(en.first.title, 'Listen to the Quran');
    });
  });

  test(
    'the adhkar and the duas are searched apart, each its own section',
    () async {
      final container = _container();
      final groups = await _search(container, 'ال');
      expect(groups.map((group) => group.section), [
        ToolsSection.adhkar,
        ToolsSection.duas,
      ]);
      expect(groups.first.hits.map((hit) => hit.title), [
        'أذكار الصباح',
        'أذكار المساء',
      ]);
      expect(groups.last.hits.single.title, 'دعاء الركوب');
    },
  );

  test('a section searches only its own content', () async {
    final container = _container();
    final duas = await _search(container, 'ال', section: ToolsSection.duas);
    expect(duas.single.section, ToolsSection.duas);
    expect(
      await _search(container, 'الصباح', section: ToolsSection.duas),
      isEmpty,
    );
  });

  test('a dhikr found by its words opens its list at that dhikr, its words '
      'shown as Arabic text', () async {
    final container = _container();
    final hit = (await _search(
      container,
      'ذكر 2',
      section: ToolsSection.duas,
    )).single.hits.single;
    expect(hit.arabicSnippet, isTrue);
    expect(hit.snippet, contains('ذكر 2'));
    final target = hit.target as OpenAdhkarList;
    expect(target.collectionId, 'ride');
    expect(target.focusOrder, 2);
  });

  test('titles follow the language asked for', () async {
    final container = _container();
    final groups = await _search(container, 'morning', languageCode: 'en');
    expect(groups.single.hits.single.title, 'Morning adhkar');
  });

  test('nothing typed finds nothing', () async {
    expect(await _search(_container(), '   '), isEmpty);
  });

  test('another section joins by adding its source, and comes in the tab\'s '
      'order of sections', () async {
    final container = _container(withGuide: true);
    final groups = await _search(container, 'ال');
    expect(groups.map((group) => group.section), [
      ToolsSection.prayer,
      ToolsSection.adhkar,
      ToolsSection.duas,
    ]);
    expect(groups.first.hits.single.title, 'صلاة الفجر');
    // Its own search asks it alone.
    final own = await _search(container, 'ال', section: ToolsSection.prayer);
    expect(own.single.section, ToolsSection.prayer);
  });
}
