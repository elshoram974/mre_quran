import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../quran_index/domain/quran_metadata.dart';
import '../domain/playlist.dart';

/// Stores the person's playlists, on the device only.
abstract interface class PlaylistsRepository {
  /// The saved playlists in saved order; empty when there are none or they
  /// cannot be read. Never throws.
  Future<List<Playlist>> load();

  /// Replaces every saved playlist with [playlists].
  Future<void> save(List<Playlist> playlists);
}

/// SharedPreferences-backed [PlaylistsRepository]: one JSON string.
class LocalPlaylistsRepository implements PlaylistsRepository {
  /// Creates a repository over [preferences].
  LocalPlaylistsRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const String _key = 'recitation.playlists';

  /// The version written in the JSON.
  static const int version = 1;

  @override
  Future<List<Playlist>> load() async {
    try {
      final String? raw = await _preferences.getString(_key);
      return raw == null ? <Playlist>[] : decode(raw);
    } on Object {
      // A key holding another type than a string (a damaged store).
      return <Playlist>[];
    }
  }

  @override
  Future<void> save(List<Playlist> playlists) =>
      _preferences.setString(_key, encode(playlists));

  /// The JSON text of [playlists].
  static String encode(List<Playlist> playlists) =>
      jsonEncode(<String, Object?>{
        'v': version,
        'playlists': <Object?>[
          for (final Playlist p in playlists)
            <String, Object?>{
              'id': p.id,
              'name': p.name,
              'ms': p.updatedAt.millisecondsSinceEpoch,
              'entries': <Object?>[
                for (final PlaylistEntry e in p.entries)
                  <String, Object?>{
                    'id': e.id,
                    'fs': e.from.surah,
                    'fa': e.from.ayah,
                    'ts': e.to.surah,
                    'ta': e.to.ayah,
                    'reciter': e.reciterId,
                  },
              ],
            },
        ],
      });

  /// The playlists in [raw]. What cannot be read is dropped: a playlist with
  /// no id or name, an entry with no id or a bad ayah, a repeated id, and
  /// whatever is past the limits. An unknown reciter id is kept as it is.
  static List<Playlist> decode(String raw) {
    try {
      final Object? json = jsonDecode(raw);
      if (json is! Map) return <Playlist>[];
      final Object? list = json['playlists'];
      if (list is! List) return <Playlist>[];
      final List<Playlist> out = <Playlist>[];
      final Set<String> seen = <String>{};
      for (final Object? item in list) {
        if (out.length >= playlistsMax) break;
        final Playlist? p = _decodePlaylist(item);
        if (p != null && seen.add(p.id)) out.add(p);
      }
      return out;
    } on FormatException {
      return <Playlist>[];
    }
  }

  static Playlist? _decodePlaylist(Object? item) {
    if (item is! Map) return null;
    final Object? id = item['id'];
    final Object? name = item['name'];
    if (id is! String || id.isEmpty || name is! String) return null;
    final String cleanName = normalizePlaylistName(name);
    if (cleanName.isEmpty) return null;
    final Object? ms = item['ms'];
    final Object? rawEntries = item['entries'];
    final List<PlaylistEntry> entries = <PlaylistEntry>[];
    final Set<String> seen = <String>{};
    if (rawEntries is List) {
      for (final Object? e in rawEntries) {
        if (entries.length >= playlistEntriesMax) break;
        final PlaylistEntry? entry = _decodeEntry(e);
        if (entry != null && seen.add(entry.id)) entries.add(entry);
      }
    }
    return Playlist(
      id: id,
      name: cleanName,
      entries: entries,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(ms is int ? ms : 0),
    );
  }

  static PlaylistEntry? _decodeEntry(Object? e) {
    if (e is! Map) return null;
    final Object? id = e['id'];
    final Object? fs = e['fs'];
    final Object? fa = e['fa'];
    final Object? ts = e['ts'];
    final Object? ta = e['ta'];
    final Object? reciter = e['reciter'];
    if (id is! String ||
        id.isEmpty ||
        !_isSurah(fs) ||
        !_isSurah(ts) ||
        fa is! int ||
        ta is! int ||
        fa < 1 ||
        ta < 1 ||
        fa > _maxAyahNumber ||
        ta > _maxAyahNumber) {
      return null;
    }
    return PlaylistEntry(
      id: id,
      from: AyahRef(fs as int, fa),
      to: AyahRef(ts as int, ta),
      reciterId: reciter is String && reciter.isNotEmpty ? reciter : null,
    );
  }

  // The longest surah (Al-Baqarah) has 286 ayahs; the exact count of each
  // surah is not known here, and playback clamps to it.
  static const int _maxAyahNumber = 286;

  static bool _isSurah(Object? v) => v is int && v >= 1 && v <= 114;
}
