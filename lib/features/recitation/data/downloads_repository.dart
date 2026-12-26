import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../quran_index/domain/quran_metadata.dart';
import '../domain/audio_download.dart';

/// Stores what the person asked to keep, on the device only.
abstract interface class DownloadsRepository {
  /// The saved entries; empty when there are none or they cannot be read.
  /// Never throws.
  Future<List<DownloadEntry>> load();

  /// Replaces every saved entry with [entries].
  Future<void> save(List<DownloadEntry> entries);

  /// The name of the batch the system was last handed, null once the app has
  /// taken it back.
  Future<String?> loadRequest();

  /// Keeps [request] as that name.
  Future<void> saveRequest(String? request);
}

/// SharedPreferences-backed [DownloadsRepository]: one JSON string.
class LocalDownloadsRepository implements DownloadsRepository {
  /// Creates the repository; [preferences] is made when first used.
  LocalDownloadsRepository([this._preferences]);

  SharedPreferencesAsync? _preferences;
  static const String _key = 'recitation.downloads';
  static const String _requestKey = 'recitation.downloads.request';

  @override
  Future<String?> loadRequest() async {
    try {
      return await _store.getString(_requestKey);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> saveRequest(String? request) => request == null
      ? _store.remove(_requestKey)
      : _store.setString(_requestKey, request);

  SharedPreferencesAsync get _store =>
      _preferences ??= SharedPreferencesAsync();

  @override
  Future<List<DownloadEntry>> load() async {
    try {
      final raw = await _store.getString(_key);
      return raw == null ? <DownloadEntry>[] : decode(raw);
    } on Object {
      return <DownloadEntry>[];
    }
  }

  @override
  Future<void> save(List<DownloadEntry> entries) =>
      _store.setString(_key, encode(entries));

  /// The JSON text of [entries].
  static String encode(List<DownloadEntry> entries) => jsonEncode([
    for (final e in entries)
      {
        'id': e.id,
        'reciter': e.reciterId,
        'fs': e.from.surah,
        'fa': e.from.ayah,
        'ts': e.to.surah,
        'ta': e.to.ayah,
        'ms': e.createdAt.millisecondsSinceEpoch,
        'paused': e.paused,
        'clips': e.ayahClips,
      },
  ]);

  /// The entries in [raw]; what cannot be read is dropped.
  static List<DownloadEntry> decode(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! List) return <DownloadEntry>[];
      return [
        for (final item in json)
          if (item
              case {
                'id': final String id,
                'reciter': final String reciter,
                'fs': final int fs,
                'fa': final int fa,
                'ts': final int ts,
                'ta': final int ta,
              }
              when fs >= 1 && fs <= ts && ts <= 114 && fa >= 1 && ta >= 1)
            DownloadEntry(
              id: id,
              reciterId: reciter,
              from: AyahRef(fs, fa),
              to: AyahRef(ts, ta),
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                switch (item['ms']) {
                  final int ms => ms,
                  _ => 0,
                },
              ),
              paused: item['paused'] == true,
              // Kept before this was written: a file for each ayah.
              ayahClips: item['clips'] != false,
            ),
      ];
    } on FormatException {
      return <DownloadEntry>[];
    }
  }
}
