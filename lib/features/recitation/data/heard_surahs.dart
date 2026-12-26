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
  Map<String, (Object, StackTrace)> unloaded,
});

/// Gathers the files of the app that [recordings] need: the timing table and
/// the lengths of each reciter heard, unread.
Future<HeardJob> heardJob({
  required List<HeardRecording> recordings,
  required List<Reciter> reciters,
  required Future<DurationTable?> Function(Reciter reciter) durationsOf,
  AssetBundle? bundle,
}) async {
  // The folder of a recording names its reciter, so only the folders a
  // reciter's recordings can be in are built on this thread, not every
  // surah's address.
  final folders = {
    for (final recording in recordings) _folderOf(recording.url),
  };
  final timings = <String, Uint8List>{};
  final durations = <String, DurationTable>{};
  final unloaded = <String, (Object, StackTrace)>{};
  for (final reciter in reciters) {
    if (!_foldersOf(reciter).any(folders.contains)) continue;
    try {
      timings[reciter.id] = await surahTimingsBytes(reciter, bundle: bundle);
      final table = await durationsOf(reciter);
      if (table != null) durations[reciter.id] = table;
    } on Object catch (e, s) {
      unloaded[reciter.id] = (e, s);
    }
  }
  return (
    recordings: recordings,
    reciters: reciters,
    timings: timings,
    durations: durations,
    unloaded: unloaded,
  );
}

/// The folders [reciter]'s recordings are in: that of most surahs, that of each
/// surah the app hosts itself, and the second address of each.
Iterable<String> _foldersOf(Reciter reciter) sync* {
  for (final surah in [1, ...?reciter.recording?.hosted.keys]) {
    final own = surahRecordingUri(reciter, surah);
    yield _folderOf(own);
    final mirror = surahMirrorUri(own);
    if (mirror != null) yield _folderOf(mirror);
  }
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
/// reciters whose timing table does not read as one. The two addresses of a file count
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
          kbps: reciter.kbpsOf(surah),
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
