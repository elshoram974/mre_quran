import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_logger.dart';

/// Keeps the backgrounds the person marked. Tests override it.
final favouriteBackgroundsStoreProvider = Provider<FavouriteBackgroundsStore>(
  (ref) => FavouriteBackgroundsStore(),
);

/// Reads and writes the ids of the marked backgrounds on the phone.
class FavouriteBackgroundsStore {
  static const String _key = 'video.favouriteBackgrounds';

  /// The ids, in the order they were marked; none when they cannot be read.
  Future<List<String>> load() async {
    try {
      return await SharedPreferencesAsync().getStringList(_key) ?? const [];
    } on Object catch (error) {
      AppLogger.debug('Favourite backgrounds unread: ${error.runtimeType}');
      return const [];
    }
  }

  /// Keeps [ids].
  Future<void> save(List<String> ids) async {
    try {
      await SharedPreferencesAsync().setStringList(_key, ids);
    } on Object catch (error) {
      AppLogger.debug('Favourite backgrounds unkept: ${error.runtimeType}');
    }
  }
}

/// The ids of the backgrounds the person marked, to find them first.
final favouriteBackgroundsProvider =
    AsyncNotifierProvider<FavouriteBackgrounds, List<String>>(
      FavouriteBackgrounds.new,
    );

/// Holds [favouriteBackgroundsProvider].
class FavouriteBackgrounds extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() =>
      ref.watch(favouriteBackgroundsStoreProvider).load();

  /// Marks the background with id [id], or takes its mark off.
  Future<void> toggle(String id) async {
    final before = await future;
    final now = before.contains(id)
        ? [
            for (final other in before)
              if (other != id) other,
          ]
        : [...before, id];
    state = AsyncData(now);
    await ref.read(favouriteBackgroundsStoreProvider).save(now);
  }
}
