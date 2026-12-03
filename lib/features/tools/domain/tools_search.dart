import 'package:meta/meta.dart';

import 'tools_feature.dart';
import 'tools_section.dart';

/// Where a search result of the Tools tab leads.
@immutable
sealed class ToolsSearchTarget {
  const ToolsSearchTarget();
}

/// A list of adhkar or duas, opened as steps.
final class OpenAdhkarList extends ToolsSearchTarget {
  /// Opens the list [collectionId], at the dhikr [focusOrder] when given.
  const OpenAdhkarList(this.collectionId, {this.focusOrder});

  /// The list's id.
  final String collectionId;

  /// The order of the dhikr that matched, or null for the list itself.
  final int? focusOrder;
}

/// A page of the app, such as a part of the prayer guide.
final class OpenLocation extends ToolsSearchTarget {
  /// Opens the route [location] over the Tools tab.
  const OpenLocation(this.location);

  /// A `go_router` location under the Tools tab, such as `/tools/prayer`.
  final String location;
}

/// One of the tab's features.
final class OpenFeature extends ToolsSearchTarget {
  /// Opens [feature].
  const OpenFeature(this.feature);

  /// The feature.
  final ToolsFeature feature;
}

/// One result of a search in the Tools tab.
@immutable
class ToolsSearchHit {
  /// Creates a result titled [title] that leads to [target].
  const ToolsSearchHit({
    required this.title,
    required this.target,
    this.snippet,
    this.arabicSnippet = false,
  });

  /// What the result is, in the app's language: a list's name, a part of the
  /// guide.
  final String title;

  /// The words around the match, as they are written, or null when the title
  /// is what matched.
  final String? snippet;

  /// Whether [snippet] is Arabic text of the adhkar, the duas, or the Quran,
  /// shown right to left in the Quran's font whatever the app's language.
  final bool arabicSnippet;

  /// What a tap opens.
  final ToolsSearchTarget target;
}

/// The content of one section of the Tools tab, as the tab's searches see it.
///
/// The tab's own search asks every source and labels each result with its
/// [section]; a section's search asks only its own.
abstract interface class ToolsSearchSource {
  /// The section the results come from.
  ToolsSection get section;

  /// The results for [query], best first, with titles in [languageCode]. A
  /// query with no letters or digits has none.
  Future<List<ToolsSearchHit>> search(
    String query, {
    required String languageCode,
  });
}

/// The results of one section.
@immutable
class ToolsSearchGroup {
  /// Creates the group of [hits] from [section].
  const ToolsSearchGroup(this.section, this.hits);

  /// Where the results come from.
  final ToolsSection section;

  /// The results, best first. Never empty.
  final List<ToolsSearchHit> hits;
}
