import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../diagnostics/app_logger.dart';
import 'count_sounds.dart';

/// The counting sounds on the phone, played by the app's own native code
/// (`CountSounds.kt`, and `CountSounds` in the iOS app): a `SoundPool` as
/// system sonification on Android, system sounds on iOS. Both start at once,
/// take no audio focus, so a recitation goes on, and stay quiet with the
/// phone on silent.
class PlatformCountSounds implements CountSoundsBackend {
  /// Creates the backend.
  const PlatformCountSounds();

  /// The channel the native code answers on.
  static const MethodChannel channel = MethodChannel(
    'net.mrecode.mre_quran/count_sounds',
  );

  @override
  Future<void> play(CountSound sound) async {
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    try {
      await channel.invokeMethod<void>('play', sound.name);
    } on MissingPluginException {
      // An engine without the app's screen, which nothing is counted on.
    } on PlatformException catch (error) {
      AppLogger.debug('Count sound failed: ${error.code}');
    }
  }
}
