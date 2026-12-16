import 'package:shared_preferences/shared_preferences.dart';

import '../domain/teaching.dart';

/// Stores the lessons' progress, on the device only.
abstract interface class TeachingRepository {
  /// Returns the saved progress, or the defaults.
  Future<TeachingProgress> load();

  /// Replaces the saved progress.
  Future<void> save(TeachingProgress progress);
}

/// SharedPreferences-backed [TeachingRepository].
class LocalTeachingRepository implements TeachingRepository {
  /// Creates a repository over [preferences].
  LocalTeachingRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const String _memorisedKey = 'teaching.memorised';
  static const String _teacherKey = 'teaching.teacher';
  static const String _repeatKey = 'teaching.repeat';

  @override
  Future<TeachingProgress> load() async {
    try {
      final memorised = await _preferences.getStringList(_memorisedKey);
      final repeat = await _preferences.getInt(_repeatKey);
      return TeachingProgress(
        memorised: <int>{
          for (final value in memorised ?? const <String>[])
            if (int.tryParse(value) case final int surah
                when teachingSurahs.contains(surah))
              surah,
        },
        teacher: Teacher.byReciter(await _preferences.getString(_teacherKey)),
        repeat: TeachingProgress.repeats.contains(repeat)
            ? repeat!
            : TeachingProgress.defaultRepeat,
      );
    } on Object {
      // A key holding another type than expected must not close the lessons.
      return const TeachingProgress();
    }
  }

  @override
  Future<void> save(TeachingProgress progress) async {
    await _preferences.setStringList(_memorisedKey, <String>[
      for (final surah in progress.memorised) '$surah',
    ]);
    await _preferences.setString(_teacherKey, progress.teacher.reciterId);
    await _preferences.setInt(_repeatKey, progress.repeat);
  }
}
