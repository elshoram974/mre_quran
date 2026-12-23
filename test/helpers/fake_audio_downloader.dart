import 'dart:async';

import 'package:mre_quran/features/recitation/data/audio_downloader.dart';
import 'package:mre_quran/features/recitation/data/downloads_repository.dart';
import 'package:mre_quran/features/recitation/domain/audio_download.dart';

import 'fake_ayah_audio_store.dart';

/// An [AudioDownloader] driven by the test: [finish] ends what is queued.
class FakeAudioDownloader implements AudioDownloader {
  FakeAudioDownloader([this.store]);

  /// Where finished files are put.
  final FakeAyahAudioStore? store;

  /// Every batch handed over.
  final List<List<AudioTask>> batches = [];

  /// What is queued now.
  List<AudioTask> queued = [];

  int cancels = 0;
  int notificationAsks = 0;

  final StreamController<AudioTaskResult> _results =
      StreamController<AudioTaskResult>.broadcast(sync: true);

  @override
  Stream<AudioTaskResult> get results => _results.stream;

  final StreamController<AudioTaskProgress> _progress =
      StreamController<AudioTaskProgress>.broadcast(sync: true);

  @override
  Stream<AudioTaskProgress> get progress => _progress.stream;

  final StreamController<String> _stops = StreamController<String>.broadcast(
    sync: true,
  );

  @override
  Stream<String> get stops => _stops.stream;

  /// The request of the last batch handed over.
  String request = '';

  /// Cancels what is queued, as the notification's button does.
  void cancelFromNotification() {
    queued = [];
    _stops.add(request);
  }

  /// A Cancel pressed while the app was closed: told, as the system tells it,
  /// when the queue is next read.
  String? cancelledWhileClosed;

  /// Says how far the queued [file] has come, 0 to 1.
  void advance(AudioFile file, double fraction) =>
      _progress.add((file: file, fraction: fraction));

  @override
  Future<void> requestNotifications() async => notificationAsks++;

  @override
  Future<void> enqueue(
    List<AudioTask> tasks,
    AudioNotificationText text, {
    required String request,
  }) async {
    this.request = request;
    batches.add(tasks);
    queued = [...tasks];
  }

  @override
  Future<void> cancel() async {
    cancels++;
    queued = [];
  }

  @override
  Future<Map<AudioFile, Uri>> pending() async {
    final request = cancelledWhileClosed;
    cancelledWhileClosed = null;
    if (request != null) _stops.add(request);
    return {for (final task in queued) task.file: task.url};
  }

  /// Drops what is queued without a word, as a system that let the files go
  /// while the app was away.
  void lose() => queued = [];

  /// Ends the first [count] queued files (all by default).
  void finish({int? count, bool ok = true, bool hostFailed = false}) {
    final ending = queued.take(count ?? queued.length).toList();
    queued = queued.sublist(ending.length);
    for (final task in ending) {
      final f = task.file;
      if (ok) {
        store?.saved.add(FakeAyahAudioStore.key(f.reciterId, f.surah, f.ayah));
      }
      _results.add((file: f, ok: ok, hostFailed: hostFailed));
    }
  }
}

class MemoryDownloadsRepository implements DownloadsRepository {
  MemoryDownloadsRepository([List<DownloadEntry> entries = const []])
    : entries = [...entries];

  List<DownloadEntry> entries;

  String? request;

  @override
  Future<String?> loadRequest() async => request;

  @override
  Future<void> saveRequest(String? next) async => request = next;

  @override
  Future<List<DownloadEntry>> load() async => entries;

  @override
  Future<void> save(List<DownloadEntry> next) async => entries = next;
}
