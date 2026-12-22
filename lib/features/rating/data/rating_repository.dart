import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../domain/rating_state.dart';

/// Keeps [RatingState] on the device.
abstract interface class RatingRepository {
  /// The saved state; the default when none is saved or it cannot be read.
  Future<RatingState> load();

  /// Replaces the saved state.
  Future<void> save(RatingState state);
}

/// [RatingRepository] over `SharedPreferencesAsync`.
class LocalRatingRepository implements RatingRepository {
  /// Creates a repository over [preferences].
  LocalRatingRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const _key = 'rating.state';

  @override
  Future<RatingState> load() async {
    try {
      final raw = await _preferences.getString(_key);
      return raw == null
          ? const RatingState()
          : RatingState.fromJson(jsonDecode(raw));
    } on Object catch (error) {
      AppLogger.debug('Rating state unread: ${error.runtimeType}');
      return const RatingState();
    }
  }

  @override
  Future<void> save(RatingState state) async {
    try {
      await _preferences.setString(_key, jsonEncode(state.toJson()));
    } on Object catch (error) {
      AppLogger.debug('Rating state not kept: ${error.runtimeType}');
    }
  }
}
