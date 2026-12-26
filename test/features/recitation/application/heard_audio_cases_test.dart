import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/application/recitation_engine.dart';
import 'package:mre_quran/features/recitation/application/recitation_source_resolver.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_store.dart';
import 'package:mre_quran/features/recitation/data/ayah_clip_url.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

import '../../../helpers/fake_ayah_audio_store.dart';

/// What is kept from listening, and a phone with no room (D-256, D-258).
void main() {
  final reciter = RecitersCatalogue.byId('alafasy')!;
  final item = RecitationItem(reciter: reciter, surah: 2, ayah: 5);
  final surahUrl = surahRecordingUri(reciter, 2);
  late FakeAyahAudioStore store;
  var online = true;
  var heard = <Uri>{};

  RecitationSourceResolver resolver() => RecitationSourceResolver(
    store,
    clipOf: (_) async =>
        (start: const Duration(seconds: 30), end: const Duration(seconds: 40)),
    ayahItemOf: (item) async => item,
    online: () async => online,
    keptWhole: (url) async => heard.contains(url),
  );

  setUp(() {
    store = FakeAyahAudioStore();
    online = true;
    heard = <Uri>{};
  });

  test('a surah heard to its end counts as on the phone', () async {
    expect(await resolver().isSaved(item), isFalse);
    heard = {surahUrl};
    expect(await resolver().isSaved(item), isTrue);
  });

  test(
    'offline, a heard surah plays itself, not the saved ayah file',
    () async {
      online = false;
      store.saved.add('alafasy/2/5');
      final alone = await resolver().resolve(item);
      expect(alone, isA<FileRecitationSource>());
      heard = {surahUrl};
      final kept = await resolver().resolve(item);
      expect((kept as NetworkRecitationSource).uri, surahUrl);
    },
  );

  test('only a full disk counts as no room', () {
    bool full(int code) =>
        isNoSpace(FileSystemException('write failed', '/x', OSError('', code)));
    expect(full(28), isTrue);
    expect(full(2), isFalse);
    expect(isNoSpace(const FileSystemException('gone')), isFalse);
  });

  test('a kept recording that will not play is dropped', () async {
    final dropped = <Uri>[];
    await RecitationSourceResolver(
      store,
      forgetKept: (url) async => dropped.add(url),
    ).discard(item);
    expect(dropped, [surahUrl]);
  });

  test(
    'with no room to save an ayah, it is only asked for, to stream',
    () async {
      final perAyah = RecitationItem(
        reciter: RecitersCatalogue.byId('warsh-dosary')!,
        surah: 2,
        ayah: 5,
      );
      store.failure = AyahAudioFailure.storage;
      var probed = false;
      store.onProbe = (_) => probed = true;
      await resolver().recover(perAyah);
      expect(probed, isTrue);
    },
  );
}
