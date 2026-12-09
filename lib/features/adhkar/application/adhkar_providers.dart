import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../quran_text/domain/quran_text.dart';
import '../../prayer/application/prayer_provider.dart';
import '../data/adhkar_progress_repository.dart';
import '../data/adhkar_source.dart';
import '../domain/adhkar_collection.dart';
import '../domain/adhkar_progress.dart';
import '../domain/adhkar_search.dart';
import '../domain/dhikr.dart';
import '../../../core/time/ticking_clock.dart';
import 'prayer_moment.dart';

/// Provides the bundled adhkar source. Tests override it.
final adhkarSourceProvider = Provider<AdhkarSource>((ref) => AdhkarSource());

/// Verified adhkar, loaded once and kept for the session.
final adhkarCatalogProvider = FutureProvider<AdhkarCatalog>(
  (ref) => ref.watch(adhkarSourceProvider).load(),
);

/// Provides the progress store.
final adhkarProgressRepositoryProvider = Provider<AdhkarProgressRepository>(
  (ref) => LocalAdhkarProgressRepository(SharedPreferencesAsync()),
);

/// What the person has said today.
final adhkarProgressProvider =
    AsyncNotifierProvider<AdhkarProgressNotifier, AdhkarProgress>(
      AdhkarProgressNotifier.new,
    );

/// Owns today's counts. A tap shows at once and is saved in the background; a
/// failed save restores the previous counts. A new local day starts from zero.
class AdhkarProgressNotifier extends AsyncNotifier<AdhkarProgress> {
  AdhkarProgressRepository get _repository =>
      ref.read(adhkarProgressRepositoryProvider);

  DateTime get _now => ref.read(clockProvider)();

  String get _today => AdhkarProgress.dayOf(_now);

  @override
  Future<AdhkarProgress> build() => _repository.load(_today);

  /// Counts one more repeat of [dhikr]. Returns whether it is now finished.
  Future<bool> increment(AdhkarCollection collection, Dhikr dhikr) async {
    final next = _current.increment(collection, dhikr, now: _now);
    await _apply(next);
    return next.isDone(collection, dhikr);
  }

  /// Takes back one repeat of [dhikr].
  Future<void> decrement(AdhkarCollection collection, Dhikr dhikr) =>
      _apply(_current.decrement(collection, dhikr, now: _now));

  /// Clears one dhikr without resetting the rest of the collection.
  Future<void> resetDhikr(AdhkarCollection collection, Dhikr dhikr) =>
      _apply(_current.resetDhikr(collection, dhikr));

  /// Marks every dhikr of [collection] as said in full for today, so the
  /// list counts as read: the progress bar, the suggestion and the home
  /// widget all follow at once.
  Future<void> finish(AdhkarCollection collection) =>
      _apply(_current.finish(collection, now: _now));

  /// Clears today's counts of [collection].
  Future<void> reset(AdhkarCollection collection) =>
      _apply(_current.reset(collection));

  /// Progress for now: counts left from an earlier day or from a prayer
  /// window that has passed are dropped.
  AdhkarProgress get _current {
    final saved = state.value;
    final base = saved != null && saved.day == _today
        ? saved
        : AdhkarProgress(day: _today);
    final catalog = ref.read(adhkarCatalogProvider).value;
    return catalog == null ? base : base.settle(catalog.collections, _now);
  }

  Future<void> _apply(AdhkarProgress next) async {
    final previous = state.value;
    state = AsyncData(next);
    try {
      await _repository.save(next);
    } on Object catch (error) {
      AppLogger.debug('Adhkar progress save failed: ${error.runtimeType}');
      if (previous != null) state = AsyncData(previous);
    }
  }
}

AdhkarProgress? _today(Ref ref) {
  final progress = ref.watch(adhkarProgressProvider).value;
  final now = ref.watch(tickingNowProvider);
  if (progress == null || progress.day != AdhkarProgress.dayOf(now)) {
    return null;
  }
  final catalog = ref.watch(adhkarCatalogProvider).value;
  return catalog == null ? progress : progress.settle(catalog.collections, now);
}

/// The prayer just prayed (`fajr` … `isha`), from the prayer times at the
/// person's place; null while there is no place. A list said after a prayer
/// leaves out the adhkar that belong to other prayers (`Dhikr.onlyAfter`).
final afterPrayerProvider = Provider<String?>((ref) {
  final day = ref.watch(prayerDayProvider);
  if (day == null) return null;
  return prayerJustPrayed(day, ref.watch(tickingNowProvider));
});

/// The list to offer first: by the prayer times at the person's place when
/// there is one, else by the hour (`AdhkarSuggestion`), moving on past the
/// lists already finished today. Null when the catalog is empty or every
/// timed list is finished.
final suggestedCollectionProvider = Provider<AdhkarCollection?>((ref) {
  final catalog = ref.watch(adhkarCatalogProvider).value;
  if (catalog == null) return null;
  final now = ref.watch(tickingNowProvider);
  final day = ref.watch(prayerDayProvider);
  final progress = _today(ref);
  final after = ref.watch(afterPrayerProvider);
  return catalog.suggestedOpen(
    now: now,
    fajr: day?.fajr,
    dhuhr: day?.dhuhr,
    isha: day?.isha,
    isDone: (collection) =>
        progress?.isComplete(collection, afterPrayer: after) ?? false,
  );
});

/// What the suggested-dhikr home widget shows: the list being said, else the
/// suggested one, with today's numbers; the same state the Tools tab shows.
@immutable
class AdhkarWidgetTarget {
  /// Creates the target.
  const AdhkarWidgetTarget({
    required this.collection,
    required this.resuming,
    required this.doneEntries,
    required this.totalEntries,
    required this.fraction,
  });

  /// Every list is finished for now: the widget shows a done state.
  const AdhkarWidgetTarget.allDone()
    : collection = null,
      resuming = false,
      doneEntries = 0,
      totalEntries = 0,
      fraction = 1;

  /// The list to show; null when everything is finished.
  final AdhkarCollection? collection;

  /// Whether it is a list begun and not finished, not a suggestion.
  final bool resuming;

  /// Entries finished in it.
  final int doneEntries;

  /// Entries it needs.
  final int totalEntries;

  /// Share of its repeats said, 0 to 1; 0 when it needs none.
  final double fraction;

  @override
  bool operator ==(Object other) =>
      other is AdhkarWidgetTarget &&
      other.collection == collection &&
      other.resuming == resuming &&
      other.doneEntries == doneEntries &&
      other.totalEntries == totalEntries &&
      other.fraction == fraction;

  @override
  int get hashCode =>
      Object.hash(collection, resuming, doneEntries, totalEntries, fraction);
}

/// The widget's list and numbers. Null while the adhkar are not loaded or the
/// catalog is empty.
final adhkarWidgetTargetProvider = Provider<AdhkarWidgetTarget?>((ref) {
  final catalog = ref.watch(adhkarCatalogProvider).value;
  if (catalog == null || catalog.collections.isEmpty) return null;
  final progress = _today(ref) ?? const AdhkarProgress(day: '');
  final after = ref.watch(afterPrayerProvider);
  final resuming =
      ref.watch(activeSessionProvider) ??
      progress.lastInProgress(catalog.collections, afterPrayer: after);
  final collection = resuming ?? ref.watch(suggestedCollectionProvider);
  if (collection == null) return const AdhkarWidgetTarget.allDone();
  final repeats = collection.requiredRepeats(afterPrayer: after);
  return AdhkarWidgetTarget(
    collection: collection,
    resuming: resuming != null,
    doneEntries: progress.doneEntries(collection, afterPrayer: after),
    totalEntries: collection.requiredEntries(afterPrayer: after).length,
    fraction: repeats == 0
        ? 0
        : (progress.doneRepeats(collection, afterPrayer: after) / repeats)
              .clamp(0.0, 1.0),
  );
});

/// Today's progress of one collection, so a card rebuilds only when its own
/// numbers change.
final collectionProgressProvider =
    Provider.family<
      ({int doneEntries, int totalEntries, double fraction, bool complete}),
      AdhkarCollection
    >((ref, collection) {
      final progress = _today(ref);
      final after = ref.watch(afterPrayerProvider);
      final total = collection.requiredRepeats(afterPrayer: after);
      return (
        doneEntries: progress?.doneEntries(collection, afterPrayer: after) ?? 0,
        totalEntries: collection.requiredEntries(afterPrayer: after).length,
        fraction: progress == null || total == 0
            ? 0.0
            : progress.doneRepeats(collection, afterPrayer: after) / total,
        complete: progress?.isComplete(collection, afterPrayer: after) ?? false,
      );
    });

/// Times one dhikr was said today, so its card rebuilds only on its own taps.
final dhikrCountProvider = Provider.family<int, (AdhkarCollection, Dhikr)>((
  ref,
  key,
) {
  return _today(ref)?.countOf(key.$1, key.$2) ?? 0;
});

/// The prayer list the person is in the middle of, if any: counted within its
/// window and not finished. The tab leads with it.
final activeSessionProvider = Provider<AdhkarCollection?>((ref) {
  final progress = _today(ref);
  final catalog = ref.watch(adhkarCatalogProvider).value;
  if (progress == null || catalog == null) return null;
  final now = ref.watch(tickingNowProvider);
  final after = ref.watch(afterPrayerProvider);
  for (final collection in catalog.collections) {
    if (progress.isSessionActive(collection, now) &&
        !progress.isComplete(collection, afterPrayer: after)) {
      return collection;
    }
  }
  return null;
});

/// The next unfinished collection of the same group after [collection], or
/// null when there is none.
final nextCollectionProvider =
    Provider.family<AdhkarCollection?, AdhkarCollection>((ref, collection) {
      final progress = _today(ref);
      final catalog = ref.watch(adhkarCatalogProvider).value;
      if (catalog == null) return null;
      final same = [
        for (final other in catalog.collections)
          if (other.group == collection.group) other,
      ];
      final after = ref.watch(afterPrayerProvider);
      final start = same.indexOf(collection);
      for (var step = 1; step < same.length; step++) {
        final other = same[(start + step) % same.length];
        if (progress == null ||
            !progress.isComplete(other, afterPrayer: after)) {
          return other;
        }
      }
      return null;
    });

/// Search over list names and the words of every dhikr. The words of Quran
/// dhikr join once the Quran text has loaded; until then they are left out.
final adhkarSearchIndexProvider = FutureProvider<AdhkarSearchIndex>((
  ref,
) async {
  final catalog = await ref.watch(adhkarCatalogProvider.future);
  QuranText? quran;
  try {
    quran = await ref.watch(quranTextProvider.future);
  } on Object catch (error) {
    AppLogger.debug('Search without Quran text: ${error.runtimeType}');
  }
  return AdhkarSearchIndex(
    catalog,
    quranWords: (dhikr) {
      final passage = dhikr.quran;
      if (quran == null || passage == null) return null;
      return [
        for (final span in passage.spans)
          for (var ayah = span.from; ayah <= span.to; ayah++)
            quran.clean(AyahRef(span.surah, ayah)),
      ].join(' ');
    },
  );
});
