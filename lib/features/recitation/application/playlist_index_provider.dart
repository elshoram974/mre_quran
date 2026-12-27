import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quran_index/domain/quran_metadata.dart';
import '../domain/playlist.dart';
import 'playlists_providers.dart';
import 'recitation_providers.dart';

/// Which playlists hold what, the most recently changed first (D-267).
final playlistIndexProvider = Provider<PlaylistIndex>(
  (ref) => PlaylistIndex(
    ref.watch(playlistsByRecentProvider),
    currentReciterId: ref.watch(currentReciterProvider.select((r) => r.id)),
  ),
);

/// Finds the playlists that hold a passage in a voice. An entry with no
/// reciter of its own is heard in the current one's.
///
/// Laid out by surah once, as a list of what is saved asks it for each row.
class PlaylistIndex {
  /// Lays out [playlists].
  PlaylistIndex(List<Playlist> playlists, {required String currentReciterId}) {
    for (final playlist in playlists) {
      for (final entry in playlist.entries) {
        final reciter = entry.reciterId ?? currentReciterId;
        for (var s = entry.from.surah; s <= entry.to.surah; s++) {
          (_bySurah[(reciter, s)] ??= []).add((playlist, entry));
        }
      }
    }
  }

  final Map<(String, int), List<(Playlist, PlaylistEntry)>> _bySurah = {};

  List<(Playlist, PlaylistEntry)> _held(String reciterId, int surah) =>
      _bySurah[(reciterId, surah)] ?? const [];

  /// Whether any playlist holds some of [surah] in the voice [reciterId].
  bool holdsSurah(String reciterId, int surah) =>
      _held(reciterId, surah).isNotEmpty;

  /// The playlists that hold any of the ayahs [from]..[to] in the voice
  /// [reciterId], each once. Over more than one surah, those with some of each:
  /// the whole Mushaf is not «in» a playlist that has a surah of it.
  List<Playlist> holding(String reciterId, AyahRef from, AyahRef to) {
    Map<String, Playlist>? found;
    for (var s = from.surah; s <= to.surah; s++) {
      final here = {
        for (final (playlist, entry) in _held(reciterId, s))
          if (entry.from.compareTo(to) <= 0 && entry.to.compareTo(from) >= 0)
            playlist.id: playlist,
      };
      found = found == null
          ? here
          : (found..removeWhere((id, _) => !here.containsKey(id)));
      if (found.isEmpty) return const [];
    }
    return found?.values.toList() ?? const [];
  }

  /// Whether [playlist] already holds all of [from]..[to] in the voice
  /// [reciterId], in one entry.
  bool holdsAll(
    Playlist playlist,
    String reciterId,
    AyahRef from,
    AyahRef to,
  ) => _held(reciterId, from.surah).any(
    (held) =>
        held.$1.id == playlist.id &&
        held.$2.from.compareTo(from) <= 0 &&
        held.$2.to.compareTo(to) >= 0,
  );
}
