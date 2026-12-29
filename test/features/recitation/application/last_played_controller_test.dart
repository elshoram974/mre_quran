import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/recitation/application/playlist_memory_provider.dart';
import 'package:mre_quran/features/recitation/application/last_played_provider.dart';
import 'package:mre_quran/features/recitation/application/listen_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/application/recitation_engine.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';

import '../../../helpers/memory_playlist_memory_repository.dart';
import '../../../helpers/fake_ayah_audio_store.dart';
import '../../../helpers/fake_quran_metadata_source.dart';
import '../../../helpers/fake_recitation_engine.dart';
import '../../../helpers/memory_last_played_repository.dart';
import '../../../helpers/memory_recitation_prefs_repository.dart';
import '../../../helpers/fake_istiadha_store.dart';

Future<void> _pump() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeRecitationEngine engine;
  late FakeAyahAudioStore store;
  late MemoryLastPlayedRepository last;
  late MemoryRecitationPrefsRepository prefs;
  late ProviderContainer container;
  late DateTime now;

  void build({LastPlayed? saved}) {
    engine = FakeRecitationEngine();
    store = FakeAyahAudioStore();
    last = MemoryLastPlayedRepository(saved);
    prefs = MemoryRecitationPrefsRepository();
    now = DateTime(2026);
    container = ProviderContainer(
      overrides: [
        istiadhaStoreProvider.overrideWithValue(FakeIstiadhaStore()),
        recitationEngineProvider.overrideWithValue(engine),
        durationTableProvider.overrideWith((ref, _) => null),
        ayahAudioStoreProvider.overrideWithValue(store),
        recitationHandlerProvider.overrideWith(
          (ref) async => RecitationHandler(),
        ),
        recitationLabelsProvider.overrideWith(
          (ref) => RecitationLabels(
            languageCode: 'ar',
            surahName: (s) => 'س$s',
            formatNumber: (n) => formatDigits(n, arabic: true),
          ),
        ),
        recitationPrefsRepositoryProvider.overrideWithValue(prefs),
        playlistMemoryRepositoryProvider.overrideWithValue(
          MemoryPlaylistMemoryRepository(),
        ),
        lastPlayedRepositoryProvider.overrideWithValue(last),
        lastPlayedClockProvider.overrideWithValue(() => now),
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        printedEditionProvider.overrideWithValue(MushafEditions.hafs),
        clipMapProvider.overrideWith((ref) => ClipMap.identity),
      ],
    );
    addTearDown(container.dispose);
    container.listen(recitationControllerProvider, (_, _) {});
  }

  RecitationController controller() =>
      container.read(recitationControllerProvider.notifier);
  RecitationState current() => container.read(recitationControllerProvider);

  group('saving', () {
    test('a new recitation is saved at once', () async {
      build();
      await controller().playSurah(18);
      await _pump();
      expect(last.saves, isNotEmpty);
      final saved = last.saves.last;
      expect(saved.surah, 18);
      expect(saved.kind, LastPlayedKind.surah);
      expect(saved.reciterId, current().item!.reciter.id);
      expect(container.read(lastPlayedProvider).value, saved);
    });

    test('ticks are saved at most every five seconds', () async {
      build();
      await controller().playSurah(18);
      await _pump();
      final before = last.saves.length;

      engine.tick(const Duration(seconds: 1));
      now = now.add(const Duration(seconds: 2));
      engine.tick(const Duration(seconds: 2));
      await _pump();
      expect(last.saves.length, before);

      now = now.add(const Duration(seconds: 4));
      engine.tick(const Duration(seconds: 6));
      await _pump();
      expect(last.saves.length, before + 1);
      expect(last.saves.last.positionMs, 6000);

      now = now.add(const Duration(seconds: 1));
      engine.tick(const Duration(seconds: 7));
      await _pump();
      expect(last.saves.length, before + 1);
    });

    test('a pause saves at once', () async {
      build();
      await controller().playSurah(18);
      await _pump();
      engine.tick(const Duration(seconds: 2));
      await controller().pause();
      await _pump();
      expect(last.saves.last.positionMs, 2000);
    });

    test('next saves the new recording', () async {
      build();
      await controller().playSurah(18);
      await _pump();
      // Past the basmala, which is a step of its own.
      await controller().next();
      await _pump();
      final from = current().item!.ayah;
      await controller().next();
      await _pump();
      expect(last.saves.last.ayah, from + 1);
      expect(last.saves.last.positionMs, 0);
    });

    test('stop saves the place before it drops the queue', () async {
      build();
      await controller().playSurah(18);
      await _pump();
      engine.tick(const Duration(seconds: 3));
      await controller().stop();
      await _pump();
      expect(current().isActive, isFalse);
      expect(last.value!.surah, 18);
      expect(last.value!.positionMs, 3000);
    });

    test('nothing is saved while idle', () async {
      build();
      await controller().playSurah(18);
      await _pump();
      await controller().stop();
      await _pump();
      final before = last.saves.length;
      now = now.add(const Duration(seconds: 30));
      engine.tick(const Duration(seconds: 9));
      await _pump();
      expect(last.saves.length, before);
    });

    test('nothing is saved while in error', () async {
      build();
      store.failure = AyahAudioFailure.network;
      engine.failWhen = (source) => source is NetworkRecitationSource;
      await controller().playSurah(18);
      await _pump();
      expect(current().status, RecitationStatus.error);
      final before = last.saves.length;
      now = now.add(const Duration(seconds: 30));
      engine.tick(const Duration(seconds: 9));
      await _pump();
      expect(last.saves.length, before);
    });

    test(
      'the end of the queue keeps the last recording from its start',
      () async {
        build();
        await controller().playQueue(
          RecitationQueue(<RecitationItem>[
            RecitationItem(
              reciter: RecitersCatalogue.byId('alafasy')!,
              surah: 3,
              ayah: 1,
            ),
          ]),
        );
        await _pump();
        now = now.add(const Duration(seconds: 6));
        engine.tick(const Duration(seconds: 7));
        await _pump();
        engine.finish();
        await _pump();
        expect(last.value!.ayah, 1);
        expect(last.value!.positionMs, 0);
      },
    );

    test('an unchanged record is not written again', () async {
      build();
      await controller().playSurah(18);
      await _pump();
      final before = last.saves.length;
      await controller().pause();
      await controller().pause();
      await _pump();
      expect(last.saves.length, lessThanOrEqualTo(before + 1));
    });
  });

  group('resumeLastPlayed', () {
    test('does nothing when nothing was saved', () async {
      build();
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().isActive, isFalse);
      expect(engine.setCalls, isEmpty);
    });

    test('plays the saved surah from the saved ayah, at its place', () async {
      build(
        saved: const LastPlayed(
          reciterId: 'alafasy',
          kind: LastPlayedKind.surah,
          surah: 18,
          ayah: 5,
          positionMs: 6500,
        ),
      );
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().status, RecitationStatus.playing);
      expect(current().item!.surah, 18);
      expect(current().item!.ayah, 5);
      expect(current().item!.reciter.id, 'alafasy');
      engine.length(const Duration(seconds: 20));
      await _pump();
      expect(engine.lastSeek, const Duration(milliseconds: 6500));
    });

    test('a place after the basmala goes into the ayah', () async {
      build(
        saved: const LastPlayed(
          reciterId: 'alafasy',
          kind: LastPlayedKind.surah,
          surah: 113,
          ayah: 1,
          positionMs: 6000,
        ),
      );
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().item!.hasBasmala, isTrue);
      engine.length(const Duration(seconds: 3));
      await _pump();
      expect(
        (engine.lastSeek, engine.lastSeekIndex),
        (const Duration(seconds: 3), 1),
      );
    });

    test('a place within the basmala stays in it', () async {
      build(
        saved: const LastPlayed(
          reciterId: 'alafasy',
          kind: LastPlayedKind.surah,
          surah: 113,
          ayah: 1,
          positionMs: 3500,
        ),
      );
      await controller().resumeLastPlayed();
      await _pump();
      engine.length(const Duration(seconds: 4));
      await _pump();
      expect(
        (engine.lastSeek, engine.lastSeekIndex),
        (const Duration(milliseconds: 3500), null),
      );
    });

    test('a place within a second of the end starts from zero', () async {
      build(
        saved: const LastPlayed(
          reciterId: 'alafasy',
          kind: LastPlayedKind.ayahRange,
          surah: 36,
          ayah: 3,
          positionMs: 9500,
        ),
      );
      await controller().resumeLastPlayed();
      await _pump();
      engine.length(const Duration(seconds: 10));
      await _pump();
      expect(engine.lastSeek, isNull);
    });

    test('a place near the end of a pair starts it from zero', () async {
      build(
        saved: const LastPlayed(
          reciterId: 'alafasy',
          kind: LastPlayedKind.surah,
          surah: 113,
          ayah: 1,
          positionMs: 7500,
        ),
      );
      await controller().resumeLastPlayed();
      await _pump();
      engine.length(const Duration(seconds: 3));
      await _pump();
      engine.length(const Duration(seconds: 5));
      await _pump();
      expect((engine.lastSeek, engine.lastSeekIndex), (Duration.zero, 0));
    });

    test('a newer request wins over a resume in progress', () async {
      build(
        saved: const LastPlayed(
          reciterId: 'alafasy',
          kind: LastPlayedKind.surah,
          surah: 18,
          ayah: 5,
          positionMs: 6500,
        ),
      );
      final resume = controller().resumeLastPlayed();
      await controller().playQueue(
        RecitationQueue(<RecitationItem>[
          RecitationItem(
            reciter: RecitersCatalogue.byId('alafasy')!,
            surah: 3,
            ayah: 7,
          ),
        ]),
      );
      await resume;
      engine.length(const Duration(seconds: 30));
      await _pump();
      expect(current().item!.surah, 3);
      expect(engine.lastSeek, isNull);
    });

    test('a short place starts the recording again', () async {
      build(
        saved: const LastPlayed(
          reciterId: 'alafasy',
          kind: LastPlayedKind.ayahRange,
          surah: 36,
          ayah: 3,
          positionMs: 1200,
        ),
      );
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().item!.ayah, 3);
      expect(engine.lastSeek, isNull);
    });

    test('an ayah range stops where it did', () async {
      build(
        saved: const LastPlayed(
          reciterId: 'alafasy',
          kind: LastPlayedKind.ayahRange,
          surah: 2,
          ayah: 255,
          endAyah: 255,
        ),
      );
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().queue.length, 1);
      expect(current().item!.ayah, 255);
    });

    test('the saved reciter becomes the current one', () async {
      final other = RecitersCatalogue.of('hafs')
          .firstWhere((r) => r.id != RecitersCatalogue.defaultOf('hafs').id);
      build(
        saved: LastPlayed(
          reciterId: other.id,
          kind: LastPlayedKind.surah,
          surah: 67,
          ayah: 1,
        ),
      );
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().item!.reciter, other);
      expect(container.read(currentReciterProvider), other);
    });

    test('an unknown reciter falls back to the current one', () async {
      build(
        saved: const LastPlayed(
          reciterId: 'gone',
          kind: LastPlayedKind.surah,
          surah: 67,
          ayah: 1,
        ),
      );
      await controller().resumeLastPlayed();
      await _pump();
      expect(current().item!.reciter, container.read(currentReciterProvider));
    });
  });

  group('savedSurahProvider', () {
    SurahSaved read(int surah) => container.read(
      savedSurahProvider((reciterId: 'alafasy', surah: surah)),
    );
    Future<void> load() =>
        container.read(savedCountsProvider('alafasy').future);

    test('none, partial and full', () async {
      build();
      for (var a = 1; a <= 3; a++) {
        store.saved.add(FakeAyahAudioStore.key('alafasy', 3, a));
      }
      for (var a = 1; a <= 7; a++) {
        store.saved.add(FakeAyahAudioStore.key('alafasy', 1, a));
      }
      store.saved
        ..add(FakeAyahAudioStore.key('alafasy', 0, 0))
        ..add(FakeAyahAudioStore.key('other', 2, 1));
      await container.read(quranMetadataProvider.future);
      await load();
      expect(read(1), SurahSaved.full);
      expect(read(2), SurahSaved.none);
      expect(read(3), SurahSaved.partial);
    });

    test('twenty rows scan the store once', () async {
      build();
      await container.read(quranMetadataProvider.future);
      for (var s = 1; s <= 20; s++) {
        container.listen(
          savedSurahProvider((reciterId: 'alafasy', surah: s)),
          (_, _) {},
        );
      }
      await load();
      expect(store.scans, 1);
    });

    test('it is looked at again when playback starts', () async {
      build();
      await container.read(quranMetadataProvider.future);
      container.listen(
        savedSurahProvider((reciterId: 'alafasy', surah: 1)),
        (_, _) {},
      );
      await load();
      expect(read(1), SurahSaved.none);
      for (var a = 1; a <= 7; a++) {
        store.saved.add(FakeAyahAudioStore.key('alafasy', 1, a));
      }
      await controller().playSurah(1);
      await _pump();
      await load();
      expect(read(1), SurahSaved.full);
    });
  });
}
