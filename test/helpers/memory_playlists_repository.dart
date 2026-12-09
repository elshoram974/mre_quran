import 'package:mre_quran/features/recitation/data/playlists_repository.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';

class MemoryPlaylistsRepository implements PlaylistsRepository {
  MemoryPlaylistsRepository([List<Playlist> initial = const <Playlist>[]])
    : value = List<Playlist>.of(initial);

  List<Playlist> value;

  /// Every [save], in order.
  final List<List<Playlist>> saves = <List<Playlist>>[];

  @override
  Future<List<Playlist>> load() async => List<Playlist>.of(value);

  /// How many of the next [save] calls throw.
  int failures = 0;

  @override
  Future<void> save(List<Playlist> playlists) async {
    if (failures > 0) {
      failures--;
      throw StateError('disk full');
    }
    value = List<Playlist>.of(playlists);
    saves.add(value);
  }
}
