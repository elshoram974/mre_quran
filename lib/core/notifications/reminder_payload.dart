/// The text carried by a notification so a tap can open the right screen.
abstract final class ReminderPayload {
  static const String _prefix = 'adhkar:';

  /// Payload that opens the prayer times.
  static const String prayerTimes = 'prayer:times';

  /// Payload that opens the occasions.
  static const String occasions = 'occasions';

  /// Payload that opens the prayer alarms.
  static const String prayerAlarms = 'prayer:alarms';

  /// The button of the «upcoming alarm» notification (iOS) that dismisses
  /// that one ring.
  static const String skipAlarmAction = 'alarm:skip';

  /// The notification category that carries [skipAlarmAction].
  static const String upcomingAlarmCategory = 'alarmUpcoming';

  static const String _pushPrefix = 'push:';

  /// Payload of a pushed notice that names [route] (docs/PUSH.md).
  /// `PushNotice.kt` writes the same prefix.
  static String push(String route) => '$_pushPrefix$route';

  /// The route inside [payload], or null for any other payload.
  static String? pushRoute(String payload) => payload.startsWith(_pushPrefix)
      ? payload.substring(_pushPrefix.length)
      : null;

  static const String _hadithPrefix = 'prayer-hadith:';

  /// Payload of the notification that shows the prayer hadith [id]. A tap
  /// opens that hadith.
  static String prayerHadith(String id) => '$_hadithPrefix$id';

  /// The id of the prayer hadith inside [payload], or null for any other.
  static String? hadithId(String payload) =>
      payload.startsWith(_hadithPrefix) && payload.length > _hadithPrefix.length
      ? payload.substring(_hadithPrefix.length)
      : null;

  static const String _upcomingPrefix = 'alarm-upcoming:';
  static const String _skipPrefix = 'alarm-skip:';

  /// Payload of the notification that the ring [key], due at [at], is coming.
  /// A tap opens the prayer alarms.
  static String upcomingAlarm(String key, DateTime at) =>
      '$_upcomingPrefix${at.millisecondsSinceEpoch}:$key';

  /// Whether [payload] is that of an [upcomingAlarm] notification.
  static bool isUpcomingAlarm(String payload) =>
      payload.startsWith(_upcomingPrefix);

  /// What [skipAlarmAction] on the notification of [upcoming] asks for.
  static String skipAlarm(String upcoming) => isUpcomingAlarm(upcoming)
      ? '$_skipPrefix${upcoming.substring(_upcomingPrefix.length)}'
      : upcoming;

  /// The ring to dismiss that [payload] names, or null for any other.
  static ({String key, DateTime at})? skippedRing(String payload) {
    if (!payload.startsWith(_skipPrefix)) return null;
    final rest = payload.substring(_skipPrefix.length);
    final end = rest.indexOf(':');
    final millis = end < 1 ? null : int.tryParse(rest.substring(0, end));
    if (millis == null) return null;
    return (
      key: rest.substring(end + 1),
      at: DateTime.fromMillisecondsSinceEpoch(millis),
    );
  }

  static const String adhanNoticePrefix = 'adhan-notice:';

  /// Payload of the notification (iOS) that rings at [at] with the first 30
  /// seconds of the adhan, the Fajr adhan when [fajr]. Its arrival with the
  /// app open, and a tap on it, start the whole adhan in the app
  /// (`InAppAdhan`); a tap also opens the [hadith] it carries, or the prayer
  /// times. The ios folder's `AppDelegate.swift` reads the same prefix.
  static String adhanNotice(DateTime at, {required bool fajr, String? hadith}) {
    final notice =
        '$adhanNoticePrefix${at.millisecondsSinceEpoch}:${fajr ? 'fajr' : 'regular'}';
    return hadith == null ? notice : '$notice:$hadith';
  }

  /// The time and kind of the [adhanNotice] that [payload] is, or null for
  /// any other payload.
  static ({DateTime at, bool fajr, String? hadith})? adhanNoticeOf(
    String payload,
  ) {
    if (!payload.startsWith(adhanNoticePrefix)) return null;
    final parts = payload.substring(adhanNoticePrefix.length).split(':');
    final millis = parts.length == 2 || parts.length == 3
        ? int.tryParse(parts[0])
        : null;
    if (millis == null || (parts[1] != 'fajr' && parts[1] != 'regular')) {
      return null;
    }
    return (
      at: DateTime.fromMillisecondsSinceEpoch(millis),
      fajr: parts[1] == 'fajr',
      hadith: parts.length == 3 && parts[2].isNotEmpty ? parts[2] : null,
    );
  }

  /// Opens the adhkar section of the Tools tab, when a widget has no suggested
  /// list yet.
  static const String adhkarHome = 'adhkar-home';

  /// Payload from the home-screen prayer widget, and the adhan's settings
  /// button, that opens Adhan settings.
  static const String adhanSettings = 'adhan:settings';

  /// What a reminder's settings button opens: the reminders sheet.
  static const String remindersSettings = 'settings:reminders';

  /// What a prayer alert's settings button opens: the prayer times, where
  /// the alerts and the reminder before them are chosen.
  static const String prayerSettings = 'settings:prayer';

  /// Whether [id] is that of a settings button.
  static bool isSettings(String id) =>
      id == remindersSettings || id == prayerSettings;

  /// Payload that opens the adhkar collection [collectionId].
  static String forCollection(String collectionId) => '$_prefix$collectionId';

  static const String _surahPrefix = 'surah:';

  /// Payload that opens the Mushaf at the beginning of surah [surah].
  static String forSurah(int surah) => '$_surahPrefix$surah';

  /// The surah (1 to 114) inside [payload], or null for any other payload.
  static int? surah(String payload) {
    if (!payload.startsWith(_surahPrefix)) return null;
    final number = int.tryParse(payload.substring(_surahPrefix.length));
    return number != null && number >= 1 && number <= 114 ? number : null;
  }

  /// The collection id inside [payload], or null for a foreign payload.
  static String? collectionId(String payload) {
    if (!payload.startsWith(_prefix) || payload.length == _prefix.length) {
      return null;
    }
    return payload.substring(_prefix.length);
  }

  /// A notification id for [collectionId] that stays the same between runs
  /// (FNV-1a, kept in 31 bits because Android ids are signed 32-bit).
  static int notificationId(String collectionId) {
    var hash = 0x811c9dc5;
    for (final unit in collectionId.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
