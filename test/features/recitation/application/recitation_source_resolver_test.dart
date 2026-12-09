import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/application/recitation_engine.dart';
import 'package:mre_quran/features/recitation/application/recitation_source_resolver.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

import '../../../helpers/fake_ayah_audio_store.dart';

void main() {
  final reciter = RecitersCatalogue.byId('alafasy')!;
  late FakeAyahAudioStore store;
  late RecitationSourceResolver resolver;

  RecitationItem ayah(int a) =>
      RecitationItem(reciter: reciter, surah: 2, ayah: a);

  setUp(() {
    store = FakeAyahAudioStore();
    resolver = RecitationSourceResolver(store);
  });

  test('a saved file is played from the phone and marked used', () async {
    store.saved.add('alafasy/2/1');
    final source = await resolver.resolve(ayah(1));
    expect(source, isA<FileRecitationSource>());
    expect(store.saves, isEmpty);
    await Future<void>.delayed(Duration.zero);
    expect(store.used, ['alafasy/2/1']);
  });

  test('an unsaved clip streams and is kept in the background', () async {
    final source = await resolver.resolve(ayah(1));
    expect(source, isA<NetworkRecitationSource>());
    expect(
      (source as NetworkRecitationSource).uri.toString(),
      'https://everyayah.com/data/Alafasy_128kbps/002001.mp3',
    );
    await Future<void>.delayed(Duration.zero);
    expect(store.saves, ['alafasy/2/1']);
    // The next time it is local, and nothing is saved again.
    expect(await resolver.resolve(ayah(1)), isA<FileRecitationSource>());
    await Future<void>.delayed(Duration.zero);
    expect(store.saves, ['alafasy/2/1']);
  });

  test('a failed save is swallowed', () async {
    store.failure = AyahAudioFailure.network;
    expect(await resolver.resolve(ayah(1)), isA<NetworkRecitationSource>());
    await Future<void>.delayed(Duration.zero);
    expect(store.saved, isEmpty);
  });

  test('prefetch saves the next three that are not saved', () async {
    store.saved.add('alafasy/2/3');
    resolver.prefetch([ayah(2), ayah(3), ayah(4), ayah(5), ayah(6)]);
    await Future<void>.delayed(Duration.zero);
    expect(store.saves, unorderedEquals(['alafasy/2/2', 'alafasy/2/4']));
    expect(store.saved, containsAll(['alafasy/2/2', 'alafasy/2/4']));
    expect(store.saved, isNot(contains('alafasy/2/5')));
  });

  test('prefetch failures never throw', () async {
    store.failure = AyahAudioFailure.busy;
    resolver.prefetch([ayah(2)]);
    await Future<void>.delayed(Duration.zero);
    expect(store.saves, ['alafasy/2/2']);
  });

  test('a cancelled prefetch does not save', () async {
    resolver
      ..prefetch([ayah(2)])
      ..cancelPrefetch();
    await Future<void>.delayed(Duration.zero);
    expect(store.saved, isEmpty);
  });

  test('basmala uses the shared key of the reciter file', () {
    final own = RecitationItem.basmala(reciter: reciter, surah: 3);
    expect(RecitationSourceResolver.storeKey(own), (0, 0));
    final fatiha = RecitationItem.basmala(
      reciter: RecitersCatalogue.all.firstWhere(
        (r) => r.basmalaFile == '001001.mp3',
      ),
      surah: 3,
    );
    expect(RecitationSourceResolver.storeKey(fatiha), (1, 1));
  });

  test('recover throws why the clip cannot be had', () async {
    store.failure = AyahAudioFailure.notFound;
    await expectLater(
      resolver.recover(ayah(1)),
      throwsA(
        isA<AyahAudioException>().having(
          (e) => e.failure,
          'failure',
          AyahAudioFailure.notFound,
        ),
      ),
    );
  });
}
