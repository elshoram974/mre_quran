import 'dart:async';

import 'package:background_downloader/background_downloader.dart';

import '../domain/audio_download.dart';
import '../domain/ayah_clip.dart';
import 'ayah_audio_fetcher.dart';

/// One recording to fetch: where from and the file it is kept as.
typedef AudioTask = ({Uri url, AudioFile file});

/// How one recording ended.
typedef AudioTaskResult = ({AudioFile file, bool ok});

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

  /// Asks to show the notification; called when the person starts a download.
  Future<void> requestNotifications();

  /// Replaces whatever is queued with [tasks]. A file appears at its place
  /// only once it is whole.
  Future<void> enqueue(List<AudioTask> tasks, AudioNotificationText text);

  /// Stops what is queued; the files already whole stay.
  Future<void> cancel();
}

/// The platform downloader (a background `URLSession` on iOS, WorkManager on
/// Android; no Google services), the one the offline Mushaf uses. It writes
/// into the folder `FileAyahAudioStore` reads.
class BackgroundAudioDownloader implements AudioDownloader {
  static const String _group = 'recitation';
  static const String _folder = 'recitation';

  final FileDownloader _downloader = FileDownloader();
  final StreamController<AudioTaskResult> _results =
      StreamController<AudioTaskResult>.broadcast();
  Future<void>? _configured;

  @override
  Stream<AudioTaskResult> get results => _results.stream;

  // A group with its own callback stays out of the downloader's one stream,
  // which the Mushaf's packs listen to.
  Future<void> _configure() => _configured ??= () async {
    await _downloader.configure(
      globalConfig: [(Config.excludeFromCloudBackup, true)],
    );
    _downloader.registerCallbacks(group: _group, taskStatusCallback: _onStatus);
    await _downloader.resumeFromBackground();
  }();

  void _onStatus(TaskStatusUpdate update) {
    final status = update.status;
    if (!status.isFinalState || status == TaskStatus.canceled) return;
    final reciterId = update.task.directory.split('/').last;
    final clip = AyahClip.parseFileName(reciterId, update.task.filename);
    if (clip == null) return;
    _results.add((
      file: (reciterId: reciterId, surah: clip.surah, ayah: clip.ayah),
      ok: status == TaskStatus.complete,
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
          updates: Updates.status,
          retries: 3,
        ),
    ]);
  }

  @override
  Future<void> cancel() async {
    await _configure();
    await _downloader.cancelAll(group: _group);
  }
}
