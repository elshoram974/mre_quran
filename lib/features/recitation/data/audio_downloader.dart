import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';

import '../domain/audio_download.dart';
import '../domain/ayah_clip.dart';
import 'ayah_audio_fetcher.dart';
import 'fallback_ayah_audio_fetcher.dart';

/// One recording to fetch: where from and the file it is kept as.
typedef AudioTask = ({Uri url, AudioFile file});

/// How one recording ended. `hostFailed` says the host did not give it for a
/// reason a mirror answers for ([BackgroundAudioDownloader.isHostFailure]).
typedef AudioTaskResult = ({AudioFile file, bool ok, bool hostFailed});

/// How far a recording being fetched has come, 0 to 1. Only recordings of a
/// whole surah report it: they are large, and one file is one download.
typedef AudioTaskProgress = ({AudioFile file, double fraction});

/// The words of the download's notification.
typedef AudioNotificationText = ({
  String title,
  String body,
  String errorTitle,
  String errorBody,
});

/// Fetches recordings with the system, so they carry on when the app is left.
/// Tests replace it.
abstract interface class AudioDownloader {
  /// Every file that ends, as it ends.
  Stream<AudioTaskResult> get results;

  /// How far a recording of a whole surah has come, while it is fetched.
  Stream<AudioTaskProgress> get progress;

  /// Asks to show the notification; called when the person starts a download.
  Future<void> requestNotifications();

  /// Replaces whatever is queued with [tasks]. A file appears at its place
  /// only once it is whole.
  Future<void> enqueue(List<AudioTask> tasks, AudioNotificationText text);

  /// Stops what is queued; the files already whole stay.
  Future<void> cancel();

  /// How many recordings the system still holds, waiting or running. When
  /// the app comes back after the system let some go without a word, this
  /// tells the queue that nothing more will come of them.
  Future<int> pending();
}

/// The platform downloader (a background `URLSession` on iOS, WorkManager on
/// Android; no Google services), the one the offline Mushaf uses. It writes
/// into the folder `FileAyahAudioStore` reads.
class BackgroundAudioDownloader implements AudioDownloader {
  /// Creates the downloader; [online] says whether the phone is connected.
  BackgroundAudioDownloader({required this.online});

  /// Whether the phone has a connection.
  final Future<bool> Function() online;

  /// Whether a download ended because its host failed it: a missing file, a
  /// server error, or no way to reach it though the phone is online.
  static bool isHostFailure(
    TaskStatus status,
    TaskException? exception, {
    required bool online,
  }) {
    if (status == TaskStatus.notFound) return true;
    if (exception is TaskHttpException) {
      return exception.httpResponseCode == 404 ||
          exception.httpResponseCode >= 500;
    }
    return exception is TaskConnectionException && online;
  }

  static const String _group = 'recitation';
  static const String _folder = 'recitation';

  final FileDownloader _downloader = FileDownloader();
  final StreamController<AudioTaskResult> _results =
      StreamController<AudioTaskResult>.broadcast();
  final StreamController<AudioTaskProgress> _progress =
      StreamController<AudioTaskProgress>.broadcast();
  Future<void>? _configured;

  @override
  Stream<AudioTaskResult> get results => _results.stream;

  @override
  Stream<AudioTaskProgress> get progress => _progress.stream;

  // A group with its own callback stays out of the downloader's one stream,
  // which the Mushaf's packs listen to.
  Future<void> _configure() => _configured ??= () async {
    await _downloader.configure(
      globalConfig: [(Config.excludeFromCloudBackup, true)],
    );
    _downloader.registerCallbacks(
      group: _group,
      taskStatusCallback: _onStatus,
      taskProgressCallback: _onProgress,
    );
    await _downloader.resumeFromBackground();
  }();

  void _onProgress(TaskProgressUpdate update) {
    final reciterId = update.task.directory.split('/').last;
    final clip = AyahClip.parseFileName(reciterId, update.task.filename);
    // A negative progress is a failed, cancelled or paused task.
    if (clip == null || update.progress < 0) return;
    _progress.add((
      file: (reciterId: reciterId, surah: clip.surah, ayah: clip.ayah),
      fraction: update.progress.clamp(0.0, 1.0),
    ));
  }

  Future<void> _onStatus(TaskStatusUpdate update) async {
    final status = update.status;
    if (!status.isFinalState || status == TaskStatus.canceled) return;
    final reciterId = update.task.directory.split('/').last;
    final clip = AyahClip.parseFileName(reciterId, update.task.filename);
    if (clip == null) return;
    var ok = status == TaskStatus.complete;
    // A page served in place of the recording must not be kept as one.
    if (ok && !FallbackAyahAudioFetcher.isRecording(update.mimeType)) {
      ok = false;
      final file = File(await update.task.filePath());
      if (await file.exists()) await file.delete();
    }
    _results.add((
      file: (reciterId: reciterId, surah: clip.surah, ayah: clip.ayah),
      ok: ok,
      hostFailed:
          status != TaskStatus.complete &&
          isHostFailure(status, update.exception, online: await online()),
    ));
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
    List<AudioTask> tasks,
    AudioNotificationText text,
  ) async {
    await _configure();
    // So the same file is never fetched twice at once.
    await _downloader.cancelAll(group: _group);
    // No "complete" words: one batch of a large download ending is not the
    // end of it.
    _downloader.configureNotificationForGroup(
      _group,
      running: TaskNotification(text.title, text.body),
      error: TaskNotification(text.errorTitle, text.errorBody),
      progressBar: true,
      groupNotificationId: _group,
    );
    await _downloader.enqueueAll([
      for (final task in tasks)
        DownloadTask(
          url: task.url.toString(),
          group: _group,
          directory: '$_folder/${task.file.reciterId}',
          filename: AyahClip(
            reciterId: task.file.reciterId,
            surah: task.file.surah,
            ayah: task.file.ayah,
          ).fileName,
          baseDirectory: BaseDirectory.applicationSupport,
          headers: {'User-Agent': HttpAyahAudioFetcher.userAgent},
          // Only a whole surah is large enough to show how far it has come.
          updates: task.file.ayah == AyahClip.surahRecordingAyah
              ? Updates.statusAndProgress
              : Updates.status,
          retries: 3,
        ),
    ]);
  }

  @override
  Future<void> cancel() async {
    await _configure();
    await _downloader.cancelAll(group: _group);
  }

  @override
  Future<int> pending() async {
    await _configure();
    return (await _downloader.allTasks(group: _group)).length;
  }
}
