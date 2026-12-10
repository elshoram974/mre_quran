import 'package:shared_preferences/shared_preferences.dart';

import '../diagnostics/app_logger.dart';
import 'app_feature.dart';

/// Keeps the last restriction Remote Config sent, so the app obeys it from
/// its first moment, and in the background re-plan, which has no Firebase.
class FeatureStore {
  /// Creates the store.
  const FeatureStore();

  static const _key = 'features.enabled';

  /// The restriction kept; everything on when none is, or it cannot be read.
  Future<Features> load() async {
    try {
      final names = await SharedPreferencesAsync().getStringList(_key);
      return names == null ? Features.all : Features.of(names);
    } on Object catch (error) {
      AppLogger.debug('Features unread: ${error.runtimeType}');
      return Features.all;
    }
  }

  /// Keeps [features].
  Future<void> save(Features features) async {
    try {
      final preferences = SharedPreferencesAsync();
      final listed = features.listed;
      listed == null
          ? await preferences.remove(_key)
          : await preferences.setStringList(_key, [
              for (final feature in listed) feature.id,
            ]);
    } on Object catch (error) {
      AppLogger.debug('Features not kept: ${error.runtimeType}');
    }
  }
}
