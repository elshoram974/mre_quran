import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../quran_index/application/quran_metadata_provider.dart';
import '../data/teaching_repository.dart';
import '../domain/teaching.dart';

/// Where the lessons' progress is kept. Tests override it.
final teachingRepositoryProvider = Provider<TeachingRepository>(
  (ref) => LocalTeachingRepository(SharedPreferencesAsync()),
);

/// The lessons' progress, loaded once and saved at each change.
final teachingProvider =
    AsyncNotifierProvider<TeachingController, TeachingProgress>(
      TeachingController.new,
    );

/// The surahs in the order the person chose. Until the Quran's index is
/// loaded, which the page order needs, the order is the plain one.
final teachingPathProvider = Provider<TeachingPath>((ref) {
  final order = ref.watch(
    teachingProvider.select((p) => p.value?.order ?? TeachingOrder.backwards),
  );
  final surahs = ref.watch(quranMetadataProvider).value?.surahs;
  if (order == TeachingOrder.byPage && surahs != null) {
    return TeachingPath.of(order, (surah) => surahs[surah - 1].startPage);
  }
  return TeachingPath.of(TeachingOrder.backwards, (_) => 0);
});

/// Holds [TeachingProgress] and keeps it on the device.
class TeachingController extends AsyncNotifier<TeachingProgress> {
  @override
  Future<TeachingProgress> build() =>
      ref.read(teachingRepositoryProvider).load();

  /// Lessons are heard in [teacher]'s recitation from now on.
  Future<void> setTeacher(Teacher teacher) =>
      _change((progress) => progress.copyWith(teacher: teacher));

  /// Each ayah plays [times] times from now on.
  Future<void> setRepeat(int times) =>
      _change((progress) => progress.copyWith(repeat: times));

  /// The surahs are taught in [order] from now on.
  Future<void> setOrder(TeachingOrder order) =>
      _change((progress) => progress.copyWith(order: order));

  /// The lesson is at [ayah] of [surah] now.
  Future<void> setPlace(int surah, int ayah) => _change(
    (progress) => progress.copyWith(place: (surah: surah, ayah: ayah)),
  );

  /// Marks [surah] as memorised, or takes the mark back.
  Future<void> setMemorised(int surah, {required bool memorised}) =>
      _change((progress) {
        final surahs = <int>{...progress.memorised};
        memorised ? surahs.add(surah) : surahs.remove(surah);
        return progress.copyWith(memorised: surahs);
      });

  Future<void> _change(
    TeachingProgress Function(TeachingProgress current) edit,
  ) async {
    final next = edit(await future);
    state = AsyncData(next);
    await ref.read(teachingRepositoryProvider).save(next);
  }
}
