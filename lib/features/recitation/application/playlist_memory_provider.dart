import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../data/playlist_memory_repository.dart';
import '../domain/last_played.dart';
import '../domain/playlist_memory.dart';
import 'playlists_providers.dart';

/// The saved memories of the playlists. Tests override it.
final playlistMemoryRepositoryProvider = Provider<PlaylistMemoryRepository>(
  (ref) => LocalPlaylistMemoryRepository(SharedPreferencesAsync()),
);

/// What is remembered of each playlist, by its id; loaded once, then kept in
/// step with what is saved.
final playlistMemoriesProvider =
    AsyncNotifierProvider<PlaylistMemories, Map<String, PlaylistMemory>>(
      PlaylistMemories.new,
    );

/// Where to go on from in the playlist with this id, or null when it is to be
/// played from its start.
final playlistPlaceProvider = Provider.family<LastPlayed?, String>((ref, id) {
  final playlist = ref.watch(playlistProvider(id));
  final memory = ref.watch(
    playlistMemoriesProvider.select((all) => all.value?[id]),
  );
  return playlist == null ? null : memory?.placeIn(playlist);
});

/// How many times over the playlist with this id is played (0 without end).
final playlistRepeatProvider = Provider.family<int, String>(
  (ref, id) => ref.watch(
    playlistMemoriesProvider.select((all) => all.value?[id]?.repeat ?? 1),
  ),
);

/// Whether the passages of the playlist with this id are shuffled.
final playlistShuffleProvider = Provider.family<bool, String>(
  (ref, id) => ref.watch(
    playlistMemoriesProvider.select((all) => all.value?[id]?.shuffle ?? false),
  ),
);

/// Holds the memories and keeps them on the device. A memory that cannot be
/// kept costs only itself: nothing here throws.
class PlaylistMemories extends AsyncNotifier<Map<String, PlaylistMemory>> {
  @override
  Future<Map<String, PlaylistMemory>> build() async {
    try {
      return await ref.read(playlistMemoryRepositoryProvider).load();
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Playlist memories could not be read');
      return const <String, PlaylistMemory>{};
    }
  }

  /// What is remembered of the playlist [id].
  Future<PlaylistMemory> of(String id) async =>
      (await _held())[id] ?? const PlaylistMemory();

  /// Remembers that the playlist [id] was left at [place]; null when it was
  /// heard to its end.
  Future<void> setPlace(String id, LastPlayed? place) =>
      _change(id, (memory) => memory.at(place));

  /// Remembers to play the playlist [id] [repeat] times over.
  Future<void> setRepeat(String id, int repeat) =>
      _change(id, (memory) => memory.times(repeat));

  /// Remembers whether the playlist [id] is played shuffled.
  Future<void> setShuffle(String id, {required bool shuffle}) =>
      _change(id, (memory) => memory.shuffled(shuffle));

  /// Forgets the playlist [id], which is gone.
  Future<void> forget(String id) => _change(id, (_) => const PlaylistMemory());

  Future<Map<String, PlaylistMemory>> _held() async {
    await future;
    return state.requireValue;
  }

  Future<void> _change(
    String id,
    PlaylistMemory Function(PlaylistMemory) edit,
  ) async {
    final held = await _held();
    final before = held[id] ?? const PlaylistMemory();
    final after = edit(before);
    if (after == before) return;
    final next = <String, PlaylistMemory>{...held};
    if (after.isDefault) {
      next.remove(id);
    } else {
      next[id] = after;
    }
    state = AsyncData(next);
    try {
      await ref.read(playlistMemoryRepositoryProvider).save(next);
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'A playlist memory could not be saved');
    }
  }
}
