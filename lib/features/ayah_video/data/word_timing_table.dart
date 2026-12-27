import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import '../../../core/assets/app_assets.dart';
import '../../recitation/data/ayah_clip_url.dart';
import '../domain/word_times.dart';
import 'word_timing_checksums.dart';

/// When each word is said in one reciter's recordings of the ayahs. Made by
/// `tool/build_word_timings.py`, which describes the file.
class WordTimingTable {
  /// Reads [bytes].
  factory WordTimingTable(Uint8List bytes) {
    final offsets = Uint32List(_ayahs);
    var at = 0;
    for (var i = 0; i < _ayahs; i++) {
      offsets[i] = at;
      final words = bytes[at++];
      if (words == 0) continue;
      for (var left = words + 1; left > 0; at++) {
        if (bytes[at] < 128) left--;
      }
    }
    if (at != bytes.length) {
      throw FormatException('a word timing table of ${bytes.length} bytes');
    }
    return WordTimingTable._(bytes, offsets);
  }

  const WordTimingTable._(this._bytes, this._offsets);

  static const int _ayahs = 6236;

  final Uint8List _bytes;
  final Uint32List _offsets;

  /// The times of [surah]:[ayah] (Hafs numbering) as its file says it, or
  /// null when they are not known.
  WordTimes? ayah(int surah, int ayah) {
    var at = _offsets[ayahNumberInMushaf(surah, ayah) - 1];
    final words = _bytes[at++];
    if (words == 0) return null;
    var time = 0;
    final times = <int>[];
    for (var i = 0; i <= words; i++) {
      var step = 0;
      for (var shift = 0; ; shift += 7) {
        final byte = _bytes[at++];
        step |= (byte & 127) << shift;
        if (byte < 128) break;
      }
      time += step;
      times.add(time * 10);
    }
    return WordTimes(times.sublist(0, words), times.last);
  }
}

/// Reads the word times of the reciter with id [reciterId]; null when none
/// ship. Refuses a file whose SHA-256 is not the one listed for it.
Future<WordTimingTable?> readWordTimings(
  String reciterId, {
  AssetBundle? bundle,
}) async {
  final checksum = wordTimingSha256[reciterId];
  if (checksum == null) return null;
  final asset = AppAssets.wordTimings(reciterId);
  final data = await (bundle ?? rootBundle).load(asset);
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  if (sha256.convert(bytes).toString() != checksum) {
    throw StateError('$asset does not match its checksum');
  }
  return WordTimingTable(bytes);
}
