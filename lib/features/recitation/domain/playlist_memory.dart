import 'package:meta/meta.dart';

import 'last_played.dart';
import 'playlist.dart';

/// What is remembered of listening to one playlist: where it was left and how
/// many times over it is played (D-267).
@immutable
class PlaylistMemory {
  /// Creates a memory; the default is a playlist never heard.
  const PlaylistMemory({this.place, this.repeat = 1});

  /// Where the playlist was left, or null when it was never heard, or was
  /// heard to its end.
  final LastPlayed? place;

  /// How many times over it is played: 1 once, 2 to 99, 0 without end.
  final int repeat;

  /// Whether there is nothing worth keeping.
  bool get isDefault => place == null && repeat == 1;

  /// A copy left at [place] (null for nowhere).
  PlaylistMemory at(LastPlayed? place) =>
      PlaylistMemory(place: place, repeat: repeat);

  /// A copy played [repeat] times over.
  PlaylistMemory times(int repeat) =>
      PlaylistMemory(place: place, repeat: repeat);

  /// The place to go on from in [playlist] as it is now, or null when there is
  /// none worth offering: its entry is gone or no longer holds that ayah, or it
  /// is the playlist's very start.
  LastPlayed? placeIn(Playlist playlist) {
    final at = place;
    if (at == null) return null;
    final index = playlist.entries.indexWhere((e) => e.id == at.entryId);
    if (index < 0) return null;
    final entry = playlist.entries[index];
    final ayah = at.ayahRef;
    if (ayah == null ||
        ayah.compareTo(entry.from) < 0 ||
        ayah.compareTo(entry.to) > 0) {
      return null;
    }
    final start =
        index == 0 &&
        ayah == entry.from &&
        at.position < const Duration(seconds: 3);
    return start ? null : at;
  }

  @override
  bool operator ==(Object other) =>
      other is PlaylistMemory && other.place == place && other.repeat == repeat;

  @override
  int get hashCode => Object.hash(place, repeat);
}
