import 'package:mre_quran/features/rating/data/rating_repository.dart';
import 'package:mre_quran/features/rating/domain/rating_state.dart';

/// Rating state kept in memory.
class MemoryRatingRepository implements RatingRepository {
  /// Starts with [state].
  MemoryRatingRepository([this.state = const RatingState()]);

  /// What was last saved.
  RatingState state;

  @override
  Future<RatingState> load() async => state;

  @override
  Future<void> save(RatingState state) async => this.state = state;
}
