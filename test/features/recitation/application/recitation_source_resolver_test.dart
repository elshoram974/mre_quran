import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/config/app_config.dart';
import 'package:mre_quran/features/recitation/application/recitation_engine.dart';
import 'package:mre_quran/features/recitation/application/recitation_source_resolver.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/data/clip_skips.dart';
import 'package:mre_quran/features/recitation/domain/clip_skip.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';

import '../../../helpers/fake_ayah_audio_store.dart';
import '../../../helpers/per_ayah_reciters.dart';

void main() {
  usePerAyahReciters();
  final reciter = RecitersCatalogue.byId('alafasy')!;
  late FakeAyahAudioStore store;
  late RecitationSourceResolver resolver;

  RecitationItem ayah(int a) =>
      RecitationItem(reciter: reciter, surah: 2, ayah: a);

  setUp(() {
    store = FakeAyahAudioStore();
    resolver = RecitationSourceResolver(store);
  });

  test('with keeping off, listening saves no file', () async {
    var keep = false;
    resolver = RecitationSourceResolver(store, keeps: () async => keep);
    final source = await resolver.resolve(ayah(1));
    expect(source, isA<NetworkRecitationSource>());
    resolver.prefetch([ayah(2), ayah(3)]);
    expect(await resolver.recover(ayah(1)), isFalse);
    await Future<void>.delayed(Duration.zero);
    expect(store.saves, isEmpty);

    // Back on, the same listening is kept again.
    keep = true;
    await resolver.resolve(ayah(2));
    await Future<void>.delayed(Duration.zero);
    expect(store.saves, isNotEmpty);
  });

  test('nothing is saved while the choice is still being read', () async {
    final choice = Completer<bool>();
    resolver = RecitationSourceResolver(store, keeps: () => choice.future);
    await resolver.resolve(ayah(1));
    resolver.prefetch([ayah(2)]);
    await Future<void>.delayed(Duration.zero);
    expect(store.saves, isEmpty);
    choice.complete(false);
    await Future<void>.delayed(Duration.zero);
    expect(store.saves, isEmpty);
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

  test('a file that runs into the next ayah stops before it', () async {
    final jazaery = RecitersCatalogue.byId('warsh-jazaery')!;
    RecitationItem kahf(int a) =>
        RecitationItem(reciter: jazaery, surah: 18, ayah: a);
    const end = Duration(milliseconds: 8660);
    expect((await resolver.resolve(kahf(23))).end, end);
    store.saved.add('warsh-jazaery/18/23');
    expect((await resolver.resolve(kahf(23))).end, end);
    expect((await resolver.resolve(kahf(24))).end, isNull);
  });

  group('a word the file before took (D-251)', () {
    final bukhatir = RecitersCatalogue.byId('bukhatir')!;
    final next = RecitationItem(reciter: bukhatir, surah: 2, ayah: 59);

    test('streams from that file', () async {
      final lead = (await resolver.resolve(next)).lead!;
      expect(lead.length, const Duration(milliseconds: 348));
      expect(lead.source.start, const Duration(milliseconds: 17650));
      expect(
        (lead.source as NetworkRecitationSource).uri.path,
        endsWith('/002058.mp3'),
      );
    });

    test('comes from the phone when that file is saved', () async {
      store.saved.addAll(['bukhatir/2/58', 'bukhatir/2/59']);
      final source = await resolver.resolve(next);
      expect(source.lead!.source, isA<FileRecitationSource>());
    });

    test('is left out, and saved for next time, rather than make a saved '
        'ayah need the network', () async {
      store.saved.add('bukhatir/2/59');
      expect((await resolver.resolve(next)).lead, isNull);
      await Future<void>.delayed(Duration.zero);
      expect(store.saves, ['bukhatir/2/58']);
    });
  });

  group('the Warsh basmalas (D-251)', () {
    RecitationItem opening(String id) => RecitationItem(
      reciter: RecitersCatalogue.byId(id)!,
      surah: 112,
      ayah: 1,
      hasBasmala: true,
    );

    test('one said inside the first file is played from it, apart from the '
        'ayah', () async {
      final item = opening('warsh-jazaery');
      final basmala = await resolver.resolve(item, basmala: true);
      final ayah = await resolver.resolve(item);
      expect(basmala.end, isNotNull);
      expect(ayah.start, basmala.end);
      await Future<void>.delayed(Duration.zero);
      expect(store.saves.toSet(), {'warsh-jazaery/112/1'});
    });

    test('one added later is silent rather than make a saved ayah need the '
        'network', () async {
      store.saved.add('warsh-dosary/112/1');
      final source = await resolver.resolve(
        opening('warsh-dosary'),
        basmala: true,
      );
      expect(source, isA<FileRecitationSource>());
      expect(source.end, const Duration(milliseconds: 1));
      await Future<void>.delayed(Duration.zero);
      expect(store.saves, ['warsh-dosary/1/1']);
    });
  });

  test('half an ayah is played from, or up to, where it divides', () async {
    final dosary = RecitersCatalogue.byId('warsh-dosary')!;
    RecitationItem kursi(AyahHalf half) =>
        RecitationItem(reciter: dosary, surah: 2, ayah: 255, half: half);
    final first = await resolver.resolve(kursi(AyahHalf.first));
    final second = await resolver.resolve(kursi(AyahHalf.second));
    expect(first.start, isNull);
    expect(first.end, const Duration(milliseconds: 11610));
    expect(second.start, first.end);
    expect(second.end, isNull);
  });

  group('what is stepped over', () {
    final teacher = RecitersCatalogue.byId('minshawi-teacher')!;
    RecitationItem kursi(Reciter reciter) =>
        RecitationItem(reciter: reciter, surah: 2, ayah: 255);

    test('a streamed clip of the teacher carries its stretch', () async {
      final source = await resolver.resolve(kursi(teacher));
      expect(source, isA<NetworkRecitationSource>());
      expect(source.skips, ClipSkips.of('minshawi-teacher', 2, 255));
      expect(source.skips, isNotEmpty);
    });

    test('so does the saved file', () async {
      store.saved.add('minshawi-teacher/2/255');
      final source = await resolver.resolve(kursi(teacher));
      expect(source, isA<FileRecitationSource>());
      expect(source.skips, ClipSkips.of('minshawi-teacher', 2, 255));
    });

    test('other ayat and other voices carry none', () async {
      expect(
        (await resolver.resolve(
          RecitationItem(reciter: teacher, surah: 2, ayah: 254),
        )).skips,
        isEmpty,
      );
      expect((await resolver.resolve(kursi(reciter))).skips, isEmpty);
    });

    test('a basmala never does', () async {
      final own = RecitationItem(reciter: teacher, surah: 2, ayah: 1);
      expect((await resolver.resolve(own, basmala: true)).skips, isEmpty);
    });

    test('sources with other stretches are not equal', () {
      const uri = 'https://example.test/a.mp3';
      const stretch = ClipSkip(Duration(seconds: 1), Duration(seconds: 2));
      expect(
        NetworkRecitationSource(Uri.parse(uri), skips: const [stretch]),
        isNot(NetworkRecitationSource(Uri.parse(uri))),
      );
      expect(
        NetworkRecitationSource(Uri.parse(uri), skips: const [stretch]),
        NetworkRecitationSource(Uri.parse(uri), skips: const [stretch]),
      );
      expect(
        const FileRecitationSource('/a', skips: [stretch]),
        isNot(const FileRecitationSource('/a')),
      );
      expect(
        const FileRecitationSource('/a', skips: [stretch]),
        const FileRecitationSource('/a', skips: [stretch]),
      );
    });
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
    final own = RecitationItem(
      reciter: reciter,
      surah: 3,
      ayah: 1,
      hasBasmala: true,
    );
    expect(RecitationSourceResolver.storeKey(own, basmala: true), (0, 0));
    expect(RecitationSourceResolver.storeKey(own), (3, 1));
    final fatiha = RecitationItem(
      reciter: RecitersCatalogue.all.firstWhere(
        (r) => r.basmalaFile == '001001.mp3',
      ),
      surah: 3,
      ayah: 1,
      hasBasmala: true,
    );
    expect(RecitationSourceResolver.storeKey(fatiha, basmala: true), (1, 1));
  });

  test('an opening ayah plays its basmala first, saved apart', () async {
    final opening = RecitationItem(
      reciter: reciter,
      surah: 3,
      ayah: 1,
      hasBasmala: true,
    );
    final basmala = await resolver.resolve(opening, basmala: true);
    expect(
      (basmala as NetworkRecitationSource).uri.path,
      endsWith('/Alafasy_128kbps/bismillah.mp3'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(store.saves, ['alafasy/0/0']);
    expect(await resolver.isSaved(opening), isFalse);
    await resolver.resolve(opening);
    await Future<void>.delayed(Duration.zero);
    expect(await resolver.isSaved(opening), isTrue);
  });

  test('prefetch saves the basmala of an opening ayah too', () async {
    final opening = RecitationItem(
      reciter: reciter,
      surah: 3,
      ayah: 1,
      hasBasmala: true,
    );
    resolver.prefetch([opening]);
    await Future<void>.delayed(Duration.zero);
    expect(store.saved, {'alafasy/0/0', 'alafasy/3/1'});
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

  group('a reciter whose recording is one for each surah', () {
    final qalon = RecitersCatalogue.byId('qalon-hudhaify')!;
    RecitationItem unit(int a) =>
        RecitationItem(reciter: qalon, surah: 2, ayah: a);
    const clip = (
      start: Duration(milliseconds: 4000),
      end: Duration(milliseconds: 9500) as Duration?,
    );

    RecitationSourceResolver clipped([SurahClip? of = clip]) =>
        RecitationSourceResolver(store, clipOf: (_) async => of);

    test('streams the clip of the surah file, and keeps nothing', () async {
      final source = await clipped().resolve(unit(3));
      expect(source, isA<NetworkRecitationSource>());
      expect(
        (source as NetworkRecitationSource).uri.toString(),
        'https://cdn.mp3quran.net/audio/ali-hudhaifi/r2/002.mp3',
      );
      expect(source.start, clip.start);
      expect(source.end, clip.end);
      await Future<void>.delayed(Duration.zero);
      expect(store.saves, isEmpty);
    });

    group('what follows in the recording is loaded with it', () {
      // Ayahs of ten seconds each, after five seconds that open the surah.
      SurahClip ayah(int n) => (
        start: Duration(seconds: 10 * n - 5),
        end: n == 7 ? null : Duration(seconds: 10 * n + 5),
      );
      RecitationSourceResolver timed() => RecitationSourceResolver(
        store,
        clipOf: (item) async => ayah(item.ayah),
      );

      test('up to the last ayah that goes on', () async {
        final source = await timed().resolve(
          unit(3),
          following: [unit(4), unit(5), unit(3)],
        );
        expect(source.end, ayah(3).end);
        expect(source.goesOn, isTrue);
        expect(source.loadedTo, ayah(5).end);
      });

      test('to the end of the recording with the last ayah', () async {
        final source = await timed().resolve(
          unit(6),
          following: [
            unit(7),
            RecitationItem(reciter: qalon, surah: 3, ayah: 1),
          ],
        );
        expect((source.goesOn, source.loadedTo), (true, null));
      });

      test('nothing of another ayah or surah', () async {
        for (final next in [
          unit(3),
          unit(5),
          RecitationItem(reciter: qalon, surah: 3, ayah: 4),
        ]) {
          final source = await timed().resolve(unit(3), following: [next]);
          expect((source.goesOn, source.loadedTo), (false, null));
        }
      });

      test('the opening of a surah runs into its first ayah', () async {
        final source = await timed().resolve(
          unit(1),
          basmala: true,
          following: [unit(1), unit(2)],
        );
        expect((source.start, source.end), (Duration.zero, ayah(1).start));
        expect(source.loadedTo, ayah(2).end);
        expect(source.runsInto(await timed().resolve(unit(1))), isTrue);
      });

      test('from the saved file too', () async {
        store.saved.add('qalon-hudhaify/2/0');
        final source = await timed().resolve(unit(1), following: [unit(2)]);
        expect(source, isA<FileRecitationSource>());
        expect(source.loadedTo, ayah(2).end);
      });
    });

    test('plays the same clip from the saved surah file', () async {
      store.saved.add('qalon-hudhaify/2/0');
      final source = await clipped().resolve(unit(3));
      expect(source, isA<FileRecitationSource>());
      expect(source.start, clip.start);
      expect(source.end, clip.end);
      await Future<void>.delayed(Duration.zero);
      expect(store.used, ['qalon-hudhaify/2/0']);
      expect(await clipped().isSaved(unit(7)), isTrue);
    });

    test('a surah the app serves itself streams from its host', () async {
      final husary = RecitersCatalogue.byId('qalon-husary')!;
      for (final (surah, address) in [
        (39, '${AppConfig.hostedRecordingBase}mahmoud-husary/r5/039.mp3'),
        (2, '${AppConfig.surahRecordingBase}mahmoud-husary/r5/002.mp3'),
      ]) {
        final source = await clipped().resolve(
          RecitationItem(reciter: husary, surah: surah, ayah: 3),
        );
        expect((source as NetworkRecitationSource).uri.toString(), address);
      }
      expect((husary.kbpsOf(39), husary.kbpsOf(2)), (224, 128));
    });

    test('every ayah of a surah is the one file', () {
      expect(RecitationSourceResolver.storeKey(unit(1)), (2, 0));
      expect(RecitationSourceResolver.storeKey(unit(200)), (2, 0));
    });

    test('the last ayah of a surah has no end', () async {
      final source = await clipped((
        start: const Duration(seconds: 90),
        end: null,
      )).resolve(unit(286));
      expect(source.end, isNull);
    });

    test('an ayah the reading does not count is not found', () async {
      await expectLater(
        clipped(null).resolve(unit(1)),
        throwsA(
          isA<AyahAudioException>().having(
            (e) => e.failure,
            'failure',
            AyahAudioFailure.notFound,
          ),
        ),
      );
    });

    test('is never prefetched', () async {
      clipped().prefetch([unit(1), unit(2)]);
      await Future<void>.delayed(Duration.zero);
      expect(store.saves, isEmpty);
    });

    test('is checked, not downloaded, to see why it cannot play', () async {
      await clipped().recover(unit(2));
      expect(store.probes, [
        'https://cdn.mp3quran.net/audio/ali-hudhaifi/r2/002.mp3',
      ]);
      expect(store.saves, isEmpty);
      store.failure = AyahAudioFailure.network;
      await expectLater(
        clipped().recover(unit(2)),
        throwsA(isA<AyahAudioException>()),
      );
    });
  });
}
