import 'dart:async';

import 'package:background_downloader/background_downloader.dart';

/// The one set-up of the system downloader (a background `URLSession` on iOS,
/// WorkManager on Android; no Google services) that every download in the app
/// goes through.
class SystemDownloader {
  SystemDownloader._();

  /// The app's only one: the plugin is one for the whole process.
  static final SystemDownloader instance = SystemDownloader._();

  /// The download group of the recitations.
  static const String recitationGroup = 'recitation';

  /// The download group of the adhan voices.
  static const String voiceGroup = 'adhan';

  /// The download group of the whole tafsirs.
  static const String tafsirGroup = 'tafsir';

  /// Files above this size, in megabytes, download as a foreground service,
  /// which lifts WorkManager's nine-minute limit.
  static const int _foregroundAboveMb = 5;

  /// How long iOS may hold a download that has no network before it gives it
  /// up. The plugin's four hours would fail one asked for offline overnight.
  static const Duration _waitForNetwork = Duration(days: 7);

  // Not broadcast: what arrives before anyone listens is held for them, such
  // as a cancel pressed on a notification while the app was closed.
  final Map<String, StreamController<TaskUpdate>> _groups = {
    for (final group in [recitationGroup, voiceGroup, tafsirGroup])
      group: StreamController<TaskUpdate>(),
  };

  late final Map<String, Stream<TaskUpdate>> _updates = {
    for (final MapEntry(:key, :value) in _groups.entries)
      key: value.stream.asBroadcastStream(),
  };

  Future<void>? _configured;

  /// Whether [group] is one of the groups above, not a Mushaf reading's.
  bool has(String group) => _groups.containsKey(group);

  /// Every update of [group]. A group with its own callback stays out of the
  /// downloader's one stream, which the Mushaf's packs listen to.
  Stream<TaskUpdate> updates(String group) => _updates[group]!;

  /// Sets the downloader up, once, and collects what happened while the app
  /// was closed. Every group's callback is registered first, so nothing kept
  /// for it is dropped.
  Future<void> ensureConfigured() => _configured ??= () async {
    final downloader = FileDownloader();
    await downloader.configure(
      iOSConfig: [(Config.resourceTimeout, _waitForNetwork)],
      globalConfig: [
        (Config.runInForegroundIfFileLargerThan, _foregroundAboveMb),
        // Everything can be downloaded again, so it stays out of the iCloud
        // backup on iOS.
        (Config.excludeFromCloudBackup, true),
      ],
    );
    for (final MapEntry(:key, :value) in _groups.entries) {
      downloader.registerCallbacks(
        group: key,
        taskStatusCallback: value.add,
        taskProgressCallback: value.add,
      );
    }
    await downloader.resumeFromBackground();
  }();
}
