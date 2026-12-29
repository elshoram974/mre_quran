import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/downloads/download_job.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';
import 'package:mre_quran/core/remote_config/remote_values_provider.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/downloads_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_storage_providers.dart';
import 'package:mre_quran/features/recitation/data/downloads_repository.dart';
import 'package:mre_quran/features/recitation/data/ayah_clip_url.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/audio_download.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';

import '../../../helpers/fake_audio_downloader.dart';
import '../../../helpers/fake_ayah_audio_store.dart';
import '../../../helpers/fake_quran_metadata_source.dart';
import '../../../helpers/fake_heard_audio.dart';
import '../../../helpers/memory_recitation_prefs_repository.dart';
import '../../../helpers/memory_settings_repository.dart';
import '../../../helpers/per_ayah_reciters.dart';

class _Job implements DownloadJob {
  int kept = 0;

  @override
  Future<void> keep() async => kept++;
}

final _pinnedProvider = FutureProvider(pinnedRecordings);

void main() {
  usePerAyahReciters();
  late FakeAyahAudioStore store;
  late FakeAudioDownloader downloader;
  late MemoryDownloadsRepository repo;
  final reciter = RecitersCatalogue.defaultOf('hafs');
  AyahSpan surah(int n, int ayahs) =>
      (from: AyahRef(n, 1), to: AyahRef(n, ayahs));

  late _Switch mirrors;
  late _Job job;

  ProviderContainer container([List<Override> more = const []]) {
    final c = ProviderContainer(
      overrides: [
        ...more,
        ayahAudioStoreProvider.overrideWithValue(store),
        audioDownloaderProvider.overrideWithValue(downloader),
        downloadJobProvider.overrideWithValue(job),
        remoteConfigSourceProvider.overrideWithValue(mirrors),
        downloadsRepositoryProvider.overrideWithValue(repo),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  setUp(() {
    store = FakeAyahAudioStore();
    downloader = FakeAudioDownloader(store);
    repo = MemoryDownloadsRepository();
    mirrors = _Switch();
    job = _Job();
  });

  test('downloads what is missing and ends saved', () async {
    final c = container();
    final notifier = c.read(downloadsProvider.notifier);
    store.put(reciter.id, 112, 2);
    await notifier.add(reciter, [surah(112, 4)]);
    await settle();
    // Ayahs 3 and 4 only (the basmala aside).
    expect(
      downloader.queued
          .where((t) => t.file.surah == 112)
          .map((t) => t.file.ayah),
      [3, 4],
    );
    expect(downloader.notificationAsks, 1);
    downloader.finish();
    await settle();
    final state = c.read(downloadsProvider).requireValue;
    expect(state.statusOf(state.entries.single), DownloadStatus.saved);
    expect(state.activeId, isNull);
  });

  group('with the app closed and opened again', () {
    test('a batch handed over keeps the background job', () async {
      await container().read(downloadsProvider.notifier).add(reciter, [
        surah(112, 4),
      ]);
      await settle();
      expect(job.kept, 1);
    });

    test(
      'a batch the system still holds is followed, not asked again',
      () async {
        final first = container();
        await first.read(downloadsProvider.notifier).add(reciter, [
          surah(112, 4),
        ]);
        await settle();
        expect(downloader.batches, hasLength(1));

        final second = container();
        await second.read(downloadsProvider.future);
        await settle();
        expect(downloader.batches, hasLength(1));
        expect(downloader.cancels, 0);
        final state = second.read(downloadsProvider).requireValue;
        expect(state.activeId, repo.entries.single.id);
      },
    );

    test('the background check asks for what the system let go', () async {
      final first = container();
      await first.read(downloadsProvider.notifier).add(reciter, [
        surah(112, 4),
      ]);
      await settle();
      first.dispose();
      downloader.lose();

      expect(await carryOnRecitations(container()), isTrue);
      expect(downloader.batches, hasLength(2));
    });

    test('the background check leaves a held batch alone', () async {
      final first = container();
      await first.read(downloadsProvider.notifier).add(reciter, [
        surah(112, 4),
      ]);
      await settle();
      first.dispose();

      expect(await carryOnRecitations(container()), isTrue);
      expect(downloader.batches, hasLength(1));
    });

    test('the background check has nothing to do when all is paused', () async {
      final first = container();
      final notifier = first.read(downloadsProvider.notifier);
      await notifier.add(reciter, [surah(112, 4)]);
      await notifier.pause(repo.entries.single.id);
      first.dispose();

      expect(await carryOnRecitations(container()), isFalse);
      expect(downloader.batches, hasLength(1));
    });

    test('Cancel on the notification while closed stays cancelled', () async {
      final first = container();
      await first.read(downloadsProvider.notifier).add(reciter, [
        surah(112, 4),
      ]);
      await settle();
      first.dispose();
      downloader.queued = [];
      downloader.cancelledWhileClosed = repo.request;

      await container().read(downloadsProvider.future);
      await settle();
      expect(repo.entries.single.paused, isTrue);
    });
  });

  test('Cancel on the notification pauses the download', () async {
    final c = container();
    await c.read(downloadsProvider.notifier).add(reciter, [surah(112, 4)]);
    await settle();
    downloader.cancelFromNotification();
    await settle();
    final state = c.read(downloadsProvider).requireValue;
    expect(state.statusOf(state.entries.single), DownloadStatus.paused);
    expect(downloader.batches, hasLength(1));
  });

  test('the app\'s own stop is not taken for the notification\'s', () async {
    final c = container();
    final notifier = c.read(downloadsProvider.notifier);
    await notifier.add(reciter, [surah(112, 4)]);
    await settle();
    final old = downloader.request;
    final id = repo.entries.single.id;
    await notifier.pause(id);
    await notifier.resume(id);
    await settle();
    final latest = downloader.request;
    downloader.request = old;
    downloader.cancelFromNotification();
    downloader.request = latest;
    await settle();
    expect(repo.entries.single.paused, isFalse);
  });

  group('a reciter whose recording is one for each surah', () {
    final qalon = RecitersCatalogue.byId('qalon-hudhaify')!;
    const whole = (file: (reciterId: 'qalon-hudhaify', surah: 112, ayah: 0));

    test(
      'fetches the recording of the surah once, whatever the span',
      () async {
        final c = container();
        final notifier = c.read(downloadsProvider.notifier);
        await notifier.add(qalon, [
          (from: const AyahRef(112, 2), to: const AyahRef(112, 3)),
        ]);
        await settle();
        expect(downloader.queued, hasLength(1));
        expect(downloader.queued.single.file, whole.file);
        expect(
          downloader.queued.single.url.toString(),
          'https://cdn.mp3quran.net/audio/ali-hudhaifi/r2/112.mp3',
        );
      },
    );

    test('counts the bytes that came, and ends saved', () async {
      final c = container();
      final notifier = c.read(downloadsProvider.notifier);
      await notifier.add(qalon, [surah(112, 4)]);
      await settle();
      final id = repo.entries.single.id;
      downloader.advance(whole.file, 0.4);
      await settle();
      expect(
        c.read(downloadsProvider).requireValue.progress[id]!.fraction,
        0.4,
      );
      downloader.advance(whole.file, 0.8);
      await settle();
      expect(
        c.read(downloadsProvider).requireValue.progress[id]!.fraction,
        0.8,
      );
      downloader.finish();
      await settle();
      final state = c.read(downloadsProvider).requireValue;
      expect(state.statusOf(state.entries.single), DownloadStatus.saved);
      expect(state.progress[id]!.fraction, 1);
    });

    test('two surahs are two files, one request after the other', () async {
      final c = container();
      final notifier = c.read(downloadsProvider.notifier);
      await notifier.add(qalon, [surah(112, 4), surah(113, 5)]);
      await settle();
      downloader.finish();
      await settle();
      downloader.finish();
      await settle();
      final files = [
        for (final b in downloader.batches) ...b.map((t) => t.file),
      ];
      expect(files.map((f) => f.surah).toSet(), {112, 113});
      expect(files.every((f) => f.ayah == 0), isTrue);
      expect(files, hasLength(2));
    });
  });

  test('asking twice keeps one entry', () async {
    final c = container();
    final notifier = c.read(downloadsProvider.notifier);
    await notifier.add(reciter, [surah(112, 4)]);
    await notifier.add(reciter, [surah(112, 4)]);
    expect(c.read(downloadsProvider).requireValue.entries, hasLength(1));
    expect(repo.entries, hasLength(1));
  });

  test('pause stops, resume asks only for what is missing', () async {
    final c = container();
    final notifier = c.read(downloadsProvider.notifier);
    await notifier.add(reciter, [surah(2, 286)]);
    await settle();
    final id = repo.entries.single.id;
    downloader.finish(count: 10);
    await notifier.pause(id);
    expect(downloader.queued, isEmpty);
    expect(repo.entries.single.paused, isTrue);
    await notifier.resume(id);
    await settle();
    final total = repo.entries.single.files(reciter, (_) => 286).length;
    expect(downloader.queued, hasLength(total - 10));
  });

  test('coming back after the system let the queue go without a word asks '
      'for what is missing again, rather than waiting for ever', () async {
    final c = container();
    final notifier = c.read(downloadsProvider.notifier);
    await notifier.add(reciter, [surah(112, 4)]);
    await settle();
    downloader
      ..finish(count: 1)
      ..lose();
    final batches = downloader.batches.length;
    await notifier.remeasure();
    await settle();
    expect(downloader.batches, hasLength(batches + 1));
    expect(downloader.queued, isNotEmpty);
    downloader.finish();
    await settle();
    final state = c.read(downloadsProvider).requireValue;
    expect(state.statusOf(state.entries.single), DownloadStatus.saved);
  });

  test(
    'coming back while the system still holds the queue changes nothing',
    () async {
      final c = container();
      final notifier = c.read(downloadsProvider.notifier);
      await notifier.add(reciter, [surah(112, 4)]);
      await settle();
      final batches = downloader.batches.length;
      await notifier.remeasure();
      await settle();
      expect(downloader.batches, hasLength(batches));
    },
  );

  test('a large download goes in batches', () async {
    final c = container();
    await c.read(downloadsProvider.notifier).add(reciter, [
      (from: const AyahRef(2, 1), to: const AyahRef(3, 200)),
    ]);
    await settle();
    expect(downloader.queued, hasLength(DownloadsNotifier.batchSize));
    downloader.finish();
    await settle();
    expect(downloader.batches, hasLength(2));
  });

  test(
    'files that will not come end as failed, and retry asks again',
    () async {
      final c = container();
      final notifier = c.read(downloadsProvider.notifier);
      await notifier.add(reciter, [surah(112, 4)]);
      await settle();
      downloader.finish(ok: false, hostFailed: true);
      await settle();
      var state = c.read(downloadsProvider).requireValue;
      expect(state.statusOf(state.entries.single), DownloadStatus.failed);
      expect(downloader.batches, hasLength(1));
      await notifier.resume(state.entries.single.id);
      await settle();
      expect(downloader.batches, hasLength(2));
    },
  );

  Set<String> hostsQueued() => {
    for (final task in downloader.queued) task.url.host,
  };

  test('with mirrors on, what everyayah.com fails comes from one', () async {
    final c = container();
    await c.read(downloadsProvider.notifier).add(reciter, [surah(112, 4)]);
    mirrors.set(on: true);
    await settle();
    expect(hostsQueued(), {'everyayah.com'});
    downloader.finish(ok: false, hostFailed: true);
    await settle();
    expect(hostsQueued(), {'cdn.islamic.network'});
    downloader.finish(ok: false, hostFailed: true);
    await settle();
    expect(hostsQueued(), {'mirrors.quranicaudio.com'});
    downloader.finish();
    await settle();
    final state = c.read(downloadsProvider).requireValue;
    expect(state.statusOf(state.entries.single), DownloadStatus.saved);
  });

  test(
    'a surah voice with no ayah files comes from its second address',
    () async {
      final voice = RecitersCatalogue.byId('warsh-husary')!;
      final c = container();
      mirrors.set(on: true);
      await c.read(downloadsProvider.notifier).add(voice, [surah(112, 4)]);
      await settle();
      expect(hostsQueued(), {'cdn.mp3quran.net'});
      downloader.finish(ok: false, hostFailed: true);
      await settle();
      expect(hostsQueued(), {'github.com'});
      downloader.finish();
      await settle();
      final state = c.read(downloadsProvider).requireValue;
      expect(state.statusOf(state.entries.single), DownloadStatus.saved);
    },
  );

  test('a failure that is not the host stays with everyayah.com', () async {
    final c = container();
    await c.read(downloadsProvider.notifier).add(reciter, [surah(112, 4)]);
    mirrors.set(on: true);
    await settle();
    downloader.finish(ok: false);
    await settle();
    expect(downloader.batches, hasLength(1));
    final state = c.read(downloadsProvider).requireValue;
    expect(state.statusOf(state.entries.single), DownloadStatus.failed);
  });

  test('turning mirrors off takes back what was queued from them', () async {
    final c = container();
    await c.read(downloadsProvider.notifier).add(reciter, [surah(112, 4)]);
    mirrors.set(on: true);
    await settle();
    downloader.finish(ok: false, hostFailed: true);
    await settle();
    mirrors.set(on: false);
    await settle();
    expect(hostsQueued(), {'everyayah.com'});
  });

  test('an unfinished download goes on after a restart', () async {
    repo.entries = [
      DownloadEntry(
        id: 'a',
        reciterId: reciter.id,
        from: const AyahRef(112, 1),
        to: const AyahRef(112, 4),
        createdAt: DateTime(2026),
      ),
    ];
    final c = container();
    await c.read(downloadsProvider.future);
    await settle();
    expect(downloader.queued, isNotEmpty);
  });

  test('delete keeps what another download holds', () async {
    final c = container();
    final notifier = c.read(downloadsProvider.notifier);
    await notifier.add(reciter, [surah(112, 4)]);
    await settle();
    downloader.finish();
    await settle();
    await notifier.add(reciter, [
      (from: const AyahRef(112, 1), to: const AyahRef(112, 2)),
    ]);
    final long = repo.entries.firstWhere((e) => e.to.ayah == 4);
    await notifier.remove(long.id);
    final left = await store.savedFiles(reciter.id);
    expect(left, containsAll([(112, 1), (112, 2)]));
    expect(left, isNot(contains((112, 4))));
  });

  test('the cap never removes a download', () async {
    final c = container();
    await c.read(downloadsProvider.notifier).add(reciter, [surah(112, 4)]);
    await settle();
    downloader.finish();
    await settle();
    store.put(reciter.id, 114, 6);
    await store.trim(1, pinned: await c.read(_pinnedProvider.future));
    expect(await store.savedFiles(reciter.id), contains((112, 4)));
    expect(await store.savedFiles(reciter.id), isNot(contains((114, 1))));
    // Deleting what was only listened to leaves the download alone.
    await c.read(recitationStorageActionsProvider).forgetAllListened();
    expect(c.read(downloadsProvider).requireValue.entries, hasLength(1));
    expect(await store.savedFiles(reciter.id), contains((112, 4)));
  });

  group('with what was heard kept too', () {
    final voice = RecitersCatalogue.byId('qalon-hudhaify')!;
    late FakeHeardAudio heard;

    ProviderContainer withHeard() => container([
      heardAudioProvider.overrideWithValue(heard),
      recitationPrefsRepositoryProvider.overrideWithValue(
        MemoryRecitationPrefsRepository(),
      ),
    ]);

    setUp(() => heard = FakeHeardAudio());

    test('the limit on the space is on both together', () async {
      heard.keep(surahRecordingUri(voice, 112), bytes: 1024);
      final c = withHeard();
      final cap = (await c.read(recitationPrefsProvider.future))
          .storageCapBytes;
      final keeper = c.read(recitationStorageKeeperProvider);
      expect(await keeper.capBytes(), cap - 1024);
      // More heard than the limit: the saved files get no room.
      heard.keep(surahRecordingUri(voice, 113), bytes: cap);
      expect(await keeper.capBytes(), 1);
    });

    test('a surah heard to its end shows as on the phone', () async {
      final url = surahRecordingUri(voice, 112);
      final key = (
        reciterId: voice.id,
        from: const AyahRef(112, 1),
        to: const AyahRef(112, 4),
      );
      for (final complete in [false, true]) {
        heard.kept.clear();
        heard.keep(url, complete: complete);
        final c = withHeard();
        final sub = c.listen(spanSavedProvider(key), (_, _) {});
        await c.read(quranMetadataProvider.future);
        await c.read(savedFilesProvider(voice.id).future);
        await c.read(heardWholeProvider(voice.id).future);
        expect(sub.read(), complete);
      }
    });

    test('deleting what was listened to forgets it of that surah', () async {
      heard
        ..keep(surahRecordingUri(voice, 112))
        ..keep(surahRecordingUri(voice, 113))
        ..keep(Uri.parse('https://example.test/other.mp3'));
      final actions = withHeard().read(recitationStorageActionsProvider);
      await actions.forgetListened([
        (
          reciterId: voice.id,
          surah: 112,
          heard: null,
          ayahs: const [],
          wholeFile: false,
        ),
      ]);
      expect(
        heard.kept.map((r) => r.url),
        isNot(contains(surahRecordingUri(voice, 112))),
      );
      expect(heard.kept, hasLength(2));
      await actions.forgetAllListened();
      expect(heard.kept, isEmpty);
    });

    test('removing several downloads at once starts none of them', () async {
      final c = container();
      final notifier = c.read(downloadsProvider.notifier);
      await notifier.add(voice, [surah(112, 4), surah(113, 5)]);
      await pumpEventQueue();
      final handed = downloader.batches.length;
      await notifier.removeAll({
        for (final e in c.read(downloadsProvider).requireValue.entries) e.id,
      });
      await pumpEventQueue();
      expect(c.read(downloadsProvider).requireValue.entries, isEmpty);
      expect(downloader.batches.length, handed);
    });

    test('cleaning up removes what was not heard for a month', () async {
      final now = DateTime.now();
      heard
        ..keep(
          surahRecordingUri(voice, 112),
          bytes: 100,
          at: now.subtract(const Duration(days: 40)),
        )
        ..keep(surahRecordingUri(voice, 113), bytes: 7, at: now);
      final freed = await withHeard()
          .read(recitationStorageActionsProvider)
          .cleanOld();
      expect(freed, 100);
      expect(heard.kept.single.bytes, 7);
    });
  });

  test('the saved entries survive their text, and bad ones are dropped', () {
    final entry = DownloadEntry(
      id: 'a',
      reciterId: reciter.id,
      from: const AyahRef(1, 1),
      to: const AyahRef(2, 5),
      createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
      paused: true,
    );
    expect(
      LocalDownloadsRepository.decode(LocalDownloadsRepository.encode([entry])),
      [entry],
    );
    expect(LocalDownloadsRepository.decode('[{"id":1}]'), isEmpty);
    expect(LocalDownloadsRepository.decode('{'), isEmpty);
  });

  test('items are grouped into unbroken runs', () async {
    final c = container();
    final metadata = await c.read(quranMetadataProvider.future);
    int count(int s) => metadata.surahs[s - 1].ayahCount;
    final items = [
      ...RecitationQueue.spanItems(
        reciter,
        const AyahRef(113, 4),
        const AyahRef(114, 2),
        count,
      ),
      ...RecitationQueue.spanItems(
        reciter,
        const AyahRef(1, 1),
        const AyahRef(1, 2),
        count,
      ),
    ];
    expect(spansOf(items, count), [
      (from: const AyahRef(113, 4), to: const AyahRef(114, 2)),
      (from: const AyahRef(1, 1), to: const AyahRef(1, 2)),
    ]);
  });
}

/// Remote Config as the test sets it.
class _Switch implements RemoteConfigSource {
  void Function(RemoteValues values)? _onValues;
  bool _on = false;

  void set({required bool on}) {
    _on = on;
    _onValues?.call(RemoteValues(recitationMirrors: on));
  }

  @override
  Future<void> start(void Function(RemoteValues values) onValues) async {
    _onValues = onValues;
    set(on: _on);
  }
}
