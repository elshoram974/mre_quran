import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';

import '../../../core/downloads/system_downloader.dart';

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

  /// The requests (see [enqueue]) of the files that were cancelled. The
  /// notification's own Cancel button cancels without the app asking, and this
  /// is how it is heard; the app's own cancels are told here too.
  Stream<String> get stops;

  /// Asks to show the notification; called when the person starts a download.
  Future<void> requestNotifications();

  /// Replaces whatever is queued with [tasks]. A file appears at its place
  /// only once it is whole. Each carries [request], the name of what asked
  /// for it.
  Future<void> enqueue(
    List<AudioTask> tasks,
    AudioNotificationText text, {
    required String request,
  });

  /// Stops what is queued; the files already whole stay.
  Future<void> cancel();

  /// The recordings the system still holds, waiting or running, and where each
  /// is asked from. It keeps them after the app is closed, so a queue that
  /// opens again takes them up, not asks for them again; and when it let some
  /// go without a word, this tells that nothing more will come of them.
  Future<Map<AudioFile, Uri>> pending();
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

  static const String _group = SystemDownloader.recitationGroup;
  static const String _folder = 'recitation';

  final FileDownloader _downloader = FileDownloader();
  final StreamController<AudioTaskResult> _results =
      StreamController<AudioTaskResult>.broadcast();
  final StreamController<AudioTaskProgress> _progress =
      StreamController<AudioTaskProgress>.broadcast();
  final StreamController<String> _stops = StreamController<String>.broadcast();
  Future<void>? _configured;

  @override
  Stream<AudioTaskResult> get results => _results.stream;

  @override
  Stream<AudioTaskProgress> get progress => _progress.stream;

  @override
  Stream<String> get stops => _stops.stream;

  Future<void> _configure() => _configured ??= () {
    SystemDownloader.instance.updates(_group).listen((update) {
      switch (update) {
        case TaskStatusUpdate():
          unawaited(_onStatus(update));
        case TaskProgressUpdate():
          _onProgress(update);
      }
    });
    return SystemDownloader.instance.ensureConfigured();
  }();

  static AudioFile? _fileOf(Task task) {
    final reciterId = task.directory.split('/').last;
    final clip = AyahClip.parseFileName(reciterId, task.filename);
    return clip == null
        ? null
        : (reciterId: reciterId, surah: clip.surah, ayah: clip.ayah);
  }

  void _onProgress(TaskProgressUpdate update) {
    final file = _fileOf(update.task);
    // A negative progress is a failed, cancelled or paused task.
    if (file == null || update.progress < 0) return;
    _progress.add((file: file, fraction: update.progress.clamp(0.0, 1.0)));
  }

  Future<void> _onStatus(TaskStatusUpdate update) async {
    final status = update.status;
    if (status == TaskStatus.canceled) {
      // Only Android has the button; iOS also reports what the system drops
      // when the app is swiped away as cancelled.
      if (Platform.isAndroid) _stops.add(update.task.displayName);
      return;
    }
    if (!status.isFinalState) return;
    final audio = _fileOf(update.task);
    if (audio == null) return;
    var ok = status == TaskStatus.complete;
    // A page served in place of the recording must not be kept as one.
    if (ok && !FallbackAyahAudioFetcher.isRecording(update.mimeType)) {
      ok = false;
      final file = File(await update.task.filePath());
      if (await file.exists()) await file.delete();
    }
    _results.add((
      file: audio,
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
    AudioNotificationText text, {
    required String request,
  }) async {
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
          displayName: request,
          // A long recording carries on from where the system stopped it.
          allowPause: task.file.ayah == AyahClip.surahRecordingAyah,
        ),
    ]);
  }

  @override
  Future<void> cancel() async {
    await _configure();
    await _downloader.cancelAll(group: _group);
  }

  @override
  Future<Map<AudioFile, Uri>> pending() async {
    await _configure();
    return {
      for (final task in await _downloader.allTasks(group: _group))
        ?_fileOf(task): Uri.parse(task.url),
    };
  }
}
