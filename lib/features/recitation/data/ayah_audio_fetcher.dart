import 'dart:async';
import 'dart:io';

/// Why an ayah recording did not arrive.
enum AyahAudioFailure {
  /// The connection failed or the server refused.
  network,

  /// The server has no such file (HTTP 404).
  notFound,

  /// The server asked us to slow down (HTTP 429 or 503). Try again later.
  busy,

  /// The bytes received are not the whole file.
  integrity,

  /// The file could not be written: the phone has no room for it.
  storage,

  /// The person cancelled.
  cancelled,
}

/// An ayah recording that did not arrive.
class AyahAudioException implements Exception {
  /// Creates the exception.
  const AyahAudioException(this.failure, {this.status});

  /// The server's HTTP status, or null when it gave none.
  final int? status;

  /// Why.
  final AyahAudioFailure failure;

  @override
  String toString() => 'AyahAudioException($failure)';
}

/// Lets a download be stopped.
class AyahAudioToken {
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

/// The answer to a request for a recording.
class AyahAudioResponse {
  /// Creates the response.
  const AyahAudioResponse({
    required this.body,
    this.contentLength,
    this.contentType,
  });

  /// What the server says the bytes are, or null when it did not say.
  final String? contentType;

  /// The size the server announced, or null when it did not say. The store
  /// compares it with the bytes received to know the file is whole.
  final int? contentLength;

  /// The bytes of the file. Cancelling its subscription closes the connection.
  final Stream<List<int>> body;
}

/// Opens the bytes of a recording on the network. Tests replace it.
abstract interface class AyahAudioFetcher {
  /// Asks for [url] and completes once the server has answered with a file.
  /// Throws an [AyahAudioException] when it cannot. When [token] is cancelled
  /// the connection is closed at once, even while still opening.
  Future<AyahAudioResponse> open(Uri url, {AyahAudioToken? token});
}

/// Fetches with `dart:io`, naming the app so the host can tell who asks.
class HttpAyahAudioFetcher implements AyahAudioFetcher {
  /// Creates the fetcher.
  const HttpAyahAudioFetcher();

  /// Sent with every request, so the host can tell who asks.
  static const String userAgent =
      'MREQuran/1.0 (Quran recitation; Flutter app; only when an ayah is '
      'played or the person downloads it)';

  /// How long the server may take to connect and to answer.
  static const Duration _timeout = Duration(seconds: 15);

  /// Opens [url]. Every failure to reach the file is an
  /// [AyahAudioException]: 404 is [AyahAudioFailure.notFound], 429 and 503
  /// are [AyahAudioFailure.busy], anything else [AyahAudioFailure.network].
  @override
  Future<AyahAudioResponse> open(Uri url, {AyahAudioToken? token}) async {
    final client = HttpClient()
      ..userAgent = userAgent
      ..connectionTimeout = _timeout;
    unawaited(token?.whenCancelled.then((_) => client.close(force: true)));
    try {
      final request = await client.getUrl(url);
      final response = await request.close().timeout(_timeout);
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>().catchError((Object _) {});
        throw AyahAudioException(
          _failureOfStatus(response.statusCode),
          status: response.statusCode,
        );
      }
      return AyahAudioResponse(
        contentType: response.headers.contentType?.mimeType,
        contentLength: response.contentLength < 0
            ? null
            : response.contentLength,
        body: _body(client, response),
      );
    } on Object catch (error) {
      client.close(force: true);
      throw error is AyahAudioException
          ? error
          : const AyahAudioException(AyahAudioFailure.network);
    }
  }

  static AyahAudioFailure _failureOfStatus(int status) => switch (status) {
    HttpStatus.notFound => AyahAudioFailure.notFound,
    HttpStatus.tooManyRequests ||
    HttpStatus.serviceUnavailable => AyahAudioFailure.busy,
    _ => AyahAudioFailure.network,
  };

  /// [response] as a stream whose cancel closes the connection at once.
  static Stream<List<int>> _body(
    HttpClient client,
    HttpClientResponse response,
  ) {
    StreamSubscription<List<int>>? subscription;
    late final StreamController<List<int>> controller;
    controller = StreamController<List<int>>(
      onListen: () {
        subscription = response.listen(
          controller.add,
          onError: (Object _) {
            client.close(force: true);
            if (controller.isClosed) return;
            controller
              ..addError(const AyahAudioException(AyahAudioFailure.network))
              ..close();
          },
          onDone: () {
            client.close();
            if (!controller.isClosed) controller.close();
          },
          cancelOnError: true,
        );
      },
      onPause: () => subscription?.pause(),
      onResume: () => subscription?.resume(),
      onCancel: () async {
        client.close(force: true);
        await subscription?.cancel();
      },
    );
    return controller.stream;
  }
}
