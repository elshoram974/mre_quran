import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:meta/meta.dart';
import 'package:path_provider/path_provider.dart';

import 'pack_unpacker.dart';

/// One file to download: where from, where it goes under the Mushaf folder
/// of the app support directory, how many bytes it is, and the bytes of the
/// source it is ([range], inclusive), when it is only a part of it.
typedef PackFile = ({
  Uri url,
  String path,
  int bytes,
  ({int start, int end})? range,
});

/// How far one file of a download has come, 0–1; [held] while it waits to be
/// tried again, as when the connection dropped under it.
typedef PackTransfer = ({
  String group,
  String path,
  double fraction,
  bool held,
});

/// How one file of a download ended; [noInternet] when it could not be had
/// for want of a connection.
typedef PackFileResult = ({
  String group,
  String path,
  bool ok,
  bool noInternet,
});

/// A part of [group] that was cancelled, of the download asked for as
/// [request] (see [PackDownloader.enqueue]).
typedef PackStop = ({String group, String request});

/// The words of a download's one notification.
@immutable
class PackNotificationText {
  /// Creates the texts.
  const PackNotificationText({
    required this.runningTitle,
    required this.runningBody,
    required this.completeTitle,
    required this.completeBody,
    required this.errorTitle,
    required this.errorBody,
  });

  /// Shown while the files download.
  final String runningTitle;

  /// See [runningTitle]. Fixed words: iOS posts a new notification each time
  /// a group notification's words change.
  final String runningBody;

  /// Shown once every file has arrived, and only then.
  final String completeTitle;

  /// See [completeTitle].
  final String completeBody;

  /// Shown when the files have ended and one of them could not be fetched.
  final String errorTitle;

  /// See [errorTitle].
  final String errorBody;

  /// The texts as a map, to keep with a download that was asked for.
  Map<String, String> toJson() => {
    'runningTitle': runningTitle,
    'runningBody': runningBody,
    'completeTitle': completeTitle,
    'completeBody': completeBody,
    'errorTitle': errorTitle,
    'errorBody': errorBody,
  };

  /// The texts back from [toJson]; null when [json] is not that.
  static PackNotificationText? fromJson(Object? json) => switch (json) {
    {
      'runningTitle': final String runningTitle,
      'runningBody': final String runningBody,
      'completeTitle': final String completeTitle,
      'completeBody': final String completeBody,
      'errorTitle': final String errorTitle,
      'errorBody': final String errorBody,
    } =>
      PackNotificationText(
        runningTitle: runningTitle,
        runningBody: runningBody,
        completeTitle: completeTitle,
        completeBody: completeBody,
        errorTitle: errorTitle,
        errorBody: errorBody,
      ),
    _ => null,
  };
}

/// Downloads sets of files that keep going when the app is closed.
///
/// Tests replace it, as the real one needs the platform.
abstract interface class PackDownloader {
  /// Every file that ends, as it ends.
  Stream<PackFileResult> get results;

  /// How far each running file has come, as it moves.
  Stream<PackTransfer> get transfers;

  /// Every part that was cancelled. The notification's own Cancel button
  /// cancels parts without the app asking, and this is how it is heard; the
  /// app's own cancels are told here too.
  Stream<PackStop> get stops;

  /// Asks the person for permission to show the download's notification, if
  /// the platform wants it. Called when a download starts, never at launch.
  Future<void> requestNotifications();

  /// Fires each time the person taps the download's notification. Listening
  /// to it also makes the downloader ready to hear a tap that opened the app.
  Stream<void> get notificationTaps;

  /// Starts downloading [files] as one [group], several at a time, under one
  /// notification: its progress bar counts the files that have ended (on
  /// Android), and it says the download is complete only when the last one
  /// has arrived, or that it failed when one could not be fetched. Each part
  /// carries [request], the name of what asked for it.
  Future<void> enqueue(
    String group,
    Iterable<PackFile> files,
    PackNotificationText text, {
    String request = '',
  });

  /// Takes [group]'s notification off the screen. On Android a stopped
  /// download's counts its cancelled parts as ended, and so says it is
  /// complete.
  Future<void> dismissNotification(String group);

  /// Gives [group]'s notification its words. [enqueue] does it; a new run of
  /// the app must too, before a part it held is tried again, or that try is
  /// shown nowhere and the old notification stays.
  void describe(String group, PackNotificationText text);

  /// Collects what finished while the app was away. Called whenever the app
  /// comes back to the front.
  Future<void> resume();

  /// The files of [group] waiting or running, by their paths under the Mushaf
  /// folder, as [enqueue] was given them. The system keeps them after the app
  /// is closed, so a pack that opens again learns from this what is still on
  /// the way.
  Future<List<String>> pending(String group);

  /// Stops [group]. What already arrived stays on the device. Pausing is the
  /// same call: the system's own pause cannot carry on a part fetched as an
  /// HTTP range, and the download keeps every arrived part, so carrying on
  /// asks only for what is missing.
  Future<void> cancel(String group);
}

/// The platform downloader: a background `URLSession` on iOS, WorkManager on
/// Android. The system keeps the downloads going after the app is closed or
/// swiped away. On Android a large file runs as a foreground service, which
/// lifts WorkManager's nine-minute limit.
class BackgroundPackDownloader implements PackDownloader {
  /// Creates the downloader.
  BackgroundPackDownloader();

  final FileDownloader _downloader = FileDownloader();
  Future<void>? _configured;

  /// The folder the files go under, inside the app support directory.
  static const String _folder = 'mushaf';

  /// Files above this size, in megabytes, download as a foreground service.
  static const int _foregroundAboveMb = 5;

  /// How long iOS may hold a download that has no network before it gives it
  /// up. The plugin's four hours would fail one asked for offline overnight.
  static const Duration _waitForNetwork = Duration(days: 7);

  Future<void> _configure() => _configured ??= () async {
    await _downloader.configure(
      iOSConfig: [(Config.resourceTimeout, _waitForNetwork)],
      globalConfig: [
        (Config.runInForegroundIfFileLargerThan, _foregroundAboveMb),
        // The pages can be downloaded again, so they stay out of the iCloud
        // backup on iOS.
        (Config.excludeFromCloudBackup, true),
      ],
    );
    await _downloader.resumeFromBackground();
  }();

  @override
  Future<void> resume() async {
    await _configure();
    await _downloader.resumeFromBackground();
  }

  static String _path(Task task) =>
      '${task.directory.replaceFirst('$_folder/', '')}/${task.filename}';

  /// Every update of every download. The plugin's own stream takes one
  /// listener for good, and this class hands out two views of it that are
  /// listened to again each time the pack's state is read afresh; so it is
  /// listened to once here and shared.
  late final Stream<TaskUpdate> _updates = _downloader.updates
      .asBroadcastStream();

  @override
  Stream<PackFileResult> get results => _updates
      .where((update) => update is TaskStatusUpdate)
      .cast<TaskStatusUpdate>()
      // A cancelled file is the person's choice, not a failure.
      .where(
        (update) =>
            update.status.isFinalState && update.status != TaskStatus.canceled,
      )
      .map(
        (update) => (
          group: update.task.group,
          path: _path(update.task),
          ok: update.status == TaskStatus.complete,
          noInternet:
              update.status == TaskStatus.failed &&
              _isConnectionError(update.exception),
        ),
      );

  /// Whether [error] is the connection's, told as the plugin tells it: a
  /// server that answers, with an error too, is not.
  static bool _isConnectionError(TaskException? error) =>
      error is TaskConnectionException ||
      RegExp(
        'socket|timeout|network|unable to resolve|connect',
        caseSensitive: false,
      ).hasMatch(error?.description ?? '');

  @override
  Stream<PackStop> get stops => _updates
      .where((update) => update is TaskStatusUpdate)
      .cast<TaskStatusUpdate>()
      // Only Android has the button; iOS also reports what the system drops
      // when the app is swiped away as cancelled.
      .where(
        (update) => Platform.isAndroid && update.status == TaskStatus.canceled,
      )
      .map(
        (update) =>
            (group: update.task.group, request: update.task.displayName),
      );

  @override
  Stream<PackTransfer> get transfers => _updates
      .where((update) => update is TaskProgressUpdate)
      .cast<TaskProgressUpdate>()
      // Other negative values are the downloader's codes for failed or
      // paused, told by the results.
      .where(
        (update) =>
            update.progress >= 0 || update.progress == progressWaitingToRetry,
      )
      .map(
        (update) => (
          group: update.task.group,
          path: _path(update.task),
          fraction: update.progress,
          held: update.progress == progressWaitingToRetry,
        ),
      );

  final StreamController<void> _taps = StreamController<void>.broadcast();

  @override
  Stream<void> get notificationTaps {
    // The callback is registered as soon as the stream is first asked for, so
    // a tap that started the app is heard.
    unawaited(
      _configure()
          .then((_) {
            _downloader.registerCallbacks(
              taskNotificationTapCallback: (task, type) => _taps.add(null),
            );
          })
          .catchError((Object _) {}),
    );
    return _taps.stream;
  }

  @override
  Future<void> requestNotifications() async {
    final permissions = _downloader.permissions;
    const type = PermissionType.notifications;
    if (await permissions.status(type) != PermissionStatus.granted) {
      await permissions.request(type);
    }
  }

  @override
  Future<void> enqueue(
    String group,
    Iterable<PackFile> files,
    PackNotificationText text, {
    String request = '',
  }) async {
    // What is still on the books is dropped, so the same file is never
    // fetched twice at once.
    await cancel(group);
    describe(group, text);
    // Where the parts go, for unpacking them where no plugin can say.
    final support = (await getApplicationSupportDirectory()).path;
    await _downloader.enqueueAll([
      for (final file in files)
        DownloadTask(
          url: file.url.toString(),
          group: group,
          directory:
              '$_folder/${file.path.substring(0, file.path.lastIndexOf('/'))}',
          filename: file.path.substring(file.path.lastIndexOf('/') + 1),
          baseDirectory: BaseDirectory.applicationSupport,
          headers: {
            if (file.range case (:final start, :final end))
              'Range': 'bytes=$start-$end',
          },
          updates: Updates.statusAndProgress,
          retries: 3,
          metaData: support,
          displayName: request,
          options: TaskOptions(onTaskFinished: unpackArrivedPart),
        ),
    ]);
  }

  @override
  void describe(String group, PackNotificationText text) {
    // One notification for the whole download: a notification per file
    // said "complete" as soon as its first, small file arrived.
    _downloader.configureNotificationForGroup(
      group,
      running: TaskNotification(text.runningTitle, text.runningBody),
      complete: TaskNotification(text.completeTitle, text.completeBody),
      error: TaskNotification(text.errorTitle, text.errorBody),
      progressBar: true,
      groupNotificationId: group,
    );
  }

  @override
  Future<List<String>> pending(String group) async {
    await _configure();
    return [
      for (final task in await _downloader.allTasks(group: group)) _path(task),
    ];
  }

  @override
  Future<void> dismissNotification(String group) async {
    if (!Platform.isAndroid) return;
    await FlutterLocalNotificationsPlugin().cancel(
      id: groupNotificationId(group),
    );
  }

  /// The id the plugin posts [group]'s notification under: Java's
  /// `String.hashCode` of its own name for it (`Notifications.kt`, 9.6.3).
  @visibleForTesting
  static int groupNotificationId(String group) {
    var hash = 0;
    for (final unit in 'groupNotification$group'.codeUnits) {
      hash = (hash * 31 + unit) & 0xFFFFFFFF;
    }
    return hash.toSigned(32);
  }

  /// The most times [cancel] goes over a group. The plugin cancels one part
  /// after another and gives up at the first it cannot, leaving the rest to
  /// run.
  static const int _cancelRounds = 5;

  @override
  Future<void> cancel(String group) async {
    await _configure();
    for (var round = 0; round < _cancelRounds; round++) {
      await _downloader.cancelAll(group: group);
      if ((await _downloader.allTasks(group: group)).isEmpty) break;
    }
    // The plugin's reset goes by the group, over every part the system holds,
    // so none is left behind by the rounds above.
    await _downloader.reset(group: group);
  }
}
