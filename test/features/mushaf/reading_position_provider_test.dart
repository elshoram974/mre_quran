import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/data/reading_position_repository.dart';

/// Saves only when told to: each save waits on its own completer.
class _HeldRepository implements ReadingPositionRepository {
  final List<Completer<void>> saves = [];

  @override
  Future<int?> loadPage() async => 10;

  @override
  Future<void> savePage(int value) {
    final save = Completer<void>();
    saves.add(save);
    return save.future;
  }
}

void main() {
  late _HeldRepository repository;
  late ProviderContainer container;

  setUp(() async {
    repository = _HeldRepository();
    container = ProviderContainer(
      overrides: [
        readingPositionRepositoryProvider.overrideWithValue(repository),
      ],
    );
    await container.read(readingPositionProvider.future);
  });
  tearDown(() => container.dispose());

  int? page() => container.read(readingPositionProvider).value;

  test('a failed save goes back to the page before while it is still the '
      'page shown', () async {
    final turn = container.read(readingPositionProvider.notifier).setPage(11);
    expect(page(), 11);
    repository.saves.single.completeError(StateError('disk full'));
    await turn;
    expect(page(), 10);
  });

  test('a failed save never turns the book back once the reader has turned '
      'on', () async {
    final notifier = container.read(readingPositionProvider.notifier);
    final first = notifier.setPage(11);
    final second = notifier.setPage(12);
    expect(page(), 12);
    // The older save fails after the newer turn.
    repository.saves.first.completeError(StateError('disk full'));
    await first;
    expect(page(), 12);
    repository.saves.last.complete();
    await second;
    expect(page(), 12);
  });
}
