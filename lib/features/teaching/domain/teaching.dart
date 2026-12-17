import 'package:flutter/foundation.dart' show setEquals;
import 'package:meta/meta.dart';

/// The surahs a child is taught first, in the order they are usually
/// memorised: Al-Fatiha, then Juz Amma from An-Nas back to An-Naba.
final List<int> teachingFirstSurahs = List<int>.unmodifiable(<int>[
  1,
  for (var surah = 114; surah >= 78; surah--) surah,
]);

/// The rest of the Quran, after those: from Al-Mursalat, the end of the juz
/// of Tabarak, back to Al-Baqara, so the shorter surahs come first.
final List<int> teachingRestSurahs = List<int>.unmodifiable(<int>[
  for (var surah = 77; surah >= 2; surah--) surah,
]);

/// Every surah, in the order a child is taught them: [teachingFirstSurahs],
/// then [teachingRestSurahs].
final List<int> teachingSurahs = List<int>.unmodifiable(<int>[
  ...teachingFirstSurahs,
  ...teachingRestSurahs,
]);

/// A teacher's recitation a lesson is heard in. Each leaves the child their
/// turn inside the recording itself, so nothing is timed by the app.
enum Teacher {
  /// Al-Minshawi, each part repeated after them by children.
  withChildren('minshawi-teacher'),

  /// Al-Husary, a silence after each part for the child to repeat in.
  withPause('husary-muallim');

  const Teacher(this.reciterId);

  /// The catalogue's id of the recitation.
  final String reciterId;

  /// The teacher whose recitation is [id], or [withChildren] for any other.
  static Teacher byReciter(String? id) => values.firstWhere(
    (teacher) => teacher.reciterId == id,
    orElse: () => withChildren,
  );
}

/// Where a lesson was last heard.
typedef TeachingPlace = ({int surah, int ayah});

/// What the lessons keep on the device: the surahs marked as memorised, how
/// the person likes a lesson played, and where the last one was.
@immutable
class TeachingProgress {
  /// Creates the progress.
  const TeachingProgress({
    this.memorised = const <int>{},
    this.teacher = Teacher.withChildren,
    this.repeat = defaultRepeat,
    this.place,
  });

  /// How many times an ayah can be played before the next.
  static const List<int> repeats = <int>[1, 3, 5, 10];

  /// How many times an ayah plays until the person chooses.
  static const int defaultRepeat = 3;

  /// Numbers of the surahs marked as memorised.
  final Set<int> memorised;

  /// The chosen teacher.
  final Teacher teacher;

  /// How many times each ayah plays, one of [repeats].
  final int repeat;

  /// Where the last lesson was, or null before the first one.
  final TeachingPlace? place;

  /// A copy with the given parts replaced.
  TeachingProgress copyWith({
    Set<int>? memorised,
    Teacher? teacher,
    int? repeat,
    TeachingPlace? place,
  }) => TeachingProgress(
    memorised: memorised ?? this.memorised,
    teacher: teacher ?? this.teacher,
    repeat: repeat ?? this.repeat,
    place: place ?? this.place,
  );

  @override
  bool operator ==(Object other) =>
      other is TeachingProgress &&
      other.teacher == teacher &&
      other.repeat == repeat &&
      other.place == place &&
      setEquals(other.memorised, memorised);

  @override
  int get hashCode =>
      Object.hash(teacher, repeat, place, Object.hashAllUnordered(memorised));
}
