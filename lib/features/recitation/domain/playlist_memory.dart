import 'package:meta/meta.dart';

import 'last_played.dart';
import 'playlist.dart';

/// What is remembered of listening to one playlist: where it was left, how
/// many times over it is played (D-267) and whether shuffled (D-296).
@immutable
class PlaylistMemory {
  /// Creates a memory; the default is a playlist never heard.
  const PlaylistMemory({this.place, this.repeat = 1, this.shuffle = false});

  /// Where the playlist was left, or null when it was never heard, or was
  /// heard to its end.
  final LastPlayed? place;

  /// How many times over it is played: 1 once, 2 to 99, 0 without end.
  final int repeat;

  /// Whether its passages are played in a random order.
  final bool shuffle;

  /// Whether there is nothing worth keeping.
  bool get isDefault => place == null && repeat == 1 && !shuffle;

  /// A copy left at [place] (null for nowhere).
  PlaylistMemory at(LastPlayed? place) =>
      PlaylistMemory(place: place, repeat: repeat, shuffle: shuffle);

  /// A copy played [repeat] times over.
  PlaylistMemory times(int repeat) =>
      PlaylistMemory(place: place, repeat: repeat, shuffle: shuffle);

  /// A copy shuffled or not.
  PlaylistMemory shuffled(bool shuffle) =>
      PlaylistMemory(place: place, repeat: repeat, shuffle: shuffle);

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
      other is PlaylistMemory &&
      other.place == place &&
      other.repeat == repeat &&
      other.shuffle == shuffle;

  @override
  int get hashCode => Object.hash(place, repeat, shuffle);
}
