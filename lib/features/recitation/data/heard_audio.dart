import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/diagnostics/app_logger.dart';

/// What the player keeps of the recordings it streams: the parts that were
/// heard, wherever listening began (D-253). The player reads them from the
/// phone the next time, and asks the network only for the rest.
abstract final class HeardAudio {
  /// The most that is kept. Past it, the recording heard longest ago goes.
  static const int maxBytes = 1024 * 1024 * 1024;

  static Future<void>? _opened;

  /// Turns it on, once. What is loaded before this is not kept.
  static Future<void> open() => _opened ??= _try(
    'open',
    () => StreamAudioCache.configure(maxBytes: maxBytes),
  );

  /// Forgets all of it but what is playing.
  static Future<void> clear() => _try('clear', StreamAudioCache.clear);

  /// Runs [action]. Without the cache the recitation still plays, so a failure
  /// is only noted.
  static Future<void> _try(String what, Future<void> Function() action) async {
    try {
      await action();
    } on MissingPluginException {
      // Nothing is kept on this platform.
    } on PlatformException catch (e) {
      AppLogger.debug('Recitation: heard audio, $what failed (${e.code})');
    }
  }
}
