import 'package:mre_quran/features/recitation/data/recitation_prefs_repository.dart';
import 'package:mre_quran/features/recitation/domain/recitation_prefs.dart';

class MemoryRecitationPrefsRepository implements RecitationPrefsRepository {
  MemoryRecitationPrefsRepository([this.prefs = const RecitationPrefs()]);

  RecitationPrefs prefs;

  @override
  Future<RecitationPrefs> load() async => prefs;

  @override
  Future<void> save(RecitationPrefs prefs) async {
    this.prefs = prefs;
  }
}
