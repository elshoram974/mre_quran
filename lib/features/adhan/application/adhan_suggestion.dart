import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores when the adhan suggestion was last shown, on this device only.
abstract interface class AdhanSuggestionStore {
  Future<DateTime?> lastShown();
  Future<void> markShown(DateTime when);

  /// Whether this is the first time the app is opened, noting that it was.
  /// The first opening has sheets of its own, so the suggestion waits.
  Future<bool> takeFirstOpening();
}

class _LocalAdhanSuggestionStore implements AdhanSuggestionStore {
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  static const _key = 'adhan.suggestion.lastShown';
  static const _openedKey = 'adhan.suggestion.opened';

  @override
  Future<bool> takeFirstOpening() async {
    if (await _preferences.getBool(_openedKey) ?? false) return false;
    await _preferences.setBool(_openedKey, true);
    return true;
  }

  @override
  Future<DateTime?> lastShown() async {
    final millis = await _preferences.getInt(_key);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  @override
  Future<void> markShown(DateTime when) =>
      _preferences.setInt(_key, when.millisecondsSinceEpoch);
}

/// Provides the local suggestion history.
final adhanSuggestionStoreProvider = Provider<AdhanSuggestionStore>(
  (ref) => _LocalAdhanSuggestionStore(),
);

/// Whether a suggestion is useful and its quiet period has elapsed.
bool shouldSuggestAdhan({
  required bool alertsEnabled,
  required bool adhanEnabled,
  required DateTime now,
  required DateTime? lastShown,
}) {
  if (alertsEnabled && adhanEnabled) return false;
  return lastShown == null ||
      now.difference(lastShown).abs() >= const Duration(days: 7);
}
