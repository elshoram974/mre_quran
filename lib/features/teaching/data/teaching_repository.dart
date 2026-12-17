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
  static const String _placeKey = 'teaching.place';
  static const String _orderKey = 'teaching.order';

  @override
  Future<TeachingProgress> load() async {
    try {
      final memorised = await _preferences.getStringList(_memorisedKey);
      final repeat = await _preferences.getInt(_repeatKey);
      final place = await _preferences.getString(_placeKey);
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
        order: TeachingOrder.byName(await _preferences.getString(_orderKey)),
        place: _placeOf(place),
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
    await _preferences.setString(_orderKey, progress.order.name);
    if (progress.place case final place?) {
      await _preferences.setString(_placeKey, '${place.surah}:${place.ayah}');
    }
  }

  /// "surah:ayah" of a surah that is taught, or null.
  static TeachingPlace? _placeOf(String? saved) {
    final parts = saved?.split(':');
    if (parts == null || parts.length != 2) return null;
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    if (surah == null || ayah == null || ayah < 1) return null;
    return teachingSurahs.contains(surah) ? (surah: surah, ayah: ayah) : null;
  }
}
