import '../../ayah_video/application/ayah_video_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../app/router.dart';
import '../../../core/search/search_query.dart';
import '../../adhkar/application/adhkar_providers.dart';
import '../../adhkar/domain/adhkar_collection.dart';
import '../../adhkar/domain/adhkar_search.dart';
import '../../prayer_guide/application/prayer_guide_providers.dart';
import '../../prayer_guide/domain/prayer_guide_search.dart';
import '../domain/tools_search.dart';
import '../domain/tools_section.dart';
import 'tools_feature_search.dart';

/// What the searches of the Tools tab look through, one source per section.
///
/// A section adds its content by adding its [ToolsSearchSource] here; the
/// tab's search then finds it, labelled with its section, and the section's
/// own search can ask it alone.
final toolsSearchSourcesProvider = Provider<List<ToolsSearchSource>>((ref) {
  final features = ref.watch(featuresProvider);
  final videos = ref.watch(videoSupportedProvider).value ?? false;
  return [
    FeaturesToolsSearchSource(features, videos),
    if (features.has(AppFeature.prayerGuide))
      PrayerGuideToolsSearchSource(
        () => ref.read(prayerGuideSearchIndexProvider.future),
      ),
    for (final section in AdhkarSection.values)
      if (ToolsSection.of(section).allowedBy(features))
        AdhkarToolsSearchSource(
          section,
          () => ref.read(adhkarSearchIndexProvider.future),
        ),
  ];
});

/// The sections folded away on the tab's search: their results stay found
/// but hidden under their heading. Forgotten when the search closes.
final toolsSearchFoldedProvider =
    NotifierProvider.autoDispose<FoldedSections, Set<ToolsSection>>(
      FoldedSections.new,
    );

/// Folds and opens the sections of the tab's search.
class FoldedSections extends Notifier<Set<ToolsSection>> {
  @override
  Set<ToolsSection> build() => const {};

  /// Folds [section] if open, opens it if folded.
  void toggle(ToolsSection section) => state = state.contains(section)
      ? ({...state}..remove(section))
      : {...state, section};
}

/// What the search of the Tools tab looks for, per section searched (null
/// for the tab's own search): the text typed, once typing pauses.
final toolsSearchQueryProvider = NotifierProvider.autoDispose
    .family<SearchQuery, String, ToolsSection?>((_) => SearchQuery());

/// A search of the Tools tab: what was typed, the language of the titles, and
/// the one section to look in, or null for all of them.
typedef ToolsSearchQuery = ({
  String text,
  String languageCode,
  ToolsSection? section,
});

/// The results of [ToolsSearchQuery], grouped by the section they come from,
/// in the order the tab shows its sections. A section with no result is left
/// out; a query with nothing to look for has no groups.
final toolsSearchProvider = FutureProvider.autoDispose
    .family<List<ToolsSearchGroup>, ToolsSearchQuery>((ref, query) async {
      if (query.text.trim().isEmpty) return const [];
      final sources = [
        for (final source in ref.watch(toolsSearchSourcesProvider))
          if (query.section == null || source.section == query.section) source,
      ]..sort((a, b) => a.section.index - b.section.index);
      final results = await Future.wait([
        for (final source in sources)
          source.search(query.text, languageCode: query.languageCode),
      ]);
      return [
        for (var i = 0; i < sources.length; i++)
          if (results[i].isNotEmpty)
            ToolsSearchGroup(sources[i].section, results[i]),
      ];
    });

/// The lists of one section of the adhkar, searched by their names and by the
/// words of each dhikr (`AdhkarSearchIndex`).
class AdhkarToolsSearchSource implements ToolsSearchSource {
  /// Searches the lists of [adhkarSection] in the index [index] gives.
  AdhkarToolsSearchSource(this.adhkarSection, this.index);

  /// The section of the adhkar searched.
  final AdhkarSection adhkarSection;

  /// The search index, once built.
  final Future<AdhkarSearchIndex> Function() index;

  @override
  ToolsSection get section => ToolsSection.of(adhkarSection);

  @override
  Future<List<ToolsSearchHit>> search(
    String query, {
    required String languageCode,
  }) async {
    final hits = (await index()).search(query, section: adhkarSection);
    return [
      for (final hit in hits)
        switch (hit) {
          CollectionHit(:final collection) => ToolsSearchHit(
            title: collection.title(languageCode),
            target: OpenAdhkarList(collection.id),
          ),
          DhikrHit(:final collection, :final dhikr, :final snippet) =>
            ToolsSearchHit(
              title: collection.title(languageCode),
              snippet: snippet,
              arabicSnippet: true,
              target: OpenAdhkarList(collection.id, focusOrder: dhikr.order),
            ),
        },
    ];
  }
}

/// The topics of the prayer guide (`PrayerGuideSearch`): titles first, then
/// their text. The guide is Arabic, so each result's words are shown right to
/// left whatever the app's language; a result opens its topic.
class PrayerGuideToolsSearchSource implements ToolsSearchSource {
  /// Searches the guide in the index [index] gives.
  PrayerGuideToolsSearchSource(this.index);

  /// The guide's search index, once built.
  final Future<PrayerGuideSearch> Function() index;

  @override
  ToolsSection get section => ToolsSection.prayer;

  @override
  Future<List<ToolsSearchHit>> search(
    String query, {
    required String languageCode,
  }) async => [
    for (final hit in (await index()).search(query))
      ToolsSearchHit(
        title: hit.title,
        snippet: hit.snippet,
        arabicSnippet: true,
        target: OpenLocation(AppRoute.prayerGuideTopicPath(hit.topicId)),
      ),
  ];
}
