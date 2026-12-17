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

/// The order a child is taught the surahs in.
enum TeachingOrder {
  /// Back from An-Nas to An-Naba, then from Al-Mursalat to Al-Baqara: the
  /// surah before comes next.
  backwards,

  /// Back one page of the Mushaf at a time, each page as it is read: the last
  /// page (Al-Ikhlas, Al-Falaq, An-Nas), then the page before it (Al-Kafirun,
  /// An-Nasr, Al-Masad), and so on.
  byPage;

  /// The order named [name], or [backwards] for any other.
  static TeachingOrder byName(String? name) =>
      values.firstWhere((order) => order.name == name, orElse: () => backwards);
}

/// The surahs in the order a child is taught them: the first ones (Al-Fatiha
/// and Juz Amma), then the rest of the Quran.
@immutable
class TeachingPath {
  const TeachingPath._(this.first, this.rest);

  /// The path of [order]. [startPageOf] gives the page of the Mushaf a surah
  /// starts on; only [TeachingOrder.byPage] asks it.
  factory TeachingPath.of(
    TeachingOrder order,
    int Function(int surah) startPageOf,
  ) {
    switch (order) {
      case TeachingOrder.backwards:
        return TeachingPath._(teachingFirstSurahs, teachingRestSurahs);
      case TeachingOrder.byPage:
        List<int> pages(Iterable<int> surahs) {
          final sorted = surahs.toList()
            ..sort((a, b) {
              final byPage = startPageOf(b).compareTo(startPageOf(a));
              return byPage != 0 ? byPage : a.compareTo(b);
            });
          return List<int>.unmodifiable(sorted);
        }

        return TeachingPath._(
          List<int>.unmodifiable(<int>[
            1,
            ...pages(<int>[for (var s = 78; s <= 114; s++) s]),
          ]),
          pages(<int>[for (var s = 2; s <= 77; s++) s]),
        );
    }
  }

  /// Al-Fatiha and Juz Amma, first taught.
  final List<int> first;

  /// The rest of the Quran, after those.
  final List<int> rest;

  /// Every surah, in order.
  List<int> get all => <int>[...first, ...rest];

  /// The surah taught after [surah], or null after the last.
  int? after(int surah) {
    final path = all;
    final at = path.indexOf(surah);
    return at < 0 || at + 1 >= path.length ? null : path[at + 1];
  }
}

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
    this.order = TeachingOrder.backwards,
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

  /// The order the surahs are taught in.
  final TeachingOrder order;

  /// Where the last lesson was, or null before the first one.
  final TeachingPlace? place;

  /// A copy with the given parts replaced.
  TeachingProgress copyWith({
    Set<int>? memorised,
    Teacher? teacher,
    int? repeat,
    TeachingOrder? order,
    TeachingPlace? place,
  }) => TeachingProgress(
    memorised: memorised ?? this.memorised,
    teacher: teacher ?? this.teacher,
    repeat: repeat ?? this.repeat,
    order: order ?? this.order,
    place: place ?? this.place,
  );

  @override
  bool operator ==(Object other) =>
      other is TeachingProgress &&
      other.teacher == teacher &&
      other.repeat == repeat &&
      other.order == order &&
      other.place == place &&
      setEquals(other.memorised, memorised);

  @override
  int get hashCode => Object.hash(
    teacher,
    repeat,
    order,
    place,
    Object.hashAllUnordered(memorised),
  );
}
