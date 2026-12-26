import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import '../../../core/assets/app_assets.dart';
import '../domain/reciter.dart';
import '../domain/surah_timings.dart';
import 'timing_fixes.dart';

/// Reads the bundled start times of the ayahs of [reciter], whose recordings
/// are one for each surah, and refuses a file whose SHA-256 is not the one
/// the catalogue holds. Throws a [StateError] when the reciter has none.
Future<SurahTimings> readSurahTimings(
  Reciter reciter, {
  AssetBundle? bundle,
}) async {
  final recording = reciter.recording;
  if (recording == null) {
    throw StateError('${reciter.id} has no surah recordings');
  }
  final asset = AppAssets.surahTimings(reciter.id);
  final data = await (bundle ?? rootBundle).load(asset);
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  if (sha256.convert(bytes).toString() != recording.timingsSha256) {
    throw StateError('$asset does not match its checksum');
  }
  return SurahTimings.parse(utf8.decode(bytes))
      .corrected(TimingFixes.of(reciter.id));
}
