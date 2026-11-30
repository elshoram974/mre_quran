import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'prayer_guide_compare_page.dart';
import 'prayer_guide_topic_page.dart';

/// How the prayer guide's pages are reached.
///
/// Its pages are child routes of the route that shows `PrayerGuidePage`
/// ([prayerGuideRoutes]) and are opened by name, so they do not depend on
/// where that route sits.
abstract final class PrayerGuideRoute {
  /// Name of a topic's page; its path parameter is `id`.
  static const String topicName = 'prayer-guide-topic';

  /// Name of the comparison table's page.
  static const String compareName = 'prayer-guide-compare';

  /// Opens the topic with [id] over the current page.
  static void openTopic(BuildContext context, String id) =>
      context.pushNamed(topicName, pathParameters: {'id': id});

  /// Opens the table of the five prayers.
  static void openComparison(BuildContext context) =>
      context.pushNamed(compareName);
}

/// Builds a page around a screen, the router's own transition.
typedef PrayerGuidePageBuilder = Page<void> Function(
  BuildContext context,
  GoRouterState state,
  Widget child,
);

/// The guide's pages, to nest under the route of `PrayerGuidePage`:
///
/// ```dart
/// GoRoute(
///   path: …,
///   pageBuilder: (context, state) =>
///       _page(context, state, const PrayerGuidePage()),
///   routes: prayerGuideRoutes(page: _page),
/// )
/// ```
List<RouteBase> prayerGuideRoutes({required PrayerGuidePageBuilder page}) => [
  GoRoute(
    name: PrayerGuideRoute.topicName,
    path: 'topic/:id',
    pageBuilder: (context, state) => page(
      context,
      state,
      PrayerGuideTopicPage(topicId: state.pathParameters['id']!),
    ),
  ),
  GoRoute(
    name: PrayerGuideRoute.compareName,
    path: 'compare',
    pageBuilder: (context, state) =>
        page(context, state, const PrayerGuideComparePage()),
  ),
];
