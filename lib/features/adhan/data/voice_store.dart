import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/downloads/checked_downloads.dart';
import '../../../core/downloads/system_downloader.dart';
import '../../../core/downloads/wanted_downloads.dart';
import '../domain/adhan_voice.dart';

/// Why a download did not finish.
enum VoiceDownloadFailure {
  /// The connection failed or the server refused.
  network,

  /// The file is not the one the catalogue describes (wrong SHA-256).
  integrity,

  /// The server asked us to slow down (HTTP 429 or 503). Try again later.
  busy,

  /// The person cancelled.
  cancelled,
}

/// A download that did not finish.
class VoiceDownloadException implements Exception {
  /// Creates the exception.
  const VoiceDownloadException(this.failure);

  /// Why.
  final VoiceDownloadFailure failure;

  @override
  String toString() => 'VoiceDownloadException($failure)';
}

/// Lets a download be stopped.
class VoiceDownloadToken {
  final Completer<void> _cancelled = Completer<void>();

  /// Whether [cancel] was called.
  bool get isCancelled => _cancelled.isCompleted;

  /// Completes when [cancel] is called.
  Future<void> get whenCancelled => _cancelled.future;

  /// Stops the download now.
  void cancel() {
    if (!_cancelled.isCompleted) _cancelled.complete();
  }
}

/// Asks the network about a recording. Tests replace it.
abstract interface class VoiceFetcher {
  /// Whether [url] answers with a file, asked briefly.
  Future<bool> reachable(Uri url);
}

/// Asks with `dart:io`, naming the app so the host can tell who asks.
class HttpVoiceFetcher implements VoiceFetcher {
  /// Creates the fetcher.
  const HttpVoiceFetcher();

  /// Sent with every request and with previews, so the host can tell who
  /// asks. Keep it in step with the native preview.
  static const String userAgent =
      'MREQuran/1.0 (adhan voices; Flutter app; only after a tap)';

  @override
  Future<bool> reachable(Uri url) async {
    final client = HttpClient()
      ..userAgent = userAgent
      ..connectionTimeout = const Duration(seconds: 4);
    try {
      final request = await client.headUrl(url);
      final response = await request.close().timeout(
        const Duration(seconds: 4),
      );
      await response.drain<void>();
      return response.statusCode == HttpStatus.ok;
    } on Object {
      return false;
    } finally {
      client.close(force: true);
    }
  }
}

/// The recordings kept on the phone.
abstract interface class VoiceStore {
  /// The ids among [voices] that are on the phone (and the bundled one).
  Future<Set<String>> downloaded(Iterable<AdhanVoice> voices);

  /// The ids among [voices] still coming down, such as one asked for before
  /// the app was closed.
  Future<Set<String>> downloading(Iterable<AdhanVoice> voices);

  /// The saved file of [voice], or null when it is not downloaded.
  Future<File?> fileOf(AdhanVoice voice);

  /// Downloads [voice], checks its SHA-256, and keeps it; it carries on when
  /// the app is left or closed. A call for a voice already coming down follows
  /// that one. [onProgress] gets 0 to 1. Throws a [VoiceDownloadException]
  /// when it cannot.
  Future<void> download(
    AdhanVoice voice, {
    void Function(double progress)? onProgress,
    VoiceDownloadToken? token,
  });

  /// Removes the saved file of [voice].
  Future<void> delete(AdhanVoice voice);
}

/// One voice coming down, and who follows it.
class _Run {
  final VoiceDownloadToken token = VoiceDownloadToken();
  final List<void Function(double)> followers = [];
  late final Future<void> done;

  void progress(double value) {
    for (final follower in followers) {
      follower(value);
    }
  }
}

/// Keeps voices as files under the app's support folder, away from the
/// backup. The system downloads them; a file takes its place only once it has
/// passed the check, so a broken download never counts as downloaded.
class FileVoiceStore implements VoiceStore {
  /// Creates the store over [downloads], whose notification says [notice].
  /// Tests pass [directory].
  FileVoiceStore({
    required this.downloads,
    required this.notice,
    required this.wanted,
    Future<Directory> Function()? directory,
  }) : _directory = directory ?? _supportFolder;

  /// What fetches the files.
  final CheckedDownloads downloads;

  /// The words of the download's notification.
  final Future<DownloadNotice> Function() notice;

  /// Where what was asked for is written down.
  final WantedDownloads wanted;

  final Future<Directory> Function() _directory;
  final Map<String, _Run> _running = {};

  static const String _group = SystemDownloader.voiceGroup;

  /// The folder under the app support directory.
  static const String _name = 'adhan';

  static Future<Directory> _supportFolder() async {
    final support = await getApplicationSupportDirectory();
    return Directory('${support.path}/$_name');
  }

  /// The folder, asked of the platform once: the Adhan page looks up every
  /// voice's files when it opens.
  late final Future<Directory> _folder = _directory();

  Future<File> _file(AdhanVoice voice, AdhanFile from) async =>
      File('${(await _folder).path}/${voice.id}.${from.extension}');

  static String _path(AdhanVoice voice, AdhanFile from) =>
      '$_name/${voice.id}.${from.extension}';

  /// The saved copy of [voice], from whichever of its files it came.
  @override
  Future<File?> fileOf(AdhanVoice voice) async {
    if (voice.builtIn) return null;
    for (final from in voice.files) {
      final file = await _file(voice, from);
      // One that arrived and was not yet checked is checked now.
      if (await File('${file.path}.arrived').exists()) {
        await keepChecked(file, from.sha256);
      }
      // A previously downloaded edition may still include a spoken outro.
      // Downloads are hash-checked before installation; a stat is enough to
      // distinguish the larger retired files without decoding them on launch.
      final stat = await file.stat();
      if (stat.type == FileSystemEntityType.file && stat.size == from.bytes) {
        return file;
      }
    }
    return null;
  }

  @override
  Future<Set<String>> downloaded(Iterable<AdhanVoice> voices) async => {
    for (final voice in voices)
      if (voice.builtIn || await fileOf(voice) != null) voice.id,
  };

  @override
  Future<Set<String>> downloading(Iterable<AdhanVoice> voices) async {
    if (voices.isEmpty) return {};
    Map<String, String> held;
    try {
      held = await downloads.pending(_group);
    } on Object catch (error) {
      AppLogger.debug('Adhan downloads not read: ${error.runtimeType}');
      held = const {};
    }
    return {
      for (final voice in voices)
        if (_running.containsKey(voice.id) ||
            voice.files.any((from) => held.containsKey(_path(voice, from))))
          voice.id,
    };
  }

  @override
  Future<void> download(
    AdhanVoice voice, {
    void Function(double progress)? onProgress,
    VoiceDownloadToken? token,
  }) async {
    if (voice.files.isEmpty) return;
    var run = _running[voice.id];
    if (run == null) {
      final started = run = _running[voice.id] = _Run();
      if (token?.isCancelled ?? false) started.token.cancel();
      started.done = _download(
        voice,
        started,
      ).whenComplete(() => _running.remove(voice.id));
    }
    if (onProgress != null) run.followers.add(onProgress);
    if (token != null) {
      unawaited(token.whenCancelled.then((_) => run!.token.cancel()));
    }
    await run.done;
  }

  /// Downloads [voice] from its first file, and from the next when that
  /// cannot be had or is not the file it should be (the cleaned copy not
  /// published yet, say). Throws the last failure when none works.
  Future<void> _download(AdhanVoice voice, _Run run) async {
    final files = voice.files;
    final held = await downloads.pending(_group);
    // Takes up the one asked for before the app was closed.
    var index = files.indexWhere(
      (from) => held.containsKey(_path(voice, from)),
    );
    if (index < 0) index = 0;
    for (; index < files.length; index++) {
      try {
        return await _fetch(voice, files[index], run);
      } on VoiceDownloadException catch (error) {
        final last = index == files.length - 1;
        if (last || error.failure == VoiceDownloadFailure.cancelled) rethrow;
      }
    }
  }

  Future<void> _fetch(AdhanVoice voice, AdhanFile from, _Run run) async {
    const cancelled = VoiceDownloadException(VoiceDownloadFailure.cancelled);
    final path = _path(voice, from);
    final ends = <String, FileEnd>{};
    final ended = Completer<FileEnd>();
    String? id;
    final events = downloads.events(_group).listen((event) {
      if (event.path != path) return;
      if (event.progress case final progress?) run.progress(progress);
      if (event.end case final end?) {
        ends[event.id] = end;
        if (event.id == id && !ended.isCompleted) ended.complete(end);
      }
    });
    try {
      if (run.token.isCancelled) throw cancelled;
      id = (await downloads.pending(_group))[path] ?? await _start(voice, from);
      if (ends[id] case final end? when !ended.isCompleted) ended.complete(end);
      final end = await Future.any([
        ended.future,
        run.token.whenCancelled.then((_) => FileEnd.cancelled),
      ]);
      if (run.token.isCancelled) await downloads.cancel([id]);
      // Kept written down only while the server cannot be had.
      if (run.token.isCancelled ||
          (end != FileEnd.unreachable && end != FileEnd.busy)) {
        await wanted.forget(_key(voice));
      }
      final failure = switch (end) {
        FileEnd.saved => null,
        FileEnd.busy => VoiceDownloadFailure.busy,
        FileEnd.mismatch => VoiceDownloadFailure.integrity,
        FileEnd.cancelled => VoiceDownloadFailure.cancelled,
        FileEnd.unreachable || FileEnd.failed => VoiceDownloadFailure.network,
      };
      if (failure != null) throw VoiceDownloadException(failure);
    } finally {
      unawaited(events.cancel());
    }
  }

  static String _key(AdhanVoice voice) => '$_name-${voice.id}';

  Future<String> _start(AdhanVoice voice, AdhanFile from) async {
    try {
      await downloads.requestNotifications();
    } on Object catch (error) {
      AppLogger.debug('Adhan: no notification (${error.runtimeType})');
    }
    CheckedFile checked(AdhanFile file) => (
      url: Uri.parse(file.url),
      path: _path(voice, file),
      sha256: file.sha256,
    );
    final words = await notice();
    const headers = {'User-Agent': HttpVoiceFetcher.userAgent};
    final ids = await downloads.start(
      _group,
      [checked(from)],
      words,
      headers: headers,
    );
    final id = ids[_path(voice, from)]!;
    await wanted.keep(
      Wanted(
        key: _key(voice),
        group: _group,
        files: [
          [for (final file in voice.files) checked(file)],
        ],
        notice: words,
        headers: headers,
        ids: [id],
        // By its address: `files` makes new objects each time.
        round: voice.files.indexWhere((f) => f.url == from.url) + 1,
      ),
    );
    return id;
  }

  @override
  Future<void> delete(AdhanVoice voice) async {
    await wanted.forget(_key(voice));
    for (final from in voice.files) {
      final file = await _file(voice, from);
      if (await file.exists()) await file.delete();
    }
  }
}
