import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/adhan/data/voice_store.dart';
import 'package:mre_quran/features/adhan/domain/adhan_settings.dart';

import '../../helpers/adhan_fixtures.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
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

  VoiceStatus statusOf(String id) =>
      container.read(adhanVoicesProvider).value!.statusOf(id);

  test('a download cut off while the app was away starts again by itself, '
      'and arrives', () async {
    await open();
    final gate = store.gate = Completer<void>();
    store.failNext.add(VoiceDownloadFailure.network);
    final download = container
        .read(adhanVoicesProvider.notifier)
        .download(kMadinahVoice);
    await pumpEventQueue();
    // The person goes to the home screen and comes back.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    store.gate = null;
    gate.complete();
    await download;
    expect(store.downloads, 2);
    expect(store.saved, contains(kMadinahVoice.id));
    expect(statusOf(kMadinahVoice.id), isA<VoiceReady>());
  });

  test('a download that fails with the app open says so, and is not tried '
      'again by itself', () async {
    await open();
    store.failNext.add(VoiceDownloadFailure.network);
    await container.read(adhanVoicesProvider.notifier).download(kMadinahVoice);
    expect(store.downloads, 1);
    expect(
      statusOf(kMadinahVoice.id),
      isA<VoiceAvailable>().having(
        (status) => status.failure,
        'failure',
        VoiceDownloadFailure.network,
      ),
    );
  });
}
