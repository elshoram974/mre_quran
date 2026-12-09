import 'package:mre_quran/features/recitation/data/last_played_repository.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';

class MemoryLastPlayedRepository implements LastPlayedRepository {
  MemoryLastPlayedRepository([this.value]);

  LastPlayed? value;

  /// Every [save], in order.
  final List<LastPlayed> saves = <LastPlayed>[];

  @override
  Future<LastPlayed?> load() async => value;

  @override
  Future<void> save(LastPlayed value) async {
    this.value = value;
    saves.add(value);
  }
}
