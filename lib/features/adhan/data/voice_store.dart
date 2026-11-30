import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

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

  /// Completes when [cancel] is called, so a download waiting on a stalled
  /// connection stops at once rather than at its next chunk.
  Future<void> get whenCancelled => _cancelled.future;

  /// Stops the download now.
  void cancel() {
    if (!_cancelled.isCompleted) _cancelled.complete();
  }
}

/// Opens the bytes of a file on the network. Tests replace it.
abstract interface class VoiceFetcher {
  /// Streams the body of [url].
  Stream<List<int>> open(Uri url);

  /// Whether [url] answers with a file, asked briefly.
  Future<bool> reachable(Uri url);
}

/// Fetches with `dart:io`, naming the app so the host can tell who asks.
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

  /// How long the server may take to answer a request.
  static const Duration _answerTimeout = Duration(seconds: 15);

  /// Streams the body of [url]. Cancelling the subscription closes the
  /// connection at once, even while the server has not answered yet. Every
  /// failure to reach the file (refused, a broken TLS handshake, no answer)
  /// is a [VoiceDownloadException] of [VoiceDownloadFailure.network].
  @override
  Stream<List<int>> open(Uri url) {
    final client = HttpClient()
      ..userAgent = userAgent
      ..connectionTimeout = _answerTimeout;
    StreamSubscription<List<int>>? body;
    late final StreamController<List<int>> controller;
    void fail(Object error) {
      if (controller.isClosed) return;
      controller
        ..addError(_failureOf(error))
        ..close();
    }

    controller = StreamController<List<int>>(
      onListen: () async {
        try {
          final request = await client.getUrl(url);
          final response = await request.close().timeout(_answerTimeout);
          if (controller.isClosed) return;
          if (response.statusCode != HttpStatus.ok) {
            await response.drain<void>().catchError((Object _) {});
            final busy =
                response.statusCode == HttpStatus.tooManyRequests ||
                response.statusCode == HttpStatus.serviceUnavailable;
            fail(
              VoiceDownloadException(
                busy ? VoiceDownloadFailure.busy : VoiceDownloadFailure.network,
              ),
            );
            return;
          }
          body = response.listen(
            controller.add,
            onError: (Object error) => fail(error),
            onDone: controller.close,
            cancelOnError: true,
          );
        } on Object catch (error) {
          fail(error);
        }
      },
      onCancel: () async {
        client.close(force: true);
        await body?.cancel();
      },
    );
    return controller.stream;
  }

  /// [error] as a download failure: anything on the way to the file is the
  /// network's.
  static VoiceDownloadException _failureOf(Object error) =>
      error is VoiceDownloadException
      ? error
      : const VoiceDownloadException(VoiceDownloadFailure.network);
}

/// The recordings kept on the phone.
abstract interface class VoiceStore {
  /// The ids among [voices] that are on the phone (and the bundled one).
  Future<Set<String>> downloaded(Iterable<AdhanVoice> voices);

  /// The saved file of [voice], or null when it is not downloaded.
  Future<File?> fileOf(AdhanVoice voice);

  /// Downloads [voice], checks its SHA-256, and keeps it. [onProgress] gets
  /// 0 to 1. Throws a [VoiceDownloadException] when it cannot.
  Future<void> download(
    AdhanVoice voice, {
    void Function(double progress)? onProgress,
    VoiceDownloadToken? token,
  });

  /// Removes the saved file of [voice].
  Future<void> delete(AdhanVoice voice);
}

/// Keeps voices as files under the app's support folder, away from the
/// backup. A file is written beside its place and moved in only once it has
/// passed the check, so a broken download never counts as downloaded.
class FileVoiceStore implements VoiceStore {
  /// Creates the store. Tests pass [directory], a fake [fetcher] and a short
  /// [idleTimeout].
  FileVoiceStore({
    this.fetcher = const HttpVoiceFetcher(),
    Future<Directory> Function()? directory,
    this.idleTimeout = const Duration(seconds: 20),
  }) : _directory = directory ?? _supportFolder;

  /// Where files come from.
  final VoiceFetcher fetcher;

  /// How long a download may go without a byte before it is given up as
  /// stalled, and the next source tried.
  final Duration idleTimeout;
  final Future<Directory> Function() _directory;

  static Future<Directory> _supportFolder() async {
    final support = await getApplicationSupportDirectory();
    return Directory('${support.path}/adhan');
  }

  /// The folder, asked of the platform once: the Adhan page looks up every
  /// voice's files when it opens.
  late final Future<Directory> _folder = _directory();

  Future<File> _file(AdhanVoice voice, AdhanFile from) async =>
      File('${(await _folder).path}/${voice.id}.${from.extension}');

  /// The saved copy of [voice], from whichever of its files it came.
  @override
  Future<File?> fileOf(AdhanVoice voice) async {
    if (voice.builtIn) return null;
    for (final from in voice.files) {
      final file = await _file(voice, from);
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

  /// Downloads [voice] from its first file, and from the next when that
  /// cannot be had or is not the file it should be (the cleaned copy not
  /// published yet, say). Throws the last failure when none works.
  @override
  Future<void> download(
    AdhanVoice voice, {
    void Function(double progress)? onProgress,
    VoiceDownloadToken? token,
  }) async {
    final files = voice.files;
    if (files.isEmpty) return;
    for (final (index, from) in files.indexed) {
      try {
        await _download(voice, from, onProgress: onProgress, token: token);
        return;
      } on VoiceDownloadException catch (error) {
        final last = index == files.length - 1;
        if (last || error.failure == VoiceDownloadFailure.cancelled) rethrow;
      }
    }
  }

  Future<void> _download(
    AdhanVoice voice,
    AdhanFile from, {
    void Function(double progress)? onProgress,
    VoiceDownloadToken? token,
  }) async {
    final target = await _file(voice, from);
    await target.parent.create(recursive: true);
    final partial = File('${target.path}.part');
    final sink = partial.openWrite();
    final digest = _DigestSink();
    final hash = sha256.startChunkedConversion(digest);
    var received = 0;
    final finished = Completer<void>();
    void end([Object? error]) {
      if (finished.isCompleted) return;
      if (error == null) {
        finished.complete();
      } else {
        finished.completeError(error);
      }
    }

    // A stream that stalls is given up after [idleTimeout], and a cancel
    // stops it at once: both used to wait for a chunk that never came.
    final subscription = fetcher
        .open(Uri.parse(from.url))
        .timeout(idleTimeout)
        .listen(
          (chunk) {
            sink.add(chunk);
            hash.add(chunk);
            received += chunk.length;
            onProgress?.call((received / from.bytes).clamp(0, 1));
          },
          onError: (Object error) => end(
            error is VoiceDownloadException
                ? error
                : const VoiceDownloadException(VoiceDownloadFailure.network),
          ),
          onDone: end,
          cancelOnError: true,
        );
    if (token != null) {
      unawaited(
        token.whenCancelled.then(
          (_) =>
              end(const VoiceDownloadException(VoiceDownloadFailure.cancelled)),
        ),
      );
    }
    try {
      if (token?.isCancelled ?? false) {
        end(const VoiceDownloadException(VoiceDownloadFailure.cancelled));
      }
      await finished.future;
      hash.close();
      await sink.close();
      if (digest.value.toString() != from.sha256) {
        throw const VoiceDownloadException(VoiceDownloadFailure.integrity);
      }
      await partial.rename(target.path);
    } on Object {
      // Not waited for: a connection still opening must not hold the answer.
      unawaited(subscription.cancel());
      await sink.close().catchError((Object _) {});
      if (await partial.exists()) await partial.delete();
      rethrow;
    }
  }

  @override
  Future<void> delete(AdhanVoice voice) async {
    for (final from in voice.files) {
      final file = await _file(voice, from);
      if (await file.exists()) await file.delete();
    }
  }
}

/// Receives the one digest a chunked hash produces.
class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
