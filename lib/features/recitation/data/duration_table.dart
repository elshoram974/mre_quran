import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import '../../../core/assets/app_assets.dart';
import '../domain/reciter.dart';
import 'ayah_clip_url.dart';
import 'duration_tables.dart';

/// The measured lengths of one reciter's recordings, known before they are
/// heard (D-229). Made by `tool/build_audio_durations.py`: for a reciter with
/// a file for each ayah, 6236 little-endian `uint16` in [ayahUnit]s, in Mushaf
/// order; for one with a recording for each surah, 114 `uint32` in
/// milliseconds. Zero is a length not known.
class DurationTable {
  /// Reads [bytes]; [surahs] when the lengths are of whole surahs.
  DurationTable(Uint8List bytes, {required this.surahs})
    : _data = ByteData.sublistView(bytes) {
    final expected = surahs ? 114 * 4 : 6236 * 2;
    if (bytes.length != expected) {
      throw FormatException('a duration table of ${bytes.length} bytes');
    }
  }

  /// The unit of an ayah's length.
  static const Duration ayahUnit = Duration(milliseconds: 20);

  /// Whether the lengths are of whole surahs.
  final bool surahs;

  final ByteData _data;

  /// The length of the file of [surah]:[ayah] (Hafs numbering), or null.
  Duration? ayah(int surah, int ayah) {
    // Surah 0 is where a reciter's own basmala file is kept.
    if (surahs || surah < 1) return null;
    final index = ayahNumberInMushaf(surah, ayah) - 1;
    final units = _data.getUint16(index * 2, Endian.little);
    return units == 0 ? null : ayahUnit * units;
  }

  /// The length of the recording of [surah], or null.
  Duration? surah(int surah) {
    if (!surahs) return null;
    final ms = _data.getUint32((surah - 1) * 4, Endian.little);
    return ms == 0 ? null : Duration(milliseconds: ms);
  }
}

/// Reads the bundled lengths of [reciter]'s recordings, null when none ship,
/// and refuses a file whose SHA-256 is not the one listed for it.
Future<DurationTable?> readDurationTable(
  Reciter reciter, {
  AssetBundle? bundle,
}) async {
  final checksum = durationTableSha256[reciter.id];
  if (checksum == null) return null;
  final asset = AppAssets.audioDurations(reciter.id);
  final data = await (bundle ?? rootBundle).load(asset);
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  if (sha256.convert(bytes).toString() != checksum) {
    throw StateError('$asset does not match its checksum');
  }
  return DurationTable(bytes, surahs: reciter.isSurahRecording);
}
