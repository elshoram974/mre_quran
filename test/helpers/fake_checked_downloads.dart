import 'dart:async';
import 'dart:io';

import 'package:mre_quran/core/downloads/checked_downloads.dart';

/// A [CheckedDownloads] driven by the test, writing under [root] as the system
/// writes under the app's support folder. It keeps a file only through the real
/// check.
class FakeCheckedDownloads implements CheckedDownloads {
  FakeCheckedDownloads(this.root, {required this.serve, this.hold = false});

  final Directory root;

  /// The bytes at an address; null when it cannot be reached.
  final FutureOr<List<int>?> Function(Uri url) serve;

  /// Whether what is handed over waits for [complete] or [end].
  bool hold;

  /// What the system holds, by id.
  final Map<String, ({String group, CheckedFile file})> held = {};

  /// Every address handed over.
  final List<Uri> asked = [];
  final List<String> cancelled = [];
  Map<String, String> headers = const {};
  int _ids = 0;

  final Map<String, StreamController<FileEvent>> _events = {};

  StreamController<FileEvent> _of(String group) =>
      _events[group] ??= StreamController<FileEvent>.broadcast(sync: true);

  @override
  Future<void> requestNotifications() async {}

  @override
  Stream<FileEvent> events(String group) => _of(group).stream;

  @override
  Future<Map<String, String>> pending(String group) async => {
    for (final MapEntry(:key, :value) in held.entries)
      if (value.group == group) value.file.path: key,
  };

  @override
  Future<Map<String, String>> start(
    String group,
    List<CheckedFile> files,
    DownloadNotice notice, {
    Map<String, String> headers = const {},
  }) async {
    this.headers = headers;
    final ids = <String, String>{};
    for (final file in files) {
      final id = 'task-${_ids++}';
      ids[file.path] = id;
      held[id] = (group: group, file: file);
      asked.add(file.url);
      if (!hold) Timer.run(() => complete(id));
    }
    return ids;
  }

  /// Says how far the download [id] has come.
  void advance(String id, double progress) {
    final task = held[id]!;
    _of(task.group)
        .add((id: id, path: task.file.path, progress: progress, end: null));
  }

  /// The system fetches [id]'s file and has it checked.
  Future<void> complete(String id) async {
    final task = held[id];
    if (task == null) return;
    final bytes = await serve(task.file.url);
    if (!held.containsKey(id)) return;
    if (bytes == null) return end(id, FileEnd.unreachable);
    _of(task.group)
        .add((id: id, path: task.file.path, progress: 0.5, end: null));
    final target = File('${root.path}/${task.file.path}');
    await target.parent.create(recursive: true);
    await File('${target.path}.arrived').writeAsBytes(bytes);
    final ok = await keepChecked(target, task.file.sha256);
    end(id, ok ? FileEnd.saved : FileEnd.mismatch);
  }

  /// Ends [id] as [how].
  void end(String id, FileEnd how) {
    final task = held.remove(id);
    if (task == null) return;
    _of(task.group)
        .add((id: id, path: task.file.path, progress: null, end: how));
  }

  @override
  Future<void> cancel(Iterable<String> ids) async {
    for (final id in [...ids]) {
      if (!held.containsKey(id)) continue;
      cancelled.add(id);
      end(id, FileEnd.cancelled);
    }
  }
}
