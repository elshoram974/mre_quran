import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../diagnostics/app_logger.dart';
import 'system_downloader.dart';

/// One file to fetch: where from, its place under the app support directory,
/// and the SHA-256 it must have to be kept there.
typedef CheckedFile = ({Uri url, String path, String sha256});

/// The words of a download's notification.
typedef DownloadNotice = ({
  String title,
  String body,
  String errorTitle,
  String errorBody,
});

/// How the download of one file ended.
enum FileEnd {
  /// It is at its place, checked.
  saved,

  /// The server could not be reached.
  unreachable,

  /// The server asked to slow down.
  busy,

  /// The server refused, or the file could not be written.
  failed,

  /// It is not the file described; it was thrown away.
  mismatch,

  /// Stopped, by the app or from the notification.
  cancelled,
}

/// News of the download [id] of the file at [path]: how far it has come, or
/// how it ended.
typedef FileEvent = ({String id, String path, double? progress, FileEnd? end});

/// Fetches files with the system, so they carry on when the app is closed, and
/// keeps each only once it has passed its checksum. Tests replace it.
abstract interface class CheckedDownloads {
  /// Asks to show the notification; called when the person starts a download.
  Future<void> requestNotifications();

  /// News of [group]'s files.
  Stream<FileEvent> events(String group);

  /// The files of [group] the system still holds, their ids by their paths.
  Future<Map<String, String>> pending(String group);

  /// Hands [files] over, and returns their ids by their paths.
  Future<Map<String, String>> start(
    String group,
    List<CheckedFile> files,
    DownloadNotice notice, {
    Map<String, String> headers = const {},
  });

  /// Stops the downloads [ids].
  Future<void> cancel(Iterable<String> ids);
}

/// Where a file waits, beside its place, until it has been checked.
const String _arriving = '.arrived';

/// Moves what arrived for [target] into its place if its SHA-256 is [expected],
/// and throws it away if not. Whether the right file is there now.
Future<bool> keepChecked(File target, String expected) async {
  final arrived = File('${target.path}$_arriving');
  Future<bool> matches(File file) async =>
      (await sha256.bind(file.openRead()).first).toString() == expected;
  try {
    if (await arrived.exists()) {
      if (await matches(arrived)) {
        await arrived.rename(target.path);
        return true;
      }
      await arrived.delete();
      return false;
    }
    return await target.exists() && await matches(target);
  } on FileSystemException {
    // Checked in two places at once, and the other one moved it first.
    return await target.exists() && await matches(target);
  }
}

/// Checks a file as soon as the system has it. The downloader calls it, also
/// with the app closed: on Android in an engine of its own that has no
/// plugins, so the folder comes with the task.
@pragma('vm:entry-point')
Future<void> keepArrivedFile(TaskStatusUpdate update) async {
  if (update.status != TaskStatus.complete) return;
  try {
    await _keep(update.task);
  } on Object catch (error) {
    AppLogger.debug('Download not checked: ${error.runtimeType}');
  }
}

/// The place of [task]'s file under the app support directory.
String _placeOf(Task task) =>
    '${task.directory}/'
    '${task.filename.substring(0, task.filename.length - _arriving.length)}';

Future<bool> _keep(Task task) async {
  final meta = jsonDecode(task.metaData) as Map<String, Object?>;
  // iOS runs the app's own folder, which may have moved since the request.
  final support = Platform.isIOS
      ? (await getApplicationSupportDirectory()).path
      : meta['support']! as String;
  return keepChecked(
    File('$support/${_placeOf(task)}'),
    meta['sha256']! as String,
  );
}

/// [CheckedDownloads] over the system downloader.
class SystemCheckedDownloads implements CheckedDownloads {
  /// Creates the downloader.
  SystemCheckedDownloads();

  // Made when first used: the headless re-planning reads the saved voices with
  // no downloader plugin.
  late final FileDownloader _downloader = FileDownloader();
  final Map<String, Stream<FileEvent>> _events = {};

  Future<void> get _configure => SystemDownloader.instance.ensureConfigured();

  @override
  Future<void> requestNotifications() async {
    final permissions = _downloader.permissions;
    const type = PermissionType.notifications;
    if (await permissions.status(type) != PermissionStatus.granted) {
      await permissions.request(type);
    }
  }

  @override
  Stream<FileEvent> events(String group) => _events[group] ??= SystemDownloader
      .instance
      .updates(group)
      .asyncMap(_event)
      .where((event) => event != null)
      .cast<FileEvent>()
      .asBroadcastStream();

  Future<FileEvent?> _event(TaskUpdate update) async {
    final task = update.task;
    if (!task.filename.endsWith(_arriving)) return null;
    FileEvent event({double? progress, FileEnd? end}) =>
        (id: task.taskId, path: _placeOf(task), progress: progress, end: end);
    switch (update) {
      case TaskProgressUpdate(:final progress):
        return progress < 0 ? null : event(progress: progress.clamp(0, 1));
      case TaskStatusUpdate(:final status, :final exception):
        if (!status.isFinalState) return null;
        if (status == TaskStatus.canceled) return event(end: FileEnd.cancelled);
        if (status == TaskStatus.complete) {
          try {
            return event(
              end: await _keep(task) ? FileEnd.saved : FileEnd.mismatch,
            );
          } on Object catch (error) {
            AppLogger.debug('Download not kept: ${error.runtimeType}');
            return event(end: FileEnd.failed);
          }
        }
        return event(
          end: switch (exception) {
            TaskConnectionException() => FileEnd.unreachable,
            TaskHttpException(httpResponseCode: 429 || 503) => FileEnd.busy,
            _ => FileEnd.failed,
          },
        );
    }
  }

  @override
  Future<Map<String, String>> pending(String group) async {
    await _configure;
    return {
      for (final task in await _downloader.allTasks(group: group))
        if (task.filename.endsWith(_arriving)) _placeOf(task): task.taskId,
    };
  }

  @override
  Future<Map<String, String>> start(
    String group,
    List<CheckedFile> files,
    DownloadNotice notice, {
    Map<String, String> headers = const {},
  }) async {
    await _configure;
    _downloader.configureNotificationForGroup(
      group,
      running: TaskNotification(notice.title, notice.body),
      error: TaskNotification(notice.errorTitle, notice.errorBody),
      progressBar: true,
      groupNotificationId: group,
    );
    final support = (await getApplicationSupportDirectory()).path;
    final tasks = [
      for (final file in files)
        DownloadTask(
          url: file.url.toString(),
          group: group,
          directory: file.path.substring(0, file.path.lastIndexOf('/')),
          filename:
              '${file.path.substring(file.path.lastIndexOf('/') + 1)}'
              '$_arriving',
          baseDirectory: BaseDirectory.applicationSupport,
          headers: headers,
          updates: Updates.statusAndProgress,
          retries: 3,
          metaData: jsonEncode({'support': support, 'sha256': file.sha256}),
          options: TaskOptions(onTaskFinished: keepArrivedFile),
        ),
    ];
    await _downloader.enqueueAll(tasks);
    return {for (final task in tasks) _placeOf(task): task.taskId};
  }

  @override
  Future<void> cancel(Iterable<String> ids) async {
    await _configure;
    await _downloader.cancelTasksWithIds(ids.toList());
  }
}

/// Provides the [CheckedDownloads]. Tests override it.
final checkedDownloadsProvider = Provider<CheckedDownloads>(
  (ref) => SystemCheckedDownloads(),
);
