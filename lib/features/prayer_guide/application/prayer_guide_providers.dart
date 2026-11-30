import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/prayer_guide_source.dart';
import '../domain/prayer_guide.dart';
import '../domain/prayer_guide_search.dart';

/// Provides the bundled guide's source. Tests override it.
final prayerGuideSourceProvider = Provider<PrayerGuideSource>(
  (ref) => PrayerGuideSource(),
);

/// The verified guide, read the first time it is asked for and kept.
final prayerGuideProvider = FutureProvider<PrayerGuide>(
  (ref) => ref.watch(prayerGuideSourceProvider).load(),
);

/// The guide's search index, built once the guide has loaded.
final prayerGuideSearchIndexProvider = FutureProvider<PrayerGuideSearch>(
  (ref) async => PrayerGuideSearch(await ref.watch(prayerGuideProvider.future)),
);

/// Topics of the prayer guide matching [query], best first: titles, then
/// text. Empty for a blank query. Each hit carries the topic's id, its
/// title, its section's title, and a snippet; open it with
/// `PrayerGuideRoute.openTopic(context, hit.topicId)`.
///
/// For other searches (the tools hub) that list the guide as one source.
final prayerGuideSearchProvider = FutureProvider.autoDispose
    .family<List<PrayerGuideHit>, String>((ref, query) async {
      final index = await ref.watch(prayerGuideSearchIndexProvider.future);
      return index.search(query);
    });
