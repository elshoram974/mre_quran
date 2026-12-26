import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import '../../../core/diagnostics/app_logger.dart';
import 'heard_file.dart';

/// A host's answer to a request for part of a recording.
typedef PartResponse = ({int offset, int? length, Stream<List<int>> body});

/// Asks a host for [url] from byte [start] to byte [end], not included, or to
/// its end.
typedef PartOpener = Future<PartResponse> Function(
  Uri url,
  int start,
  int? end,
);

/// Plays a recording while keeping what is heard of it (D-252).
///
/// The player is given an address on the phone itself. What it asks for comes
/// from what is kept, and from the host for the rest, which is kept as it
/// passes. So any second once heard is on the phone, wherever listening began.
class HeardProxy {
  /// Creates the proxy. [open] is for tests that stand in for the host.
  HeardProxy({PartOpener? open, this.onSaved}) : _open = open ?? openPart;

  /// Told when a recording became whole and was saved.
  final void Function()? onSaved;

  final PartOpener _open;

  /// How much passes between two notes of what is kept.
  static const int _noteEvery = 512 * 1024;

  final Map<String, ({Uri url, File target})> _recordings =
      <String, ({Uri url, File target})>{};
  final Map<String, HeardFile> _files = <String, HeardFile>{};
  Future<HttpServer>? _server;

  /// The address to play [url] from, keeping it as [target].
  Future<Uri> addressOf(Uri url, File target) async {
    final server = await (_server ??= _start());
    final key = '${_recordings.length}';
    _recordings[key] = (url: url, target: target);
    return Uri(
      scheme: 'http',
      host: server.address.address,
      port: server.port,
      path: '/$key.mp3',
    );
  }

  /// Stops serving.
  Future<void> close() async => (await _server)?.close(force: true);

  Future<HttpServer> _start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) => unawaited(_serve(request)));
    return server;
  }

  Future<HeardFile> _fileOf(File target) async {
    final open = _files[target.path];
    // Removed by the person or the cap since: nothing of it is kept now.
    if (open != null &&
        (open.ranges.runs.isEmpty ||
            await File('${target.path}${HeardFile.suffix}').exists() ||
            (open.isComplete && await target.exists()))) {
      return open;
    }
    return _files[target.path] = await HeardFile.open(target);
  }

  Future<void> _serve(HttpRequest request) async {
    final response = request.response;
    final key = request.uri.pathSegments.lastOrNull?.split('.').first;
    final recording = _recordings[key];
    if (recording == null) {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return;
    }
    try {
      final (first, last) = _rangeOf(request);
      final file = await _fileOf(recording.target);
      PartResponse? opened;
      if (file.length == null) {
        opened = await _open(recording.url, first, last);
        file.length = opened.length;
      }
      final length = file.length;
      final end = math.min(last ?? length ?? -1, length ?? -1);
      if (length == null) {
        // A host that says no size cannot be kept in parts: pass it on.
        await response.addStream(opened!.body);
        await response.close();
        return;
      }
      if (first >= length) {
        response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        await response.close();
        return;
      }
      response
        ..bufferOutput = false
        ..statusCode = request.headers.value(HttpHeaders.rangeHeader) == null
            ? HttpStatus.ok
            : HttpStatus.partialContent
        ..contentLength = end - first;
      response.headers
        ..contentType = ContentType('audio', 'mpeg')
        ..set(HttpHeaders.acceptRangesHeader, 'bytes');
      if (response.statusCode == HttpStatus.partialContent) {
        response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $first-${end - 1}/$length',
        );
      }
      await response.addStream(_body(recording.url, file, first, end, opened));
      await response.close();
    } on Object catch (e) {
      // The player went away, or the host did: it asks again if it wants to.
      AppLogger.debug('Recitation: proxy stopped (${e.runtimeType})');
      try {
        response.statusCode = HttpStatus.badGateway;
      } on StateError {
        // Already answering: the connection is cut short instead.
      }
      await response.close().catchError((Object _) {});
    }
  }

  static (int, int?) _rangeOf(HttpRequest request) {
    final range = request.headers.value(HttpHeaders.rangeHeader);
    final match = RegExp(r'^bytes=(\d+)-(\d*)$').firstMatch(range ?? '');
    if (match == null) return (0, null);
    final last = int.tryParse(match[2]!);
    return (int.parse(match[1]!), last == null ? null : last + 1);
  }

  /// The bytes from [start] to [end]: kept ones from the phone, the rest from
  /// the host, kept on the way.
  Stream<List<int>> _body(
    Uri url,
    HeardFile file,
    int start,
    int end,
    PartResponse? opened,
  ) async* {
    var at = start;
    var unnoted = 0;
    var first = opened;
    try {
      while (at < end) {
        final held = math.min(file.ranges.heldUpTo(at), end);
        if (held > at) {
          await for (final chunk in file.read(at, held)) {
            yield chunk;
            at += chunk.length;
          }
          continue;
        }
        final until = math.min(file.ranges.nextAfter(at) ?? end, end);
        final part = first?.offset == at ? first! : await _open(url, at, until);
        first = null;
        if (part.offset != at) {
          throw const HttpException('the host ignored the range');
        }
        final before = at;
        await for (var chunk in part.body) {
          if (at + chunk.length > until) chunk = chunk.sublist(0, until - at);
          await file.write(at, chunk);
          yield chunk;
          at += chunk.length;
          unnoted += chunk.length;
          if (unnoted >= _noteEvery) {
            unnoted = 0;
            if (await file.flush()) onSaved?.call();
          }
          if (at >= until) break;
        }
        if (at == before) throw const HttpException('the host sent nothing');
      }
    } finally {
      // Reached when the player stops listening too.
      if (await file.flush()) onSaved?.call();
    }
  }

  /// Asks the host over HTTP with a `Range` header.
  static Future<PartResponse> openPart(Uri url, int start, int? end) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(url);
      request.headers.set(
        HttpHeaders.rangeHeader,
        'bytes=$start-${end == null ? '' : end - 1}',
      );
      final response = await request.close();
      final total = RegExp(r'/(\d+)$').firstMatch(
        response.headers.value(HttpHeaders.contentRangeHeader) ?? '',
      );
      final partial = response.statusCode == HttpStatus.partialContent;
      if (!partial && response.statusCode != HttpStatus.ok) {
        throw HttpException('status ${response.statusCode}');
      }
      return (
        offset: partial ? start : 0,
        length: partial
            ? int.tryParse(total?[1] ?? '')
            : (response.contentLength < 0 ? null : response.contentLength),
        body: response.timeout(const Duration(seconds: 20)),
      );
    } finally {
      // Lets the connection in use finish, and frees the rest.
      client.close();
    }
  }
}
