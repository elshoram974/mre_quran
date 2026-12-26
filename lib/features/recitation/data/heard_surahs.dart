import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/kept_parts.dart';
import '../domain/reciter.dart';
import 'ayah_clip_url.dart';
import 'duration_table.dart';
import 'heard_audio.dart';
import 'surah_timings_source.dart';

/// One surah of one reciter of which something heard is on the phone.
typedef HeardSurah = ({
  String reciterId,
  int surah,
  List<KeptPart> parts,
  bool whole,
  DateTime lastUsed,
});

/// What [heardSurahsOf] works from: all of it can be sent to another isolate.
typedef HeardJob = ({
  List<HeardRecording> recordings,
  List<Reciter> reciters,
  Map<String, Uint8List> timings,
  Map<String, DurationTable> durations,
});

/// Gathers the files of the app that [recordings] need: the timing table and
/// the lengths of each reciter heard, unread.
Future<HeardJob> heardJob({
  required List<HeardRecording> recordings,
  required List<Reciter> reciters,
  required Future<DurationTable?> Function(Reciter reciter) durationsOf,
  AssetBundle? bundle,
}) async {
  // The folder of a recording names its reciter, so only the folders of each
  // reciter's two addresses are built on this thread, not every surah's.
  final folders = {
    for (final recording in recordings) _folderOf(recording.url),
  };
  final timings = <String, Uint8List>{};
  final durations = <String, DurationTable>{};
  for (final reciter in reciters) {
    final first = surahRecordingUri(reciter, 1);
    final mirror = surahMirrorUri(first);
    if (!folders.contains(_folderOf(first)) &&
        (mirror == null || !folders.contains(_folderOf(mirror)))) {
      continue;
    }
    try {
      timings[reciter.id] = await surahTimingsBytes(reciter, bundle: bundle);
      final table = await durationsOf(reciter);
      if (table != null) durations[reciter.id] = table;
    } on Object {
      // Left out: named as failed by the work that misses it.
    }
  }
  return (
    recordings: recordings,
    reciters: reciters,
    timings: timings,
    durations: durations,
  );
}

String _folderOf(Uri url) {
  final path = url.path;
  return path.substring(0, path.lastIndexOf('/'));
}

/// [heardSurahsOf] [job], as work that holds nothing else, so that it can be
/// sent to another isolate.
({List<HeardSurah> surahs, List<String> failed}) Function() heardSurahsWork(
  HeardJob job,
) =>
    () => heardSurahsOf(job);

/// The surahs [job]'s recordings are of, the last heard first, and the
/// reciters whose table could not be read. The two addresses of a file count
/// as one.
({List<HeardSurah> surahs, List<String> failed}) heardSurahsOf(HeardJob job) {
  final owners = <Uri, (Reciter, int)>{};
  for (final reciter in job.reciters) {
    if (!job.timings.containsKey(reciter.id)) continue;
    for (var surah = 1; surah <= 114; surah++) {
      final own = surahRecordingUri(reciter, surah);
      owners[own] = (reciter, surah);
      final mirror = surahMirrorUri(own);
      if (mirror != null) owners[mirror] = (reciter, surah);
    }
  }
  final grouped = <Reciter, Map<int, List<HeardRecording>>>{};
  for (final recording in job.recordings) {
    final owner = owners[recording.url];
    if (owner == null) continue;
    final (reciter, surah) = owner;
    ((grouped[reciter] ??= {})[surah] ??= []).add(recording);
  }
  final found = <HeardSurah>[];
  final failed = <String>[];
  for (final MapEntry(key: reciter, value: surahs) in grouped.entries) {
    try {
      final timings = parseSurahTimings(reciter, job.timings[reciter.id]!);
      for (final MapEntry(key: surah, value: files) in surahs.entries) {
        final parts = KeptParts.of(
          ranges: [for (final file in files) ...file.ranges],
          length: files.map((file) => file.length).nonNulls.firstOrNull,
          kbps: reciter.recording?.kbps ?? reciter.kbps,
          timings: timings,
          duration: job.durations[reciter.id]?.surah(surah),
          surah: surah,
        );
        if (parts.isEmpty) continue;
        found.add((
          reciterId: reciter.id,
          surah: surah,
          parts: parts,
          whole: files.any((file) => file.complete),
          lastUsed: files
              .map((file) => file.lastUsed)
              .reduce((a, b) => a.isAfter(b) ? a : b),
        ));
      }
    } on Object {
      failed.add(reciter.id);
    }
  }
  found.sort((a, b) => b.lastUsed.compareTo(a.lastUsed));
  return (surahs: found, failed: failed);
}
