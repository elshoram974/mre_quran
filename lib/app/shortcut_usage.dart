import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/diagnostics/app_logger.dart';

/// Keeps which shortcuts' pages were used, the last used first, on the device
/// only.
abstract interface class ShortcutUsageRepository {
  /// The names kept, the last used first.
  Future<List<String>> load();

  /// Replaces what is kept.
  Future<void> save(List<String> names);
}

/// SharedPreferences-backed [ShortcutUsageRepository]. The order is a
/// convenience: storage that fails loses it, never the app.
class LocalShortcutUsageRepository implements ShortcutUsageRepository {
  static const String _key = 'shortcuts.recent';

  // Made at the first use, so a failure to make it is caught with the rest.
  late final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  @override
  Future<List<String>> load() async {
    try {
      return await _preferences.getStringList(_key) ?? const <String>[];
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Shortcut order could not be read');
      return const <String>[];
    }
  }

  @override
  Future<void> save(List<String> names) async {
    try {
      await _preferences.setStringList(_key, names);
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Shortcut order could not be kept');
    }
  }
}

/// Where the shortcuts' order is kept. Tests override it.
final shortcutUsageRepositoryProvider = Provider<ShortcutUsageRepository>(
  (ref) => LocalShortcutUsageRepository(),
);
