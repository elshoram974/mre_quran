import 'dart:async';

import 'audio_host_health.dart';
import 'ayah_audio_fetcher.dart';
import 'ayah_clip_url.dart';

/// Fetches a recording from its address. Only when [mirrorsOn] says so and
/// that host fails this very request, the same reciter's mirrors are asked in
/// turn (D-135).
class FallbackAyahAudioFetcher implements AyahAudioFetcher {
  /// Creates the fetcher over [_inner]. Tests pass [candidates] and a short
  /// [attemptTimeout].
  FallbackAyahAudioFetcher(
    this._inner,
    this._health, {
    required this.mirrorsOn,
    required this.online,
    this.candidates = clipUriCandidates,
    this.attemptTimeout = const Duration(seconds: 8),
  });

  /// The smallest answer taken for a recording; the shortest ayah is several
  /// times larger.
  static const int minBytes = 1024;

  final AyahAudioFetcher _inner;
  final AudioHostHealth _health;

  /// The remote switch, asked at each request.
  final bool Function() mirrorsOn;

  /// Whether the phone has a connection.
  final Future<bool> Function() online;

  /// Every address of the recording at a given address, its own first.
  final List<Uri> Function(Uri url) candidates;

  /// How long a host may take to answer while another is still to be tried.
  /// The store gives up on the whole opening after 20 seconds.
  final Duration attemptTimeout;

  @override
  Future<AyahAudioResponse> open(Uri url, {AyahAudioToken? token}) async {
    const cancelled = AyahAudioException(AyahAudioFailure.cancelled);
    if (token?.isCancelled ?? false) throw cancelled;
    final mirrors = mirrorsOn() ? candidates(url).sublist(1) : const <Uri>[];
    // A missing file is only reported when every host said so.
    AyahAudioFailure? failure;
    try {
      return await _attempt(url, token, last: mirrors.isEmpty);
    } on AyahAudioException catch (e) {
      if (token?.isCancelled ?? false) throw cancelled;
      if (mirrors.isEmpty || !await _hostFailed(e)) rethrow;
      if (e.failure != AyahAudioFailure.notFound) failure = e.failure;
    }
    final ordered = _health.order(mirrors);
    for (final (index, mirror) in ordered.indexed) {
      // The switch may have been turned off meanwhile.
      if (!mirrorsOn()) break;
      if (token?.isCancelled ?? false) throw cancelled;
      try {
        final response = await _attempt(
          mirror,
          token,
          last: index == ordered.length - 1,
        );
        _health.worked(mirror);
        return response;
      } on AyahAudioException catch (e) {
        if (token?.isCancelled ?? false) throw cancelled;
        if (e.failure != AyahAudioFailure.notFound) {
          _health.failed(mirror);
          failure = e.failure;
        }
      }
    }
    throw AyahAudioException(failure ?? AyahAudioFailure.notFound);
  }

  /// Whether the first host failed in a way a mirror answers for: a missing
  /// file, a server error, or no way to reach it though the phone is online.
  Future<bool> _hostFailed(AyahAudioException e) async {
    final status = e.status;
    if (status != null) return status == 404 || status >= 500;
    return e.failure == AyahAudioFailure.network && await online();
  }

  Future<AyahAudioResponse> _attempt(
    Uri url,
    AyahAudioToken? token, {
    required bool last,
  }) async {
    final attempt = AyahAudioToken();
    unawaited(token?.whenCancelled.then((_) => attempt.cancel()));
    var opening = _inner.open(url, token: attempt);
    if (!last) {
      opening = opening.timeout(
        attemptTimeout,
        onTimeout: () {
          attempt.cancel();
          throw const AyahAudioException(AyahAudioFailure.network);
        },
      );
    }
    final response = await opening;
    final length = response.contentLength;
    // A parked domain or a sign-in page answers 200 with something else.
    if (!isRecording(response.contentType) ||
        (length != null && length < minBytes)) {
      await response.body.listen(null).cancel();
      throw const AyahAudioException(AyahAudioFailure.integrity);
    }
    return response;
  }

  /// Whether a Content-Type may be a recording: not a page or a message.
  static bool isRecording(String? contentType) {
    final type = contentType?.toLowerCase() ?? '';
    return !type.contains('html') &&
        !type.contains('json') &&
        !type.contains('xml');
  }
}
