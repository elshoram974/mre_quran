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
}) async => parseSurahTimings(
  reciter,
  await surahTimingsBytes(reciter, bundle: bundle),
);

/// The bundled file of [reciter]'s start times, unread. Throws a [StateError]
/// when the reciter has none.
Future<Uint8List> surahTimingsBytes(
  Reciter reciter, {
  AssetBundle? bundle,
}) async {
  if (reciter.recording == null) {
    throw StateError('${reciter.id} has no surah recordings');
  }
  final data = await (bundle ?? rootBundle).load(
    AppAssets.surahTimings(reciter.id),
  );
  return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

/// The start times in [bytes], the file [surahTimingsBytes] gave for
/// [reciter]. Needs no Flutter binding, so it runs in any isolate.
SurahTimings parseSurahTimings(Reciter reciter, Uint8List bytes) {
  final asset = AppAssets.surahTimings(reciter.id);
  if (sha256.convert(bytes).toString() != reciter.recording?.timingsSha256) {
    throw StateError('$asset does not match its checksum');
  }
  return SurahTimings.parse(utf8.decode(bytes))
      .corrected(TimingFixes.of(reciter.id));
}
