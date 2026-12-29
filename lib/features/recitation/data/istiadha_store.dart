import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../domain/reciter.dart';
import 'ayah_audio_fetcher.dart';
import 'istiadha_clips.dart';

/// Keeps the few isti'adha recordings, apart from the recitation itself, so
/// that they are never counted among what the person saved (D-295).
class IstiadhaStore {
  /// Creates the store over [fetcher]. Tests pass [directory] and a short
  /// [timeout].
  IstiadhaStore({
    required this.fetcher,
    this._directory = _supportFolder,
    this.timeout = const Duration(seconds: 4),
  });

  /// Where the recordings come from.
  final AyahAudioFetcher fetcher;

  /// How long a recitation waits for the recording before it goes on with a
  /// silence instead.
  final Duration timeout;

  final Future<Directory> Function() _directory;

  /// Fetches under way, so that askers share one.
  final Map<String, Future<String?>> _fetching = <String, Future<String?>>{};

  /// How long the silence that stands in for a recording lasts.
  static const Duration silence = Duration(milliseconds: 1500);

  static Future<Directory> _supportFolder() async {
    final support = await getApplicationSupportDirectory();
    return Directory('${support.path}/recitation_istiadha');
  }

  /// The file to play before a passage of [reciter]: the isti'adha, else,
  /// when it cannot be had, a silence, so that two passages are never heard
  /// as one. Null only when no file can be written at all.
  Future<String?> fileFor(Reciter reciter) async {
    try {
      final path = await _clip(IstiadhaClips.of(reciter))
          .timeout(timeout, onTimeout: () => null);
      return path ?? await _silenceFile();
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Recitation has no separator');
      return null;
    }
  }

  /// Fetches the recordings of [reciters] ahead of being needed, so that they
  /// are there without a connection.
  Future<void> prefetch(Iterable<Reciter> reciters) async {
    for (final clip in {for (final r in reciters) IstiadhaClips.of(r)}) {
      try {
        await _clip(clip);
      } on Object catch (e, s) {
        AppLogger.recovered(e, s, 'Recitation could not keep the isti’adha');
      }
    }
  }

  /// The saved file of [clip], fetched first when it is not there; null when
  /// it cannot be had.
  Future<String?> _clip(IstiadhaClip clip) =>
      _fetching[clip.folder] ??= _fetch(clip).whenComplete(() {
        _fetching.remove(clip.folder);
      });

  Future<String?> _fetch(IstiadhaClip clip) async {
    final folder = await _directory();
    final file = File('${folder.path}/${clip.folder}.mp3');
    if (file.existsSync()) return file.path;
    final token = AyahAudioToken();
    final List<int> bytes;
    try {
      final response = await fetcher.open(clip.uri, token: token);
      bytes = [
        await for (final chunk in response.body.timeout(
          const Duration(seconds: 20),
        ))
          ...chunk,
      ];
    } on Object catch (e) {
      token.cancel();
      AppLogger.debug('Recitation: no isti’adha yet (${e.runtimeType})');
      return null;
    }
    if (sha256.convert(bytes).toString() != clip.sha256) {
      AppLogger.debug('Recitation: the isti’adha is not the listed file');
      return null;
    }
    await folder.create(recursive: true);
    final part = File('${file.path}.part');
    await part.writeAsBytes(bytes, flush: true);
    await part.rename(file.path);
    return file.path;
  }

  Future<String> _silenceFile() async {
    final folder = await _directory();
    final file = File('${folder.path}/silence.wav');
    if (!file.existsSync()) {
      await folder.create(recursive: true);
      final part = File('${file.path}.part');
      await part.writeAsBytes(silentWav(silence), flush: true);
      await part.rename(file.path);
    }
    return file.path;
  }

  /// A WAV file of [length] of silence: 8 kHz, one channel, 16 bits.
  static Uint8List silentWav(Duration length) {
    const rate = 8000;
    final data = rate * 2 * length.inMilliseconds ~/ 1000;
    final bytes = ByteData(44 + data);
    void text(int at, String value) {
      for (var i = 0; i < value.length; i++) {
        bytes.setUint8(at + i, value.codeUnitAt(i));
      }
    }

    text(0, 'RIFF');
    bytes.setUint32(4, 36 + data, Endian.little);
    text(8, 'WAVE');
    text(12, 'fmt ');
    bytes
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little)
      ..setUint16(22, 1, Endian.little)
      ..setUint32(24, rate, Endian.little)
      ..setUint32(28, rate * 2, Endian.little)
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little);
    text(36, 'data');
    bytes.setUint32(40, data, Endian.little);
    return bytes.buffer.asUint8List();
  }
}
