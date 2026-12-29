import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/application/recitation_storage_providers.dart';

import '../../../helpers/fake_ayah_audio_store.dart';

void main() {
  late FakeAyahAudioStore store;
  var cap = 3000;
  var kept = <String>{'alafasy'};
  late RecitationStorageKeeper keeper;

  setUp(() {
    store = FakeAyahAudioStore();
    cap = 3000;
    kept = {'alafasy'};
    keeper = RecitationStorageKeeper(
      store: store,
      capBytes: () async => cap,
      keepReciters: () => kept,
      debounce: const Duration(milliseconds: 20),
    );
    addTearDown(keeper.dispose);
  });

  Future<void> wait([int ms = 80]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  test('start trims once to the cap, sparing the current reciter and what '
      'was just used', () async {
    store.put('alafasy', 1, 3, used: DateTime(2026, 1, 1));
    store.put('husary', 1, 3, used: DateTime(2026, 2, 1));
    keeper.start();
    keeper.start();
    await wait();
    // The second run is the one the first one's own deletes set off: it
    // finds nothing more to free.
    expect(store.trims, hasLength(2));
    final (max, spared, recent) = store.trims.first;
    expect(max, 3000);
    expect(spared, {'alafasy'});
    expect(recent, keeperSpareRecent);
    expect(await store.totalBytes(), 3000);
    expect(store.saved.every((k) => k.startsWith('alafasy/')), isTrue);
  });

  // testWidgets for its clock: the first trim and the one it sets off are
  // a few milliseconds apart, too close to time on a busy machine.
  testWidgets('a save trims a moment later, once for several', (tester) async {
    keeper.start();
    await tester.pump(const Duration(milliseconds: 80));
    store.trims.clear();
    store.put('husary', 1, 5);
    // The fake announces deletes and trims, as the real store does a save.
    await store.deleteFiles('nobody', [(9, 1)]);
    await store.deleteFiles('nobody', [(9, 1)]);
    await tester.pump(const Duration(milliseconds: 30));
    expect(store.trims, hasLength(1));
    await tester.pump(const Duration(milliseconds: 80));
    expect(await store.totalBytes(), lessThanOrEqualTo(3000));
  });

  test('no cap, no trim', () async {
    cap = 0;
    store.put('husary', 1, 9);
    keeper.start();
    await wait();
    expect(store.trims, isEmpty);
    expect(store.saved, hasLength(9));
  });

  test('a failing store never throws', () async {
    final failing = RecitationStorageKeeper(
      store: store,
      capBytes: () async => throw StateError('prefs'),
      keepReciters: () => const {},
    );
    addTearDown(failing.dispose);
    expect(await failing.trimNow(), 0);
  });

  test('after dispose nothing is trimmed', () async {
    keeper.start();
    await wait();
    store.trims.clear();
    keeper.dispose();
    await store.deleteAll();
    await wait();
    expect(store.trims, isEmpty);
  });
}
