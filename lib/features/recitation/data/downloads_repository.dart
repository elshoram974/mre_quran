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
}

/// SharedPreferences-backed [DownloadsRepository]: one JSON string.
class LocalDownloadsRepository implements DownloadsRepository {
  /// Creates the repository; [preferences] is made when first used.
  LocalDownloadsRepository([this._preferences]);

  SharedPreferencesAsync? _preferences;
  static const String _key = 'recitation.downloads';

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
            ),
      ];
    } on FormatException {
      return <DownloadEntry>[];
    }
  }
}
