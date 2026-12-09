import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/last_played_repository.dart';
import '../domain/last_played.dart';

/// The saved record of what was played last. Tests override it.
final lastPlayedRepositoryProvider = Provider<LastPlayedRepository>(
  (ref) => LocalLastPlayedRepository(SharedPreferencesAsync()),
);

/// The longest the controller goes between two saves of the place while
/// something plays.
const Duration lastPlayedSaveEvery = Duration(seconds: 5);

/// The clock the saving is paced by. Tests override it.
final lastPlayedClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// What was played last, or null when nothing was; loaded once, then kept in
/// step with what the controller saves.
final lastPlayedProvider =
    AsyncNotifierProvider<LastPlayedNotifier, LastPlayed?>(
      LastPlayedNotifier.new,
    );

/// Holds the [LastPlayed] record and keeps it on the device.
class LastPlayedNotifier extends AsyncNotifier<LastPlayed?> {
  @override
  Future<LastPlayed?> build() => ref.read(lastPlayedRepositoryProvider).load();

  /// Remembers [value], unless it is what is already held.
  Future<void> save(LastPlayed value) async {
    // Loaded first, so the load does not land over what is saved here.
    final held = await future;
    if (held == value) return;
    state = AsyncData(value);
    await ref.read(lastPlayedRepositoryProvider).save(value);
  }
}
