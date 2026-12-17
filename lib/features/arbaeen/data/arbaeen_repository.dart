import 'package:shared_preferences/shared_preferences.dart';

import '../domain/arbaeen.dart';

/// Stores what the person did in the book, on the device only.
abstract interface class ArbaeenRepository {
  /// Returns the saved progress, or none.
  Future<ArbaeenProgress> load();

  /// Replaces the saved progress.
  Future<void> save(ArbaeenProgress progress);
}

/// SharedPreferences-backed [ArbaeenRepository].
class LocalArbaeenRepository implements ArbaeenRepository {
  /// Creates a repository over [preferences].
  LocalArbaeenRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const String _memorisedKey = 'arbaeen.memorised';
  static const String _lastKey = 'arbaeen.last';

  @override
  Future<ArbaeenProgress> load() async {
    try {
      final memorised = await _preferences.getStringList(_memorisedKey);
      final last = await _preferences.getInt(_lastKey);
      return ArbaeenProgress(
        memorised: <int>{
          for (final value in memorised ?? const <String>[])
            if (int.tryParse(value) case final int number
                when number >= 1 && number <= ArbaeenBook.count)
              number,
        },
        last: last != null && last >= 1 && last <= ArbaeenBook.count
            ? last
            : null,
      );
    } on Object {
      // A key holding another type than expected must not close the book.
      return const ArbaeenProgress();
    }
  }

  @override
  Future<void> save(ArbaeenProgress progress) async {
    await _preferences.setStringList(_memorisedKey, <String>[
      for (final number in progress.memorised) '$number',
    ]);
    if (progress.last case final last?) {
      await _preferences.setInt(_lastKey, last);
    }
  }
}
