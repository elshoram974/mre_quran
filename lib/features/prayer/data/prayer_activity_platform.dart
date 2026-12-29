import 'package:flutter/services.dart';

import '../../../core/diagnostics/app_logger.dart';

/// Whether this phone can show a count down as a Live Activity.
enum PrayerActivitySupport {
  /// It cannot: not an iPhone, or one before iOS 26.
  unsupported,

  /// It can, but Live Activities are off for the app in the phone's settings.
  disabled,

  /// It can.
  enabled,
}

/// One count down as the iPhone shows it: [title] and [line] beside the time
/// left until [turn], then [afterTitle] and [afterLine], with the time left
/// until [end] when that is later.
class PrayerActivity {
  /// Creates the count down.
  const PrayerActivity({
    required this.key,
    required this.start,
    required this.turn,
    required this.end,
    required this.title,
    required this.line,
    required this.afterTitle,
    this.afterLine = '',
  });

  /// Names it: a prayer on its day.
  final String key;

  /// When it appears.
  final DateTime start;

  /// When what it counts first ends.
  final DateTime turn;

  /// When there is nothing left to count.
  final DateTime end;

  /// What it says first.
  final String title;

  /// The line under [title].
  final String line;

  /// What it says once [turn] has passed.
  final String afterTitle;

  /// The line under [afterTitle].
  final String afterLine;

  /// The form the platform reads.
  Map<String, Object> toMap() => {
    'key': key,
    'start': start.millisecondsSinceEpoch,
    'turn': turn.millisecondsSinceEpoch,
    'end': end.millisecondsSinceEpoch,
    'title': title,
    'line': line,
    'afterTitle': afterTitle,
    'afterLine': afterLine,
  };
}

/// The count downs iOS shows as Live Activities. It keeps the list it is
/// given and asks the system for each while the app is on screen, so one
/// comes only if the app was opened before its time.
abstract interface class PrayerActivityPlatform {
  /// What this phone can do.
  Future<PrayerActivitySupport> support();

  /// Replaces every count down with [activities].
  Future<void> plan(
    List<PrayerActivity> activities, {
    required bool rtl,
    required bool arabicDigits,
  });
}

/// The iOS implementation, over a method channel.
class ChannelPrayerActivityPlatform implements PrayerActivityPlatform {
  /// Creates the platform.
  const ChannelPrayerActivityPlatform();

  static const _channel = MethodChannel(
    'net.mrecode.mre_quran/prayer_activity',
  );

  @override
  Future<PrayerActivitySupport> support() async {
    try {
      final answer = await _channel.invokeMethod<String>('support');
      return PrayerActivitySupport.values.asNameMap()[answer] ??
          PrayerActivitySupport.unsupported;
    } on Object catch (error) {
      // A build from before the count downs has no handler.
      AppLogger.debug('Prayer activity unsupported: ${error.runtimeType}');
      return PrayerActivitySupport.unsupported;
    }
  }

  @override
  Future<void> plan(
    List<PrayerActivity> activities, {
    required bool rtl,
    required bool arabicDigits,
  }) async {
    try {
      await _channel.invokeMethod<void>('plan', {
        'activities': [for (final activity in activities) activity.toMap()],
        'rtl': rtl,
        'arabicDigits': arabicDigits,
      });
    } on Object catch (error) {
      AppLogger.debug('Prayer activity plan failed: ${error.runtimeType}');
    }
  }
}
