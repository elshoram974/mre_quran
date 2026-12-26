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

  /// The request each group's parts were enqueued with.
  final Map<String, String> requests = {};

  final StreamController<PackStop> _stops = StreamController.broadcast();

  @override
  Stream<PackStop> get stops => _stops.stream;

  /// Cancels [group] without the app asking, as the notification's Cancel
  /// button does: the parts in [left] are not ones it knows of, so stay.
  void stopFromNotification(
    String group, {
    String? request,
    List<String> left = const [],
  }) {
    running[group] = left;
    _stops.add((group: group, request: request ?? requests[group] ?? ''));
  }

  /// When set, [cancel] does not finish until it completes, and the parts
  /// stay listed: a phone takes them back one after another.
  Completer<void>? takingBack;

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

  /// Groups whose notification was taken down.
  final List<String> dismissed = [];

  @override
  Future<void> dismissNotification(String group) async => dismissed.add(group);

  /// When set, [enqueue] does not finish until it completes: a phone takes
  /// seconds to take a whole reading's parts.
  Completer<void>? handOver;

  @override
  Future<void> enqueue(
    String group,
    Iterable<PackFile> files,
    PackNotificationText text, {
    String request = '',
  }) async {
    await handOver?.future;
    requests[group] = request;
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

  /// How many cancels leave the parts where they are, as a phone that did
  /// not take them all back.
  int stubborn = 0;

  @override
  Future<void> cancel(String group) async {
    cancelled.add(group);
    await takingBack?.future;
    if (stubborn > 0) {
      stubborn--;
      return;
    }
    running.remove(group);
  }
}
