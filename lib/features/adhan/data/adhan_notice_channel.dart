import 'package:flutter/services.dart';

import '../../../core/diagnostics/app_logger.dart';

/// Where iOS tells the app that the adhan's notification (its payload is
/// `ReminderPayload.adhanNotice`) has arrived while the app is open.
///
/// iOS asks before it shows the notification, and wants an answer within a
/// moment: whether the app will play the whole adhan itself. If it will, the
/// notification shows its banner without its 30-second sound, so the two do
/// not play over each other; if not, it shows as it was planned. Other
/// platforms never call it.
abstract interface class AdhanNoticeChannel {
  /// Answers every arrival with [onArrived] (given the notification's
  /// payload, true when the app plays the adhan), or with nothing when null.
  void listen(Future<bool> Function(String payload)? onArrived);
}

/// [AdhanNoticeChannel] over a method channel (`AppDelegate.swift`).
class PlatformAdhanNoticeChannel implements AdhanNoticeChannel {
  /// Creates the channel.
  const PlatformAdhanNoticeChannel();

  static const _channel = MethodChannel('net.mrecode.mre_quran/adhan_ios');

  @override
  void listen(Future<bool> Function(String payload)? onArrived) {
    if (onArrived == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'arrived' || call.arguments is! String) return false;
      try {
        return await onArrived(call.arguments! as String);
      } on Object catch (error) {
        // The notification then rings as planned.
        AppLogger.debug('Adhan notice failed: ${error.runtimeType}');
        return false;
      }
    });
  }
}
