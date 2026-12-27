import 'package:mre_quran/features/recitation/data/playlist_memory_repository.dart';
import 'package:mre_quran/features/recitation/domain/playlist_memory.dart';

/// Keeps the playlists' memories in memory.
class MemoryPlaylistMemoryRepository implements PlaylistMemoryRepository {
  MemoryPlaylistMemoryRepository([Map<String, PlaylistMemory>? initial])
    : value = {...?initial};

  Map<String, PlaylistMemory> value;

  @override
  Future<Map<String, PlaylistMemory>> load() async => {...value};

  @override
  Future<void> save(Map<String, PlaylistMemory> memories) async =>
      value = memories;
}
