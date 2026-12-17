import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/time/ticking_clock.dart';
import '../data/arbaeen_repository.dart';
import '../data/arbaeen_source.dart';
import '../domain/arbaeen.dart';

/// Where the book is read from. Tests override it.
final arbaeenSourceProvider = Provider<ArbaeenSource>((ref) => ArbaeenSource());

/// The forty hadith, read once and checked by checksum.
final arbaeenBookProvider = FutureProvider<ArbaeenBook>(
  (ref) => ref.watch(arbaeenSourceProvider).load(),
);

/// Where the progress is kept. Tests override it.
final arbaeenRepositoryProvider = Provider<ArbaeenRepository>(
  (ref) => LocalArbaeenRepository(SharedPreferencesAsync()),
);

/// The progress, loaded once and saved at each change.
final arbaeenProvider =
    AsyncNotifierProvider<ArbaeenController, ArbaeenProgress>(
      ArbaeenController.new,
    );

/// The hadith of today, a new one each calendar day.
final hadithOfTheDayProvider = Provider<int>(
  (ref) => hadithOfTheDay(ref.watch(tickingNowProvider)),
);

/// Holds [ArbaeenProgress] and keeps it on the device.
class ArbaeenController extends AsyncNotifier<ArbaeenProgress> {
  @override
  Future<ArbaeenProgress> build() => ref.read(arbaeenRepositoryProvider).load();

  /// The person is reading [number] now.
  Future<void> setLast(int number) =>
      _change((progress) => progress.copyWith(last: number));

  /// Marks [number] as learnt, or takes the mark back.
  Future<void> setMemorised(int number, {required bool memorised}) =>
      _change((progress) {
        final numbers = <int>{...progress.memorised};
        memorised ? numbers.add(number) : numbers.remove(number);
        return progress.copyWith(memorised: numbers);
      });

  Future<void> _change(
    ArbaeenProgress Function(ArbaeenProgress current) edit,
  ) async {
    final next = edit(await future);
    state = AsyncData(next);
    await ref.read(arbaeenRepositoryProvider).save(next);
  }
}
