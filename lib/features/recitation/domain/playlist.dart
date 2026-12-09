import 'package:flutter/foundation.dart' show listEquals;
import 'package:meta/meta.dart';

import '../../quran_index/domain/quran_metadata.dart';

/// The longest a playlist name is, in characters, after trimming.
const int playlistNameMaxLength = 60;

/// The most playlists a person can keep.
const int playlistsMax = 100;

/// The most entries one playlist holds.
const int playlistEntriesMax = 500;

/// A limit of the playlists was reached.
class PlaylistLimitException implements Exception {
  /// Creates the exception with a developer-facing [message].
  const PlaylistLimitException(this.message);

  /// What limit was reached.
  final String message;

  @override
  String toString() => 'PlaylistLimitException: $message';
}

/// The name [raw] as kept: trimmed and cut to [playlistNameMaxLength].
String normalizePlaylistName(String raw) {
  final String trimmed = raw.trim();
  if (trimmed.length <= playlistNameMaxLength) return trimmed;
  return trimmed.substring(0, playlistNameMaxLength).trimRight();
}

/// One run of ayahs in a playlist, in Hafs numbering (the numbering of the
/// clips), from [from] to [to] inclusive. It may cross surahs.
@immutable
class PlaylistEntry {
  /// Creates an entry. When [from] is after [to] the two are swapped, so
  /// `from <= to` always holds.
  factory PlaylistEntry({
    required String id,
    required AyahRef from,
    required AyahRef to,
    String? reciterId,
  }) {
    final bool inOrder = from.compareTo(to) <= 0;
    return PlaylistEntry._(
      id: id,
      from: inOrder ? from : to,
      to: inOrder ? to : from,
      reciterId: reciterId,
    );
  }

  const PlaylistEntry._({
    required this.id,
    required this.from,
    required this.to,
    required this.reciterId,
  });

  /// Stable identity of the entry inside its playlist.
  final String id;

  /// First ayah, inclusive.
  final AyahRef from;

  /// Last ayah, inclusive; never before [from].
  final AyahRef to;

  /// The reciter of this entry, or null for the reciter chosen at play time.
  final String? reciterId;

  /// Whether the entry lies inside one surah.
  bool get isSingleSurah => from.surah == to.surah;

  /// Whether the entry is one ayah.
  bool get isSingleAyah => from == to;

  /// Whether the entry is exactly the whole surah [from] is in, given that
  /// surah has [ayahCountOfFromSurah] ayahs.
  bool coversWholeSurah(int ayahCountOfFromSurah) =>
      isSingleSurah && from.ayah == 1 && to.ayah == ayahCountOfFromSurah;

  /// A copy with the given parts replaced. Use [clearReciter] to go back to
  /// the reciter chosen at play time. The range is re-ordered if needed.
  PlaylistEntry copyWith({
    AyahRef? from,
    AyahRef? to,
    String? reciterId,
    bool clearReciter = false,
  }) => PlaylistEntry(
    id: id,
    from: from ?? this.from,
    to: to ?? this.to,
    reciterId: clearReciter ? null : (reciterId ?? this.reciterId),
  );

  @override
  bool operator ==(Object other) =>
      other is PlaylistEntry &&
      other.id == id &&
      other.from == from &&
      other.to == to &&
      other.reciterId == reciterId;

  @override
  int get hashCode => Object.hash(id, from, to, reciterId);

  @override
  String toString() => 'PlaylistEntry($id, $from-$to, $reciterId)';
}

/// A list the person made of runs of ayahs to listen to, kept on the device.
@immutable
class Playlist {
  /// Creates a playlist; [entries] is copied and made unmodifiable.
  Playlist({
    required this.id,
    required this.name,
    Iterable<PlaylistEntry> entries = const <PlaylistEntry>[],
    required this.updatedAt,
  }) : entries = List<PlaylistEntry>.unmodifiable(entries);

  /// Stable identity of the playlist.
  final String id;

  /// The name the person gave it.
  final String name;

  /// The entries, in play order. Unmodifiable.
  final List<PlaylistEntry> entries;

  /// When the playlist last changed.
  final DateTime updatedAt;

  /// A copy with the given parts replaced.
  Playlist copyWith({
    String? name,
    Iterable<PlaylistEntry>? entries,
    DateTime? updatedAt,
  }) => Playlist(
    id: id,
    name: name ?? this.name,
    entries: entries ?? this.entries,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is Playlist &&
      other.id == id &&
      other.name == name &&
      other.updatedAt == updatedAt &&
      listEquals(other.entries, entries);

  @override
  int get hashCode => Object.hash(id, name, updatedAt, Object.hashAll(entries));

  @override
  String toString() => 'Playlist($id, $name, ${entries.length} entries)';
}
