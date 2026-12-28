import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../data/ayah_audio_store.dart';
import '../data/ayah_clip_url.dart';
import '../data/heard_audio.dart';
import '../data/heard_surahs.dart';
import '../data/reciters_catalogue.dart';
import '../domain/reciter.dart';
import 'downloads_providers.dart';
import 'listen_providers.dart';
import 'recitation_controller.dart';
import 'recitation_providers.dart';

export '../data/heard_surahs.dart' show HeardSurah;

/// The reading shown for reciters that the catalogue does not know (an old
/// download of a reciter since removed).
const String unknownReadingId = 'unknown';

/// What the phone keeps of one reciter.
class ReciterStorage {
  /// Creates the summary.
  const ReciterStorage({required this.stored, required this.readingId});

  /// The files, size and last use.
  final StoredReciter stored;

  /// The reading (`Qiraa.id`) the reciter recites, or [unknownReadingId].
  final String readingId;

  /// The reciter's id.
  String get reciterId => stored.reciterId;
}

/// Everything the phone keeps for recitation, by reading and reciter.
class RecitationStorage {
  /// Creates the summary; [reciters] are sorted by size, biggest first.
  const RecitationStorage(this.reciters);

  /// Every reciter with something saved.
  final List<ReciterStorage> reciters;

  /// The size of everything.
  int get totalBytes =>
      reciters.fold(0, (sum, reciter) => sum + reciter.stored.bytes);

  /// The number of ayah files of everything.
  int get totalFiles =>
      reciters.fold(0, (sum, reciter) => sum + reciter.stored.files);

  /// Whether nothing is saved.
  bool get isEmpty => reciters.isEmpty;

  /// The readings that have something saved, biggest first.
  List<String> get readingIds {
    final bytes = <String, int>{};
    for (final reciter in reciters) {
      bytes.update(
        reciter.readingId,
        (sum) => sum + reciter.stored.bytes,
        ifAbsent: () => reciter.stored.bytes,
      );
    }
    return bytes.keys.toList()..sort((a, b) => bytes[b]!.compareTo(bytes[a]!));
  }

  /// The size saved for [readingId].
  int bytesOfReading(String readingId) => reciters
      .where((reciter) => reciter.readingId == readingId)
      .fold(0, (sum, reciter) => sum + reciter.stored.bytes);

  /// The reciters of [readingId], biggest first.
  List<ReciterStorage> ofReading(String readingId) =>
      reciters.where((reciter) => reciter.readingId == readingId).toList();
}

/// What the phone keeps, read from the store. Refreshed after each delete.
final recitationStorageProvider = FutureProvider.autoDispose<RecitationStorage>(
  (ref) async {
    ref.watch(savedRevisionProvider);
    final stored = await ref.watch(ayahAudioStoreProvider).reciters();
    final list = [
      for (final item in stored)
        ReciterStorage(
          stored: item,
          readingId:
              RecitersCatalogue.byId(item.reciterId)?.qiraaId ??
              unknownReadingId,
        ),
    ]..sort((a, b) => b.stored.bytes.compareTo(a.stored.bytes));
    return RecitationStorage(list);
  },
);

/// Everything the player keeps of what was heard, read once for the page.
final heardRecordingsProvider =
    FutureProvider.autoDispose<List<HeardRecording>>((ref) {
      ref.watch(savedRevisionProvider);
      return ref.watch(heardAudioProvider).recordings();
    });

/// The space what was heard takes (D-256): kept by the player itself, apart
/// from the saved files.
final heardBytesProvider = FutureProvider.autoDispose<int>(
  (ref) async => _bytesOf(await ref.watch(heardRecordingsProvider.future)),
);

/// Runs heavy work off the interface thread. Widget tests run it in place.
typedef HeardRunner = Future<R> Function<R>(FutureOr<R> Function() work);

/// How [heardSurahsProvider] works its list out.
final heardRunnerProvider = Provider<HeardRunner>((ref) => Isolate.run);

/// What is on the phone of what was heard, surah by surah, the last heard
/// first. Worked out off the interface thread: with every reciter heard it is
/// thousands of files and a timing table for each.
final heardSurahsProvider = FutureProvider.autoDispose<List<HeardSurah>>((
  ref,
) async {
  final runner = ref.watch(heardRunnerProvider);
  final recordings = await ref.watch(heardRecordingsProvider.future);
  if (recordings.isEmpty) return const [];
  final reciters = [
    for (final reciter in RecitersCatalogue.all)
      if (reciter.isSurahRecording) reciter,
  ];
  // Only the files of the app are loaded here; all the reading of them is
  // done with the rest.
  final job = await heardJob(
    recordings: recordings,
    reciters: reciters,
    durationsOf: (reciter) => ref.read(durationTableProvider(reciter).future),
  );
  for (final MapEntry(key: id, value: (error, stack)) in job.unloaded.entries) {
    AppLogger.recovered(error, stack, 'Recitation: $id has no timings');
  }
  final found = await runner(heardSurahsWork(job));
  for (final id in found.failed) {
    AppLogger.recovered(
      StateError('unreadable timings'),
      StackTrace.current,
      'Recitation: $id has no timings',
    );
  }
  return found.surahs;
});

int _bytesOf(Iterable<HeardRecording> heard) =>
    heard.fold(0, (sum, recording) => sum + recording.bytes);

/// The addresses of [reciter]'s surah recordings, of [surah] when given: built
/// once for a whole list of files.
Set<Uri> _addressesOf(Reciter reciter, [int? surah]) {
  if (!reciter.isSurahRecording) return const {};
  return {
    for (var s = surah ?? 1; s <= (surah ?? 114); s++) ...[
      surahRecordingUri(reciter, s),
      ?surahMirrorUri(surahRecordingUri(reciter, s)),
    ],
  };
}

/// What [reciterId] has saved, by surah (0 is the basmala).
final reciterSurahsProvider = FutureProvider.autoDispose
    .family<List<StoredSurah>, String>((ref, reciterId) {
      ref.watch(savedRevisionProvider);
      return ref.watch(ayahAudioStoreProvider).surahs(reciterId);
    });

/// The reciters whose recordings the player is using now: kept by the cap and
/// tagged "playing now". Empty when nothing is queued.
final playingReciterIdsProvider = Provider<Set<String>>((ref) {
  final ids = ref.watch(
    recitationControllerProvider.select(
      (state) => state.isActive
          ? {for (final item in state.queue.items) item.reciterId}.join(',')
          : '',
    ),
  );
  return ids.isEmpty ? const <String>{} : ids.split(',').toSet();
});

/// Deletes what is saved and tells the screens that show it.
final recitationStorageActionsProvider = Provider<RecitationStorageActions>(
  RecitationStorageActions.new,
);

/// The deletes of the storage page. Deleting a reciter that plays now is
/// safe: the player takes its files only when an item starts, and streams
/// whatever is no longer saved.
class RecitationStorageActions {
  /// Creates the actions.
  RecitationStorageActions(this._ref);

  /// How long unplayed recordings are kept by "clean up".
  static const Duration oldAge = Duration(days: 30);

  final Ref _ref;

  AyahAudioStore get _store => _ref.read(ayahAudioStoreProvider);

  DownloadsNotifier get _downloads => _ref.read(downloadsProvider.notifier);

  HeardAudio get _heard => _ref.read(heardAudioProvider);

  /// Forgets what was heard of [reciterId], of [surah] when given.
  Future<void> _forgetHeard(String reciterId, [int? surah]) async {
    final reciter = RecitersCatalogue.byId(reciterId);
    if (reciter == null) return;
    final own = _addressesOf(reciter, surah);
    for (final recording in await _heard.recordings()) {
      if (own.contains(recording.url)) {
        await _heard.remove(recording.url);
      }
    }
  }

  /// Forgets what was heard of one surah, keeping what was downloaded.
  Future<void> forgetHeardSurah(String reciterId, int surah) async {
    await _forgetHeard(reciterId, surah);
    _refresh();
  }

  /// The runs of ayahs (Hafs numbering) that [heard] holds: the whole surah,
  /// or each kept part, a part with no whole ayah as the ayah it is in.
  Future<List<({AyahRef from, AyahRef to})>> runsOf(HeardSurah heard) async {
    final surah = heard.surah;
    if (heard.whole) {
      final metadata = await _ref.read(quranMetadataProvider.future);
      final count = metadata.surahs[surah - 1].ayahCount;
      return [(from: AyahRef(surah, 1), to: AyahRef(surah, count))];
    }
    final reciter = RecitersCatalogue.byId(heard.reciterId);
    if (reciter == null) return const [];
    // A part counts its ayahs as the reciter's reading does.
    final units = await _ref.read(voiceUnitsProvider(reciter).future);
    final runs = <({AyahRef from, AyahRef to})>[];
    for (final part in heard.parts) {
      var from = units.hafsOf(AyahRef(surah, part.first ?? part.within)).first;
      var to = units.hafsOf(AyahRef(surah, part.last ?? part.within)).last;
      // Two parts may share an ayah: it is said once.
      while (runs.isNotEmpty && from.compareTo(runs.last.to) <= 0) {
        final before = runs.removeLast();
        if (before.from.compareTo(from) < 0) from = before.from;
        if (before.to.compareTo(to) > 0) to = before.to;
      }
      runs.add((from: from, to: to));
    }
    return runs;
  }

  /// Recites what is kept of [heard], by its own reciter.
  Future<void> play(HeardSurah heard) async {
    final runs = await runsOf(heard);
    if (runs.isEmpty) return;
    await _ref
        .read(recitationControllerProvider.notifier)
        .playSpans(runs, reciterId: heard.reciterId);
  }

  /// Forgets everything that was heard.
  Future<void> forgetHeard() async {
    await _heard.clear();
    _refresh();
  }

  void _refresh() {
    unawaited(_downloads.remeasure());
    _ref.invalidate(heardRecordingsProvider);
    _ref.invalidate(heardWholeProvider);
    _ref.invalidate(recitationStorageProvider);
    _ref.invalidate(reciterSurahsProvider);
    _ref.invalidate(savedCountsProvider);
  }

  /// Removes what [reciterId] saved of [surah].
  Future<void> deleteSurah(String reciterId, int surah) async {
    await _downloads.forget(reciterId: reciterId, surah: surah);
    await _store.deleteSurah(reciterId, surah);
    await _forgetHeard(reciterId, surah);
    _refresh();
  }

  /// Removes everything [reciterId] saved.
  Future<void> deleteReciter(String reciterId) async {
    await _downloads.forget(reciterId: reciterId);
    await _store.deleteReciter(reciterId);
    await _forgetHeard(reciterId);
    _refresh();
  }

  /// Removes everything saved.
  Future<void> deleteAll() async {
    await _downloads.forget();
    await _store.deleteAll();
    _refresh();
  }

  /// Removes what was not played for [oldAge], keeping the downloads; returns
  /// the bytes freed.
  Future<int> cleanOld() async {
    var freed = await _store.trimOlderThan(
      oldAge,
      pinned: await pinnedRecordings(_ref),
    );
    final limit = DateTime.now().subtract(oldAge);
    for (final recording in await _heard.recordings()) {
      if (!recording.lastUsed.isBefore(limit)) continue;
      await _heard.remove(recording.url);
      freed += recording.bytes;
    }
    _refresh();
    return freed;
  }
}

/// The recordings that play now or were saved within this long are never
/// removed to keep the cap.
const Duration keeperSpareRecent = Duration(minutes: 1);

/// Keeps the saved audio under the person's cap.
final recitationStorageKeeperProvider = Provider<RecitationStorageKeeper>((
  ref,
) {
  final heard = ref.watch(heardAudioProvider);
  final keeper = RecitationStorageKeeper(
    store: ref.watch(ayahAudioStoreProvider),
    // The limit is on both together: the saved files make room for what the
    // player keeps of what is heard.
    capBytes: () async {
      final cap = (await ref.read(recitationPrefsProvider.future))
          .storageCapBytes;
      if (cap <= 0) return 0;
      return math.max(cap - _bytesOf(await heard.recordings()), 1);
    },
    keepReciters: () => {
      ref.read(currentReciterProvider).id,
      ...ref.read(playingReciterIdsProvider),
    },
    pinned: () => pinnedRecordings(ref),
    onTrimmed: () {
      ref.invalidate(recitationStorageProvider);
      ref.invalidate(reciterSurahsProvider);
    },
  );
  ref.onDispose(keeper.dispose);
  // A recitation starting is the first moment audio is saved.
  ref.listen(recitationControllerProvider.select((state) => state.isActive), (
    _,
    active,
  ) {
    if (active) {
      keeper.start();
    } else if (keeper.started) {
      // What was heard has grown the player's share.
      keeper.trimSoon();
    }
  });
  // A surah just heard to its end shows as on the phone.
  ref.listen(
    recitationControllerProvider.select(
      (state) => (state.isActive, state.item?.surah),
    ),
    (_, _) {
      ref.invalidate(heardWholeProvider);
      ref.invalidate(heardRecordingsProvider);
    },
  );
  // A change of the cap, or of keeping at all, applies at once.
  ref.listen(
    recitationPrefsProvider.select(
      (prefs) => (prefs.value?.storageCapBytes, prefs.value?.keepHeard),
    ),
    (previous, next) {
      final (cap, keep) = next;
      if (previous?.$1 == null || cap == null || keep == null) return;
      if (previous == next) return;
      unawaited(heard.configure(cap, keep: keep));
      keeper.trimSoon();
    },
  );
  return keeper;
});

/// Trims the store to the cap once it starts, then a few seconds after any
/// change (a save), never touching the current reciter or what was just used.
class RecitationStorageKeeper {
  /// Creates the keeper. [capBytes] gives the cap (0 for none); [keepReciters]
  /// the reciters to spare. Tests pass a short [debounce].
  RecitationStorageKeeper({
    required this.store,
    required this.capBytes,
    required this.keepReciters,
    this.pinned,
    this.onTrimmed,
    this.debounce = const Duration(seconds: 5),
  });

  /// The store that is kept under the cap.
  final AyahAudioStore store;

  /// The cap in bytes, 0 for none, read at each trim.
  final Future<int> Function() capBytes;

  /// The reciters never trimmed, read at each trim.
  final Set<String> Function() keepReciters;

  /// What the person downloaded: never trimmed, nor counted toward the cap.
  final Future<bool Function(String reciterId, int surah, int ayah)> Function()?
  pinned;

  /// Called after a trim that freed space.
  final void Function()? onTrimmed;

  /// The wait after a change before trimming.
  final Duration debounce;

  StreamSubscription<void>? _subscription;
  Timer? _timer;
  bool _disposed = false;

  /// Whether [start] has run.
  bool get started => _subscription != null;

  /// Trims once now and then after each change. Does nothing the second time.
  void start() {
    if (_disposed || started) return;
    _subscription = store.changes.listen((_) => trimSoon());
    unawaited(trimNow());
  }

  /// Trims after [debounce], once for any number of calls within it.
  void trimSoon() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(trimNow()));
  }

  /// Trims to the cap now; returns the bytes freed.
  Future<int> trimNow() async {
    try {
      final cap = await capBytes();
      if (cap <= 0 || _disposed) return 0;
      final freed = await store.trim(
        cap,
        keepReciters: keepReciters(),
        keepRecent: keeperSpareRecent,
        pinned: await pinned?.call(),
      );
      if (freed > 0 && !_disposed) onTrimmed?.call();
      return freed;
    } on Object catch (e, s) {
      // Keeping the cap is best effort: a failure must not reach the player.
      AppLogger.recovered(e, s, 'Recitation storage could not be trimmed');
      return 0;
    }
  }

  /// Stops listening.
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    unawaited(_subscription?.cancel());
  }
}
