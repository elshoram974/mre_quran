import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../domain/kept_parts.dart';

/// What is kept of one recording that was streamed.
typedef HeardRecording = ({
  Uri url,
  int bytes,
  bool complete,
  DateTime lastUsed,
  List<ByteRange> ranges,
  int? length,
});

/// What the player keeps of the surah recordings it streams: the parts that
/// were heard, wherever listening began (D-256). The player reads them from
/// the phone the next time, and asks the network only for the rest.
abstract interface class HeardAudio {
  /// Turns it on, keeping at most [capBytes] (0 for no cap), or changes the
  /// cap. Past it, what was heard longest ago goes. With [keep] false nothing
  /// new is kept, and what is there still plays.
  Future<void> configure(int capBytes, {required bool keep});

  /// Everything kept.
  Future<List<HeardRecording>> recordings();

  /// The bytes free on the phone, or null when that cannot be told.
  Future<int?> freeBytes();

  /// Forgets what is kept of [url], unless it is playing.
  Future<void> remove(Uri url);

  /// Forgets all of it but what is playing.
  Future<void> clear();
}

/// [HeardAudio] kept by the player itself. Where the player has no such cache
/// every call does nothing: the recitation still plays.
class PlayerHeardAudio implements HeardAudio {
  /// Creates it; [choice] reads the limit the person set and whether what is
  /// heard is to be kept.
  PlayerHeardAudio({required this._choice});

  final Future<({int capBytes, bool keep})> Function() _choice;

  /// Done once the player knows what it keeps: until then it lists and
  /// removes nothing, though what was heard before is on the phone.
  Future<void>? _opened;

  /// Nothing more is kept while the phone has less than this free.
  static const int minFreeBytes = 200 * 1024 * 1024;

  /// More free space than any phone has: asked for, nothing new is stored.
  static const int _keepNothing = 1 << 60;

  /// The cap given to the player when the person set none.
  static const int _noCap = 1 << 50;

  /// Only surah recordings are kept this way: an ayah's file is saved by the
  /// app itself.
  static const List<String> _kept = [
    AppConfig.surahRecordingBase,
    AppConfig.hostedRecordingBase,
    AppConfig.recitationMirrorBase,
    '${AppConfig.mediaFallbackBase}recitations/',
  ];

  Future<void> _open() => _opened ??= () async {
    var choice = (capBytes: 0, keep: true);
    try {
      choice = await _choice();
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Recitation: the space limit was not read');
    }
    await _configure(choice.capBytes, keep: choice.keep);
  }();

  @override
  Future<void> configure(int capBytes, {required bool keep}) =>
      _opened = _configure(capBytes, keep: keep);

  Future<void> _configure(int capBytes, {required bool keep}) => _try(
    'open',
    () => StreamAudioCache.configure(
      maxBytes: capBytes > 0 ? capBytes : _noCap,
      minFreeBytes: keep ? minFreeBytes : _keepNothing,
      only: _kept,
    ),
    null,
  );

  @override
  Future<List<HeardRecording>> recordings() => _try('list', () async {
    await _open();
    final entries = await StreamAudioCache.entries();
    return <HeardRecording>[
      for (final e in entries)
        (
          url: Uri.parse(e.url),
          bytes: e.bytes,
          complete: e.complete,
          lastUsed: e.lastUsed,
          ranges: e.ranges,
          length: e.length,
        ),
    ];
  }, const <HeardRecording>[]);

  @override
  Future<int?> freeBytes() =>
      _try('free space', StreamAudioCache.freeBytes, null);

  @override
  Future<void> remove(Uri url) => _try('remove', () async {
    await _open();
    await StreamAudioCache.remove('$url');
  }, null);

  @override
  Future<void> clear() => _try('clear', () async {
    await _open();
    await StreamAudioCache.clear();
  }, null);

  /// Runs [action], giving [otherwise] when the platform cannot: the cache is
  /// a help, so a failure is only noted.
  static Future<T> _try<T>(
    String what,
    Future<T> Function() action,
    T otherwise,
  ) async {
    try {
      return await action();
    } on MissingPluginException {
      // Nothing is kept on this platform.
    } on PlatformException catch (e) {
      AppLogger.debug('Recitation: heard audio, $what failed (${e.code})');
    }
    return otherwise;
  }
}
