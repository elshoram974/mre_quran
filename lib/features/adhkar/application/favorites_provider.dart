import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../data/favorites_repository.dart';
import '../domain/adhkar_collection.dart';
import '../domain/adhkar_progress.dart';
import '../domain/dhikr.dart';
import 'adhkar_providers.dart';

/// Provides the favourites store.
final adhkarFavoritesRepositoryProvider = Provider<AdhkarFavoritesRepository>(
  (ref) => LocalAdhkarFavoritesRepository(SharedPreferencesAsync()),
);

/// What is starred, oldest first: a list by its id, and one dhikr by the key
/// its count is kept under (`AdhkarProgress.key`), which no list's id is.
final adhkarFavoritesProvider =
    AsyncNotifierProvider<AdhkarFavoritesNotifier, List<String>>(
      AdhkarFavoritesNotifier.new,
    );

/// Whether one list or dhikr is starred, so a star rebuilds only for its own.
final isAdhkarFavoriteProvider = Provider.family<bool, String>(
  (ref, id) => ref.watch(adhkarFavoritesProvider).value?.contains(id) ?? false,
);

/// The starred adhkar and duas, each with the list it is from, oldest first.
final favoriteDhikrsProvider =
    Provider<List<({AdhkarCollection collection, Dhikr dhikr})>>((ref) {
      final starred = ref.watch(adhkarFavoritesProvider).value ?? const [];
      final catalog = ref.watch(adhkarCatalogProvider).value;
      if (catalog == null || starred.isEmpty) return const [];
      final all = {
        for (final collection in catalog.collections)
          for (final dhikr in collection.entries)
            AdhkarProgress.key(collection, dhikr): (
              collection: collection,
              dhikr: dhikr,
            ),
      };
      return [for (final id in starred) ?all[id]];
    });

/// Owns the favourites. A change shows at once and is saved in the
/// background; a failed save restores the previous list.
class AdhkarFavoritesNotifier extends AsyncNotifier<List<String>> {
  AdhkarFavoritesRepository get _repository =>
      ref.read(adhkarFavoritesRepositoryProvider);

  @override
  Future<List<String>> build() => _repository.load();

  /// Stars [id], or removes the star if it is there.
  Future<void> toggle(String id) async {
    final current = state.value ?? const <String>[];
    final next = current.contains(id)
        ? [
            for (final item in current)
              if (item != id) item,
          ]
        : [...current, id];
    final previous = state.value;
    state = AsyncData(next);
    try {
      await _repository.save(next);
    } on Object catch (error) {
      AppLogger.debug('Favourites save failed: ${error.runtimeType}');
      if (previous != null) state = AsyncData(previous);
    }
  }
}
