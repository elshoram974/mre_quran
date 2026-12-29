import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/playlist_memory.dart';
import 'last_played_repository.dart';

/// Stores what is remembered of each playlist, on the device only. Apart from
/// the playlists themselves, which are not written again as one is heard.
abstract interface class PlaylistMemoryRepository {
  /// The saved memories by playlist id; what cannot be read is left out.
  Future<Map<String, PlaylistMemory>> load();

  /// Replaces every saved memory.
  Future<void> save(Map<String, PlaylistMemory> memories);
}

/// SharedPreferences-backed [PlaylistMemoryRepository]: one JSON string.
class LocalPlaylistMemoryRepository implements PlaylistMemoryRepository {
  /// Creates a repository over [preferences].
  LocalPlaylistMemoryRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const _key = 'recitation.playlistMemory';

  @override
  Future<Map<String, PlaylistMemory>> load() async {
    try {
      final raw = await _preferences.getString(_key);
      return raw == null ? <String, PlaylistMemory>{} : decode(raw);
    } on Object {
      // A key holding another type than a string (a damaged store).
      return <String, PlaylistMemory>{};
    }
  }

  @override
  Future<void> save(Map<String, PlaylistMemory> memories) =>
      _preferences.setString(_key, encode(memories));

  /// The JSON text of [memories].
  static String encode(Map<String, PlaylistMemory> memories) =>
      jsonEncode(<String, Object?>{
        for (final MapEntry(:key, :value) in memories.entries)
          key: <String, Object?>{
            'repeat': value.repeat,
            if (value.shuffle) 'shuffle': true,
            if (value.place case final place?)
              'place': LocalLastPlayedRepository.toJson(place),
          },
      });

  /// The memories in [raw].
  static Map<String, PlaylistMemory> decode(String raw) {
    final out = <String, PlaylistMemory>{};
    try {
      final Object? json = jsonDecode(raw);
      if (json is! Map) return out;
      for (final MapEntry(:key, :value) in json.entries) {
        if (key is! String || key.isEmpty || value is! Map) continue;
        final repeat = value['repeat'];
        final place = LocalLastPlayedRepository.fromJson(value['place']);
        out[key] = PlaylistMemory(
          repeat: repeat is int && repeat >= 0 && repeat <= 99 ? repeat : 1,
          shuffle: value['shuffle'] == true,
          place: place?.playlistId == key ? place : null,
        );
      }
    } on FormatException {
      return out;
    }
    return out;
  }
}
