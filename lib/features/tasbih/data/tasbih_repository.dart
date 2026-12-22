import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../domain/tasbih_state.dart';

/// Keeps the tasbih on the device, and only there.
abstract interface class TasbihRepository {
  /// The saved state; a first use when none is saved or it cannot be read.
  Future<TasbihState> load();

  /// Replaces the saved state.
  Future<void> save(TasbihState state);
}

/// [TasbihRepository] over `SharedPreferencesAsync`.
class LocalTasbihRepository implements TasbihRepository {
  /// Creates a repository over [preferences].
  LocalTasbihRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const _key = 'tasbih.state';

  @override
  Future<TasbihState> load() async {
    try {
      final raw = await _preferences.getString(_key);
      return raw == null
          ? const TasbihState()
          : TasbihState.fromJson(jsonDecode(raw));
    } on Object catch (error) {
      AppLogger.debug('Tasbih unread: ${error.runtimeType}');
      return const TasbihState();
    }
  }

  @override
  Future<void> save(TasbihState state) async {
    try {
      await _preferences.setString(_key, jsonEncode(state.toJson()));
    } on Object catch (error) {
      AppLogger.debug('Tasbih not kept: ${error.runtimeType}');
    }
  }
}
