import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/tasbih/application/tasbih_providers.dart';
import 'package:mre_quran/features/tasbih/domain/tasbih_state.dart';
import 'package:mre_quran/features/tasbih/domain/tasbih_subject.dart';

import '../../helpers/tasbih_app.dart';

ProviderContainer _container(
  MemoryTasbihRepository repository, {
  DateTime Function()? clock,
}) {
  final container = ProviderContainer(
    overrides: [
      tasbihRepositoryProvider.overrideWithValue(repository),
      clockProvider.overrideWithValue(clock ?? () => DateTime(2026, 12, 21, 9)),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test(
    'a tap before the saved counts are read is not taken, and not lost',
    () async {
      final repository = MemoryTasbihRepository(
        const TasbihState().tap('2026-12-20'),
      )..hold = Completer<void>();
      final container = _container(repository);
      final notifier = container.read(tasbihProvider.notifier);
      container.listen(tasbihProvider, (_, _) {});
      expect(notifier.tap(), isNull);
      repository.hold!.complete();
      await container.read(tasbihProvider.future);
      expect(container.read(tasbihProvider).requireValue.count, 1);
      expect(notifier.tap(), isNotNull);
      expect(container.read(tasbihProvider).requireValue.count, 2);
    },
  );

  test('a tap shows at once and is saved after', () async {
    final repository = MemoryTasbihRepository();
    final container = _container(repository)..listen(tasbihProvider, (_, _) {});
    await container.read(tasbihProvider.future);
    container.read(tasbihProvider.notifier).tap();
    expect(container.read(tasbihProvider).requireValue.count, 1);
    await Future<void>.delayed(Duration.zero);
    expect(repository.state.count, 1);
    expect(repository.state.today('2026-12-21'), 1);
  });

  test(
    'a fast run of taps is folded into few writes and the last is kept',
    () async {
      final repository = MemoryTasbihRepository();
      final container = _container(repository)
        ..listen(tasbihProvider, (_, _) {});
      await container.read(tasbihProvider.future);
      final notifier = container.read(tasbihProvider.notifier);
      for (var i = 0; i < 200; i++) {
        notifier.tap();
      }
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(repository.state.count, 200);
      expect(repository.saves, lessThan(10));
    },
  );

  test('the day is read from the clock at each tap, so a day that turns or a '
      'clock that is moved is seen', () async {
    var now = DateTime(2026, 3, 28, 23, 59);
    final repository = MemoryTasbihRepository();
    final container = _container(repository, clock: () => now)
      ..listen(tasbihProvider, (_, _) {});
    await container.read(tasbihProvider.future);
    final notifier = container.read(tasbihProvider.notifier)..tap();
    // Midnight, as the clock springs forward the night before the 29th.
    now = DateTime(2026, 3, 29, 0, 1);
    notifier.tap();
    // The person sets the clock back a week.
    now = DateTime(2026, 3, 22, 12);
    notifier.tap();
    final days = container.read(tasbihProvider).requireValue.days;
    expect(days, {'2026-03-28': 1, '2026-03-29': 1, '2026-03-22': 1});
  });

  test('every choice is kept: dhikr, target, goal, screen', () async {
    final repository = MemoryTasbihRepository();
    final container = _container(repository)..listen(tasbihProvider, (_, _) {});
    await container.read(tasbihProvider.future);
    container.read(tasbihProvider.notifier)
      ..choose(TasbihSubject.custom('استغفر الله'))
      ..setTarget(TasbihTarget.hundred)
      ..setGoal(200)
      ..setKeepAwake(true);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    final saved = repository.state;
    expect(saved.subject.text, 'استغفر الله');
    expect(
      (saved.target, saved.goal, saved.keepAwake),
      (TasbihTarget.hundred, 200, true),
    );
  });

  test('a notifier given up while it writes does not fail', () async {
    final repository = MemoryTasbihRepository();
    final container = _container(repository);
    container.listen(tasbihProvider, (_, _) {});
    await container.read(tasbihProvider.future);
    container.read(tasbihProvider.notifier)
      ..tap()
      ..tap();
    container.dispose();
    // Nothing is thrown, and no write is made for the count that came while
    // the first was being written.
    await Future<void>.delayed(Duration.zero);
    expect(repository.saves, 1);
  });
}
