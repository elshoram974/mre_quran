import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/adhan/domain/adhan_settings.dart';

import '../../helpers/adhan_fixtures.dart';

void main() {
  late FakeVoiceStore store;
  late MemoryAdhanRepository adhan;
  late ProviderContainer container;

  setUp(() {
    store = FakeVoiceStore();
    adhan = MemoryAdhanRepository();
    container = ProviderContainer(
      overrides: [
        adhanPlatformProvider.overrideWithValue(FakeAdhanPlatform()),
        adhanRepositoryProvider.overrideWithValue(adhan),
        adhanCatalogSourceProvider.overrideWithValue(FakeAdhanCatalog()),
        voiceStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
  });

  /// Opens the voices as the Adhan page does, and returns how to leave it.
  Future<void Function()> open() async {
    final subscription = container.listen(adhanVoicesProvider, (_, _) {});
    await container.read(adhanVoicesProvider.future);
    return subscription.close;
  }

  test('leaving the page mid-download cancels it without an error', () async {
    final leave = await open();
    final gate = store.gate = Completer<void>();
    final download = container
        .read(adhanVoicesProvider.notifier)
        .download(kMadinahVoice);
    await pumpEventQueue();
    leave();
    await pumpEventQueue();
    gate.complete();
    await expectLater(download, completes);
    expect(store.saved, isEmpty);
  });

  test('a download that fails after the page has gone says nothing', () async {
    final leave = await open();
    final gate = store.gate = Completer<void>();
    store.crashWith = StateError('disk full');
    final download = container
        .read(adhanVoicesProvider.notifier)
        .download(kMadinahVoice);
    await pumpEventQueue();
    leave();
    await pumpEventQueue();
    gate.complete();
    await expectLater(download, completes);
  });

  test('choosing a dua that is still coming down, then leaving, chooses '
      'nothing and throws nothing', () async {
    final leave = await open();
    final gate = store.gate = Completer<void>();
    final choosing = container
        .read(adhanVoicesProvider.notifier)
        .chooseDua(AdhanDua.shaarawy);
    await pumpEventQueue();
    leave();
    await pumpEventQueue();
    gate.complete();
    await expectLater(choosing, completes);
    expect(adhan.settings.dua, AdhanDua.mishary);
  });
}
