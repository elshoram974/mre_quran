import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/last_played.dart';

/// Stores what was played last, on the device only.
abstract interface class LastPlayedRepository {
  /// The saved record, or null when there is none or it cannot be read.
  Future<LastPlayed?> load();

  /// Replaces the saved record.
  Future<void> save(LastPlayed value);
}

/// SharedPreferences-backed [LastPlayedRepository]: one JSON string.
class LocalLastPlayedRepository implements LastPlayedRepository {
  /// Creates a repository over [preferences].
  LocalLastPlayedRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const _key = 'recitation.lastPlayed';

  @override
  Future<LastPlayed?> load() async {
    try {
      final raw = await _preferences.getString(_key);
      return raw == null ? null : decode(raw);
    } on Object {
      // A key holding another type than a string (a damaged store) is no
      // record.
      return null;
    }
  }

  @override
  Future<void> save(LastPlayed value) =>
      _preferences.setString(_key, encode(value));

  /// The JSON text of [value].
  static String encode(LastPlayed value) => jsonEncode(toJson(value));

  /// [value] as a JSON object.
  static Map<String, Object?> toJson(LastPlayed value) => <String, Object?>{
    'reciter': value.reciterId,
    'kind': value.kind.name,
    'surah': value.surah,
    'ayah': value.ayah,
    'end': value.endAyah,
    'endSurah': value.endSurah,
    'ms': value.positionMs,
    'title': value.title,
    'playlist': value.playlistId,
    'entry': value.entryId,
    if (value.secondHalf) 'secondHalf': true,
  };

  /// The record in [raw], or null when it is not a whole, sane one.
  static LastPlayed? decode(String raw) {
    try {
      return fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  /// The record in the JSON object [json], or null when it is not a whole,
  /// sane one.
  static LastPlayed? fromJson(Object? json) {
    if (json is! Map) return null;
    final reciter = json['reciter'];
    final kind = LastPlayedKind.values.asNameMap()[json['kind']];
    final surah = json['surah'];
    final ayah = json['ayah'];
    final end = json['end'];
    final endSurah = json['endSurah'];
    final ms = json['ms'];
    final title = json['title'];
    final playlist = json['playlist'];
    final entry = json['entry'];
    if (reciter is! String ||
        reciter.isEmpty ||
        kind == null ||
        surah is! int ||
        surah < 1 ||
        surah > 114 ||
        ayah is! int ||
        ayah < 0 ||
        (end != null && (end is! int || end < 1)) ||
        (endSurah != null &&
            (end == null ||
                endSurah is! int ||
                endSurah < surah ||
                endSurah > 114)) ||
        (ms != null && (ms is! int || ms < 0)) ||
        (title != null && title is! String) ||
        (playlist != null && (playlist is! String || playlist.isEmpty)) ||
        (entry != null &&
            !((entry is int && entry >= 0) ||
                (entry is String && entry.isNotEmpty)))) {
      return null;
    }
    return LastPlayed(
      reciterId: reciter,
      kind: kind,
      surah: surah,
      ayah: ayah,
      endAyah: end as int?,
      endSurah: endSurah as int?,
      positionMs: (ms as int?) ?? 0,
      title: title as String?,
      playlistId: playlist as String?,
      // An old record holds the entry's index: it names no entry, so the
      // playlist is not rebuilt (the surah and ayah are played).
      entryId: entry is String ? entry : null,
      secondHalf: json['secondHalf'] == true,
    );
  }
}
