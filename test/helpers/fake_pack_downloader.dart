import 'dart:async';

import 'package:mre_quran/features/mushaf/data/pack_downloader.dart';

/// A downloader that records what it is asked and reports what the test says.
class FakePackDownloader implements PackDownloader {
  final StreamController<PackFileResult> _results =
      StreamController.broadcast();

  /// Files per group, as enqueued.
  final Map<String, List<PackFile>> enqueued = {};

  /// Texts per group.
  final Map<String, PackNotificationText> texts = {};

  /// Paths of the files still running, per group.
  final Map<String, List<String>> running = {};

  /// How often notifications were asked for.
  int notificationRequests = 0;

  final StreamController<void> _taps = StreamController.broadcast();

  /// Reports a tap on the notification.
  void tapNotification() => _taps.add(null);

  @override
  Stream<void> get notificationTaps => _taps.stream;

  /// Cancelled groups.
  final List<String> cancelled = [];

  /// Reports that [path] of [group] ended; [noInternet] when the connection
  /// failed it.
  void finish(
    String group,
    String path, {
    bool ok = true,
    bool noInternet = false,
  }) {
    running[group]?.remove(path);
    _results.add((group: group, path: path, ok: ok, noInternet: noInternet));
  }

  @override
  Stream<PackFileResult> get results => _results.stream;

  final StreamController<PackTransfer> _transfers =
      StreamController.broadcast();

  /// Reports that [path] of [group] has come [fraction] of the way.
  void move(String group, String path, double fraction) => _transfers.add((
    group: group,
    path: path,
    fraction: fraction,
    held: false,
  ));

  /// Reports that [path] of [group] waits to be tried again.
  void hold(String group, String path) =>
      _transfers.add((group: group, path: path, fraction: -4, held: true));

  @override
  Stream<PackTransfer> get transfers => _transfers.stream;

  @override
  Future<void> requestNotifications() async => notificationRequests++;

  /// When set, [enqueue] does not finish until it completes: a phone takes
  /// seconds to take a whole reading's parts.
  Completer<void>? handOver;

  @override
  Future<void> enqueue(
    String group,
    Iterable<PackFile> files,
    PackNotificationText text,
  ) async {
    await handOver?.future;
    enqueued[group] = files.toList();
    texts[group] = text;
    running[group] = [for (final file in enqueued[group]!) file.path];
  }

  @override
  void describe(String group, PackNotificationText text) => texts[group] = text;

  /// How often the app was told to collect what finished meanwhile.
  int resumes = 0;

  @override
  Future<void> resume() async => resumes++;

  @override
  Future<List<String>> pending(String group) async => [...?running[group]];

  @override
  Future<void> cancel(String group) async {
    cancelled.add(group);
    running.remove(group);
  }
}
