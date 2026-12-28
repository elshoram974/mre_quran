import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/application/recitation_engine.dart';
import 'package:mre_quran/features/recitation/application/recitation_source_resolver.dart';
import 'package:mre_quran/features/recitation/data/audio_host_health.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/ayah_clip_url.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

import '../../../helpers/fake_ayah_audio_store.dart';

/// Nothing stops because one server does (D-258, D-260).
void main() {
  final reciter = RecitersCatalogue.byId('qalon-husary')!;
  final item = RecitationItem(reciter: reciter, surah: 2, ayah: 5);
  final own = surahRecordingUri(reciter, 2);
  final mirror = surahMirrorUri(own)!;

  RecitationSourceResolver resolver(
    FakeAyahAudioStore store, {
    Set<Uri> heard = const {},
    AudioHostHealth? health,
  }) => RecitationSourceResolver(
    store,
    clipOf: (_) async =>
        (start: const Duration(seconds: 30), end: const Duration(seconds: 40)),
    online: () async => true,
    keptWhole: (url) async => heard.contains(url),
    mirrorOf: surahMirrorUri,
    health: health,
  );

  Future<Uri> played(RecitationSourceResolver resolver) async =>
      ((await resolver.resolve(item)) as NetworkRecitationSource).uri;

  test('every reciter but those of D-285 has somewhere else to be had '
      'from', () {
    // mp3quran's alone: no file for each ayah, and no copy of the app's own.
    const alone = {
      'salimi',
      'jalil',
      'baleela',
      'abkar',
      'kurdi',
      'luhaidan',
      'yamani',
      'oosi',
      'banna',
      'mustafa-ismail-surah',
    };
    for (final r in RecitersCatalogue.all.where((r) => !alone.contains(r.id))) {
      expect(
        r.hasAyahClips || (r.recording?.mirrored ?? false),
        isTrue,
        reason: r.id,
      );
    }
  });

  test('the second address is the release of the same file', () {
    expect(
      '$mirror',
      'https://github.com/elshoram974/mre_quran_global/releases/download/'
          'recitations-mahmoud-husary-r5/002.mp3',
    );
    final other = RecitersCatalogue.byId('alafasy')!;
    expect(surahMirrorUri(surahRecordingUri(other, 2)), isNull);
  });

  test(
    'a surah its host will not give is played from the second one',
    () async {
      final store = FakeAyahAudioStore();
      final subject = resolver(store);
      expect(await played(subject), own);
      store.onProbe = (url) {
        if (url == own) {
          throw const AyahAudioException(
            AyahAudioFailure.notFound,
            status: 404,
          );
        }
      };
      expect(await subject.recover(item), isTrue);
      expect(await played(subject), mirror);
    },
  );

  test('with neither answering, the reason is told', () async {
    final store = FakeAyahAudioStore();
    final subject = resolver(store);
    store.onProbe = (_) =>
        throw const AyahAudioException(AyahAudioFailure.network, status: 500);
    expect(await subject.recover(item), isTrue);
    await expectLater(
      subject.recover(item),
      throwsA(isA<AyahAudioException>()),
    );
  });

  test('a surah heard from either address plays from there', () async {
    final store = FakeAyahAudioStore();
    final health = AudioHostHealth()..failed(own);
    expect(await played(resolver(store, health: health)), mirror);
    expect(await played(resolver(store, health: health, heard: {own})), own);
    expect(await played(resolver(store, heard: {mirror})), mirror);
  });
}
