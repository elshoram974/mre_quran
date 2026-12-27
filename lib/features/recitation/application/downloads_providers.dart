import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/downloads/download_job.dart';
import '../../../core/network/network_status.dart';
import '../../../core/remote_config/remote_values_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/settings_provider.dart';
import '../data/audio_downloader.dart';
import '../data/ayah_clip_url.dart';
import '../data/downloads_repository.dart';
import '../data/reciters_catalogue.dart';
import '../domain/audio_download.dart';
import '../domain/ayah_clip.dart';
import '../domain/recitation_item.dart';
import '../domain/reciter.dart';
import 'recitation_providers.dart';

/// The saved download requests. Tests override it.
final downloadsRepositoryProvider = Provider<DownloadsRepository>(
  (ref) => LocalDownloadsRepository(),
);

/// Fetches downloads, also while the app is away. Tests override it.
final audioDownloaderProvider = Provider<AudioDownloader>(
  (ref) => BackgroundAudioDownloader(
    online: () async =>
        await ref.read(networkKindProvider)() != NetworkKind.offline,
  ),
);

/// The words of the download's notification, in the app's language.
final downloadNotificationProvider = FutureProvider<AudioNotificationText>((
  ref,
) async {
  final settings = await ref.watch(settingsProvider.future);
  final l10n = lookupAppLocalizations(Locale(settings.localeCode));
  return (
    title: l10n.dlNoticeTitle,
    body: l10n.dlNoticeBody,
    errorTitle: l10n.dlNoticeFailedTitle,
    errorBody: l10n.dlNoticeFailedBody,
  );
});

/// Changes each time recordings are saved or removed.
final savedRevisionProvider = NotifierProvider<SavedRevision, int>(
  SavedRevision.new,
);

/// Counts the store's changes.
class SavedRevision extends Notifier<int> {
  @override
  int build() {
    final subscription = ref
        .watch(ayahAudioStoreProvider)
        .changes
        .listen((_) => state++);
    ref.onDispose(() => unawaited(subscription.cancel()));
    return 0;
  }
}

/// The recordings [reciterId] has on the phone, kept current.
final savedFilesProvider = FutureProvider.family<Set<(int, int)>, String>((
  ref,
  reciterId,
) {
  ref.watch(savedRevisionProvider);
  return ref.watch(ayahAudioStoreProvider).savedFiles(reciterId);
});

/// The surahs of [reciterId] heard to their end, and so kept whole by the
/// player (D-256), as the keys their downloads would have. Invalidated as the
/// recitation moves on.
final heardWholeProvider = FutureProvider.family<Set<(int, int)>, String>((
  ref,
  reciterId,
) async {
  ref.watch(savedRevisionProvider);
  final reciter = RecitersCatalogue.byId(reciterId);
  if (reciter == null || !reciter.isSurahRecording) return const {};
  final whole = {
    for (final r in await ref.watch(heardAudioProvider).recordings())
      if (r.complete) r.url,
  };
  return {
    for (var surah = 1; surah <= 114; surah++)
      if (_addresses(surahRecordingUri(reciter, surah)).any(whole.contains))
        (surah, AyahClip.surahRecordingAyah),
  };
});

/// Every address of the surah recording at [url].
List<Uri> _addresses(Uri url) => [url, ?surahMirrorUri(url)];

/// A run of ayahs in one voice, the key of [spanSavedProvider].
typedef SavedSpanKey = ({String reciterId, AyahRef from, AyahRef to});

/// Whether everything the run plays is on the phone; false until known.
final spanSavedProvider = Provider.family<bool, SavedSpanKey>((ref, key) {
  final reciter = RecitersCatalogue.byId(key.reciterId);
  final metadata = ref.watch(quranMetadataProvider).value;
  final saved = ref.watch(savedFilesProvider(key.reciterId)).value;
  if (reciter == null || metadata == null || saved == null) return false;
  // A surah heard to its end is on the phone as a downloaded one is.
  final heard = ref.watch(heardWholeProvider(key.reciterId)).value;
  return allSaved(
    RecitationQueue.spanItems(
      reciter,
      key.from,
      key.to,
      (s) => metadata.surahs[s - 1].ayahCount,
    ),
    {...saved, ...?heard},
  );
});

/// How a run stands in the download queue.
typedef SpanDownload = ({
  String entryId,
  DownloadStatus status,

  /// 0 to 1; known only when [exact].
  double fraction,

  /// Whether the request is this very run, so it may be paused or resumed
  /// from the run's own button. Otherwise it is part of a larger one.
  bool exact,
});

/// The request bringing the run that is not yet all on the phone, or null when
/// there is none. A request of exactly the run is preferred; else a larger one
/// still going on.
final spanDownloadProvider = Provider.family<SpanDownload?, SavedSpanKey>((
  ref,
  key,
) {
  if (ref.watch(spanSavedProvider(key))) return null;
  return ref.watch(
    downloadsProvider.select((async) {
      final state = async.value;
      if (state == null) return null;
      DownloadEntry? covering;
      for (final e in state.entries) {
        if (e.reciterId != key.reciterId ||
            e.from.compareTo(key.from) > 0 ||
            e.to.compareTo(key.to) < 0) {
          continue;
        }
        if (e.from == key.from && e.to == key.to) {
          return (
            entryId: e.id,
            status: state.statusOf(e),
            fraction: state.progress[e.id]?.fraction ?? 0,
            exact: true,
          );
        }
        final status = state.statusOf(e);
        if (status != DownloadStatus.downloading &&
            status != DownloadStatus.waiting) {
          continue;
        }
        if (covering == null || status == DownloadStatus.downloading) {
          covering = e;
        }
      }
      if (covering == null) return null;
      // Only the surah being fetched says it is downloading; the rest wait.
      final at =
          covering.from.surah + (state.progress[covering.id]?.surahAt ?? 1) - 1;
      final now =
          state.statusOf(covering) == DownloadStatus.downloading &&
          key.from.surah <= at &&
          at <= key.to.surah;
      return (
        entryId: covering.id,
        status: now ? DownloadStatus.downloading : DownloadStatus.waiting,
        fraction: 0.0,
        exact: false,
      );
    }),
  );
});

/// How far one entry has come.
class DownloadProgress {
  /// Creates the progress.
  const DownloadProgress({
    required this.done,
    required this.total,
    this.surahAt = 1,
    this.surahs = 1,
    this.partial = 0,
  });

  /// Recordings on the phone.
  final int done;

  /// How far the recording being fetched has come, 0 to 1: known only for the
  /// recording of a whole surah, which is one download of many megabytes.
  final double partial;

  /// Recordings in all.
  final int total;

  /// Which of its surahs is being fetched, from 1.
  final int surahAt;

  /// How many surahs it has.
  final int surahs;

  /// Whether all of it is on the phone.
  bool get complete => total > 0 && done >= total;

  /// 0 to 1.
  double get fraction =>
      total == 0 ? 0 : ((done + partial) / total).clamp(0.0, 1.0);
}

/// A download stops rather than leave the phone with less than this free.
const int downloadFreeFloor = 100 * 1024 * 1024;

/// Where an entry stands.
enum DownloadStatus {
  /// All of it is on the phone.
  saved,

  /// Being fetched now.
  downloading,

  /// Waiting its turn.
  waiting,

  /// Stopped by the person, or part of it was deleted.
  paused,

  /// The last try did not bring all of it.
  failed,

  /// It stopped because the phone has no room for more.
  noSpace,
}

/// Every download request and how far each has come.
class DownloadsState {
  /// Creates the state.
  const DownloadsState({
    this.entries = const <DownloadEntry>[],
    this.progress = const <String, DownloadProgress>{},
    this.activeId,
    this.failed = const <String>{},
    this.lowSpace = false,
  });

  /// The requests, newest first.
  final List<DownloadEntry> entries;

  /// By entry id.
  final Map<String, DownloadProgress> progress;

  /// The entry being fetched.
  final String? activeId;

  /// The entries whose last try left something out.
  final Set<String> failed;

  /// Whether the phone had no room when something last failed.
  final bool lowSpace;

  /// Where [entry] stands.
  DownloadStatus statusOf(DownloadEntry entry) {
    if (progress[entry.id]?.complete ?? false) return DownloadStatus.saved;
    if (entry.paused) return DownloadStatus.paused;
    if (failed.contains(entry.id)) {
      return lowSpace ? DownloadStatus.noSpace : DownloadStatus.failed;
    }
    return activeId == entry.id
        ? DownloadStatus.downloading
        : DownloadStatus.waiting;
  }

  /// A copy with parts replaced.
  DownloadsState copyWith({
    List<DownloadEntry>? entries,
    Map<String, DownloadProgress>? progress,
    String? Function()? activeId,
    Set<String>? failed,
    bool? lowSpace,
  }) => DownloadsState(
    entries: entries ?? this.entries,
    progress: progress ?? this.progress,
    activeId: activeId == null ? this.activeId : activeId(),
    failed: failed ?? this.failed,
    lowSpace: lowSpace ?? this.lowSpace,
  );
}

/// The download queue. Loading it takes up where it was left.
final downloadsProvider =
    AsyncNotifierProvider<DownloadsNotifier, DownloadsState>(
      DownloadsNotifier.new,
    );

/// Whether the person's downloads hold a recording, so nothing else may remove
/// it. Waits for the downloads to be read.
Future<bool Function(String reciterId, int surah, int ayah)> pinnedRecordings(
  Ref ref,
) async {
  await ref.read(downloadsProvider.future);
  return ref.read(downloadsProvider.notifier).isPinned;
}

/// Takes the queue up with no screen, while the app is closed: the next batch
/// is handed to the system when it holds none. Says whether anything is still
/// to come.
Future<bool> carryOnRecitations(ProviderContainer container) async {
  // Switched off, nothing more is fetched.
  final features = await container.read(featureStoreProvider).load();
  if (!features.has(AppFeature.recitationDownloads)) return false;
  await container.read(downloadsProvider.future);
  return container.read(downloadsProvider.notifier).carryOn();
}

/// Holds [DownloadsState]. One entry is fetched at a time, the oldest first,
/// in batches the system carries on with while the app is away; what is on the
/// phone already is never asked for again.
class DownloadsNotifier extends AsyncNotifier<DownloadsState> {
  /// The most recordings handed to the system at once.
  static const int batchSize = 300;

  /// A listing of the files is read again after this many arrivals.
  static const int _refreshEvery = 25;

  final Map<String, List<AudioFile>> _files = {};
  Set<AudioFile> _pinned = {};
  final Set<AudioFile> _waiting = {};

  /// What failed in this run of the active entry, so it is not asked for
  /// again and again.
  final Set<AudioFile> _missed = {};

  /// The files whose host refused or could not be reached.
  final Set<AudioFile> _hostRefused = <AudioFile>{};

  /// Where each queued file was asked from, the files the first host failed,
  /// and the mirrors that failed them.
  final Map<AudioFile, Uri> _asked = {};
  final Set<AudioFile> _failedOver = {};
  final Map<AudioFile, Set<String>> _tried = {};
  int _arrived = 0;
  int _counter = 0;
  Future<void> _queue = Future<void>.value();
  StreamSubscription<AudioTaskResult>? _results;
  StreamSubscription<AudioTaskProgress>? _bytes;
  StreamSubscription<String>? _cancels;

  /// Whether what the system held from before has been looked for.
  bool _tookUp = false;

  /// Cancelled batches not yet looked at.
  final Set<String> _stopped = {};
  QuranMetadata? _metadata;

  /// How far each recording of a whole surah being fetched has come.
  final Map<AudioFile, double> _partials = {};

  DownloadsState get _now => state.value ?? const DownloadsState();

  AudioDownloader get _downloader => ref.read(audioDownloaderProvider);

  @override
  Future<DownloadsState> build() async {
    ref.onDispose(() {
      unawaited(_results?.cancel());
      unawaited(_bytes?.cancel());
      unawaited(_cancels?.cancel());
    });
    // Turned off, the downloads kept stay kept, and nothing more is fetched.
    ref.listen(featuresProvider, (_, features) {
      if (features.has(AppFeature.recitationDownloads)) {
        unawaited(_serial(_step));
      } else {
        unawaited(_serial(_stopActive));
      }
    });
    // Mirrors turned off: what is queued from them is taken back.
    ref.listen(remoteValuesProvider.select((v) => v.recitationMirrors), (
      _,
      on,
    ) {
      if (on) return;
      unawaited(
        _serial(() async {
          if (!_waiting.any(_fromMirror)) return;
          await _stopActive();
          await _remeasure();
          await _step();
        }),
      );
    });
    final entries = await ref.read(downloadsRepositoryProvider).load();
    if (entries.isEmpty) return const DownloadsState();
    _metadata = await ref.read(quranMetadataProvider.future);
    final known = [
      for (final e in entries)
        if (RecitersCatalogue.byId(e.reciterId) != null) e,
    ];
    _repin(known);
    final progress = await _measure(known);
    if (known.any((e) => !e.paused && !progress[e.id]!.complete)) {
      // After this state is in place.
      Future<void>.delayed(Duration.zero, _pump);
    }
    return DownloadsState(entries: known, progress: progress);
  }

  void _listen() {
    _results ??= _downloader.results.listen(_onResult);
    _bytes ??= _downloader.progress.listen(_onProgress);
    _cancels ??= _downloader.stops.listen((request) {
      _stopped.add(request);
      unawaited(_serial(_step));
    });
  }

  bool _fromMirror(AudioFile file) {
    final reciter = RecitersCatalogue.byId(file.reciterId)!;
    return _asked[file] != _url(reciter, file);
  }

  /// Whether the person asked to keep this recording.
  bool isPinned(String reciterId, int surah, int ayah) =>
      _pinned.contains((reciterId: reciterId, surah: surah, ayah: ayah));

  List<AudioFile> _filesOf(DownloadEntry entry) =>
      _files[entry.id] ??= entry.files(
        RecitersCatalogue.byId(entry.reciterId)!,
        (s) => _metadata!.surahs[s - 1].ayahCount,
      );

  void _repin(List<DownloadEntry> entries) =>
      _pinned = {for (final e in entries) ..._filesOf(e)};

  Future<Map<String, DownloadProgress>> _measure(
    List<DownloadEntry> entries,
  ) async {
    final store = ref.read(ayahAudioStoreProvider);
    final saved = <String, Set<(int, int)>>{};
    return {
      for (final e in entries)
        e.id: _progress(
          e,
          saved[e.reciterId] ??= await store.savedFiles(e.reciterId),
        ),
    };
  }

  DownloadProgress _progress(DownloadEntry entry, Set<(int, int)> saved) {
    var done = 0;
    int? next;
    for (final f in _filesOf(entry)) {
      if (saved.contains((f.surah, f.ayah))) {
        done++;
      } else if (f.surah != AyahClip.basmalaSurah) {
        next ??= f.surah;
      }
    }
    final surahs = entry.to.surah - entry.from.surah + 1;
    return DownloadProgress(
      done: done,
      total: _filesOf(entry).length,
      surahs: surahs,
      surahAt: ((next ?? entry.from.surah) - entry.from.surah + 1).clamp(
        1,
        surahs,
      ),
    );
  }

  /// Runs [body] after what was asked before it.
  Future<void> _serial(Future<void> Function() body) =>
      _queue = _queue.then((_) => body()).onError((Object e, StackTrace s) {
        AppLogger.recovered(e, s, 'A recitation download step failed');
      });

  Future<void> _save(List<DownloadEntry> entries) =>
      ref.read(downloadsRepositoryProvider).save(entries);

  /// Adds [spans] said by [reciter] to the queue and starts it. A run asked
  /// for before is taken up again, not added twice.
  Future<void> add(Reciter reciter, List<AyahSpan> spans) async {
    await future;
    _metadata ??= await ref.read(quranMetadataProvider.future);
    return _serial(() async {
      final clock = DateTime.now();
      final added = <DownloadEntry>[];
      var entries = _now.entries;
      for (final span in spans) {
        bool same(DownloadEntry e) =>
            e.reciterId == reciter.id && e.from == span.from && e.to == span.to;
        var old = entries.where(same).firstOrNull;
        // Asked again for a reciter who now has one recording for each surah:
        // that recording is what is wanted, in place of the old files (D-258).
        if (old != null && old.ayahClips && reciter.isSurahRecording) {
          old = null;
        }
        added.add(
          old?.withPaused(false) ??
              DownloadEntry(
                id: '${clock.microsecondsSinceEpoch}-${_counter++}',
                reciterId: reciter.id,
                from: span.from,
                to: span.to,
                createdAt: clock,
              ),
        );
        entries = [
          for (final e in entries)
            if (!same(e)) e,
        ];
      }
      entries = [...added, ...entries];
      _repin(entries);
      _forgetFailures();
      final progress = await _measure(entries);
      state = AsyncData(
        _now.copyWith(
          entries: entries,
          progress: progress,
          failed: _now.failed.difference({for (final e in added) e.id}),
          lowSpace: false,
        ),
      );
      await _save(entries);
      try {
        await _downloader.requestNotifications();
      } on Object catch (e) {
        AppLogger.debug('Recitation: no notification (${e.runtimeType})');
      }
      await _step();
    });
  }

  /// What [carryOnRecitations] does with the queue.
  Future<bool> carryOn() async {
    await _serial(_step);
    return _now.entries.any(
      (e) => !e.paused && !(_now.progress[e.id]?.complete ?? false),
    );
  }

  /// The app came back to the front: what could not be fetched is tried again,
  /// and what the system let go meanwhile is asked for again.
  Future<void> comeBack() async {
    await future;
    await _serial(() async {
      // The background check may have handed a batch over meanwhile.
      _tookUp = false;
      if (_now.failed.isEmpty) return;
      _forgetFailures();
      state = AsyncData(_now.copyWith(failed: const {}, lowSpace: false));
    });
    await remeasure();
  }

  /// Stops fetching [id] until [resume].
  Future<void> pause(String id) => _setPaused({id}, true);

  /// Stops fetching everything until it is resumed.
  Future<void> pauseAll() => _setPaused(null, true);

  /// Goes on with [id], after a pause or a failure.
  Future<void> resume(String id) => _setPaused({id}, false);

  /// Goes on with everything that was paused or failed.
  Future<void> resumeAll() => _setPaused(null, false);

  /// Pauses, or goes on with, [ids]; when null, all that is not on the phone.
  Future<void> _setPaused(Set<String>? ids, bool paused) async {
    await future;
    return _serial(() async {
      final entries = [
        for (final e in _now.entries)
          (ids?.contains(e.id) ?? !(_now.progress[e.id]?.complete ?? false))
              ? e.withPaused(paused)
              : e,
      ];
      final active = _now.activeId;
      if (paused && active != null && (ids?.contains(active) ?? true)) {
        await _stopActive();
      }
      _forgetFailures();
      state = AsyncData(
        _now.copyWith(
          entries: entries,
          failed: ids == null ? const {} : _now.failed.difference(ids),
          lowSpace: false,
        ),
      );
      await _save(entries);
      await _step();
    });
  }

  /// Cancels [id] and deletes its recordings, except those another download
  /// holds.
  Future<void> remove(String id) async {
    await future;
    return _serial(() async {
      final entry = _now.entries.where((e) => e.id == id).firstOrNull;
      if (entry == null) return;
      if (_now.activeId == id) await _stopActive();
      final entries = [
        for (final e in _now.entries)
          if (e.id != id) e,
      ];
      final files = _filesOf(entry);
      _files.remove(id);
      _repin(entries);
      state = AsyncData(_now.copyWith(entries: entries));
      await _save(entries);
      await ref.read(ayahAudioStoreProvider).deleteFiles(entry.reciterId, [
        for (final f in files)
          if (!_pinned.contains(f)) (f.surah, f.ayah),
      ]);
      await _remeasure();
      await _step();
    });
  }

  /// To be called before the storage page deletes recordings: those of
  /// [reciterId] (every reciter when null), of [surah] only when given. A
  /// download wholly inside what goes is forgotten; one reaching past it
  /// stays, paused, to be completed when the person asks.
  Future<void> forget({String? reciterId, int? surah}) async {
    await future;
    return _serial(() async {
      if (_now.entries.isEmpty) return;
      final entries = <DownloadEntry>[];
      for (final e in _now.entries) {
        final hit =
            (reciterId == null || e.reciterId == reciterId) &&
            (surah == null || (e.from.surah <= surah && surah <= e.to.surah));
        final gone =
            hit &&
            (surah == null || (e.from.surah == surah && e.to.surah == surah));
        if (hit && _now.activeId == e.id) await _stopActive();
        if (gone) {
          _files.remove(e.id);
        } else {
          entries.add(hit ? e.withPaused(true) : e);
        }
      }
      _repin(entries);
      state = AsyncData(_now.copyWith(entries: entries));
      await _save(entries);
    });
  }

  /// Reads again what is on the phone, and goes on with the queue.
  Future<void> remeasure() async {
    await future;
    return _serial(() async {
      if (_now.entries.isEmpty) return;
      await _dropArrived();
      await _remeasure();
      await _step();
    });
  }

  /// Stops waiting for what is on the phone although no word of it came, as
  /// after the app slept; and for the rest when the system no longer holds
  /// any of it, so the queue asks for it again rather than waiting for ever.
  Future<void> _dropArrived() async {
    final store = ref.read(ayahAudioStoreProvider);
    for (final reciterId in {for (final f in _waiting) f.reciterId}) {
      final saved = await store.savedFiles(reciterId);
      _waiting.removeWhere(
        (f) => f.reciterId == reciterId && saved.contains((f.surah, f.ayah)),
      );
    }
    if (_waiting.isEmpty) return;
    try {
      if ((await _downloader.pending()).isEmpty) _waiting.clear();
    } on Object catch (e) {
      AppLogger.debug('Recitation: queue not read (${e.runtimeType})');
    }
  }

  Future<void> _remeasure() async {
    final progress = await _measure(_now.entries);
    state = AsyncData(_now.copyWith(progress: progress));
  }

  Future<void> _stopActive() async {
    _waiting.clear();
    _partials.clear();
    state = AsyncData(_now.copyWith(activeId: () => null));
    // Forgotten first, so this cancel is not taken for the notification's.
    await ref.read(downloadsRepositoryProvider).saveRequest(null);
    await _downloader.cancel();
    ref.read(ayahAudioStoreProvider).refresh();
  }

  Future<void> _pump() => _serial(_step);

  /// Pauses the download whose batch was cancelled from its notification. A
  /// connection that dropped can end a file as cancelled too, so it takes one.
  /// Whether one was paused.
  Future<bool> _applyStops() async {
    if (_stopped.isEmpty) return false;
    final request = await ref.read(downloadsRepositoryProvider).loadRequest();
    final hit = _stopped.contains(request);
    _stopped.clear();
    if (request == null || !hit) return false;
    if (await ref.read(networkKindProvider)() == NetworkKind.offline) {
      return false;
    }
    final id = request.split('|').first;
    final entries = [
      for (final e in _now.entries) e.id == id ? e.withPaused(true) : e,
    ];
    state = AsyncData(_now.copyWith(entries: entries));
    await _save(entries);
    // The button cancels only the files it shows: the rest is taken back.
    await _stopActive();
    return true;
  }

  /// Takes up a batch the system still holds from before the app was closed, so
  /// what has half arrived is not asked for again. Whether there was one. Done
  /// once: later, a file that has just ended may still be listed.
  Future<bool> _takeUp() async {
    if (_tookUp) return false;
    _tookUp = true;
    final Map<AudioFile, Uri> held;
    try {
      held = await _downloader.pending();
    } on Object catch (e) {
      AppLogger.debug('Recitation: queue not read (${e.runtimeType})');
      return false;
    }
    // What happened while the app was closed is told as the queue is read.
    await Future<void>.microtask(() {});
    if (await _applyStops() || held.isEmpty) return false;
    final store = ref.read(ayahAudioStoreProvider);
    for (final entry in _now.entries.reversed) {
      if (entry.paused) continue;
      final saved = await store.savedFiles(entry.reciterId);
      final files = [
        for (final f in _filesOf(entry))
          if (held.containsKey(f) && !saved.contains((f.surah, f.ayah))) f,
      ];
      if (files.isEmpty) continue;
      _partials.clear();
      _asked.addAll(held);
      _waiting
        ..clear()
        ..addAll(files);
      state = AsyncData(_now.copyWith(activeId: () => entry.id));
      return true;
    }
    return false;
  }

  /// Hands the next batch to the system when nothing is being fetched.
  Future<void> _step() async {
    if (!ref.read(featuresProvider).has(AppFeature.recitationDownloads)) return;
    await _applyStops();
    if (_now.activeId != null && _waiting.isNotEmpty) return;
    if (_now.entries.every((e) => e.paused)) {
      if (_now.activeId != null) {
        state = AsyncData(_now.copyWith(activeId: () => null));
      }
      return;
    }
    _listen();
    if (_now.activeId == null && await _takeUp()) return;
    final store = ref.read(ayahAudioStoreProvider);
    // Newest first in the list, so the last is the oldest.
    for (final entry in _now.entries.reversed) {
      if (entry.paused || _now.failed.contains(entry.id)) continue;
      final saved = await store.savedFiles(entry.reciterId);
      final progress = {..._now.progress, entry.id: _progress(entry, saved)};
      final missing = [
        for (final f in _filesOf(entry))
          if (!saved.contains((f.surah, f.ayah))) f,
      ];
      final reciter = RecitersCatalogue.byId(entry.reciterId)!;
      final batch = [
        for (final f in missing)
          if (!_missed.contains(f)) f,
      ].take(batchSize).toList();
      if (batch.isEmpty && await _asAyahClips(entry, reciter, missing)) {
        return _step();
      }
      // A full phone takes no more, whatever the host does.
      if (missing.isNotEmpty && await _outOfSpace()) {
        state = AsyncData(
          _now.copyWith(
            progress: progress,
            activeId: () => null,
            failed: {..._now.failed, entry.id},
            lowSpace: true,
          ),
        );
        continue;
      }
      if (batch.isEmpty) {
        state = AsyncData(
          _now.copyWith(
            progress: progress,
            // What is left would not come: stop and say so.
            failed: missing.isEmpty ? null : {..._now.failed, entry.id},
          ),
        );
        continue;
      }
      _partials.clear();
      _waiting
        ..clear()
        ..addAll(batch);
      state = AsyncData(
        _now.copyWith(progress: progress, activeId: () => entry.id),
      );
      try {
        final request = '${entry.id}|${DateTime.now().microsecondsSinceEpoch}';
        await ref.read(downloadsRepositoryProvider).saveRequest(request);
        await _downloader.enqueue(
          [
            for (final f in batch)
              (url: _asked[f] = _source(reciter, f), file: f),
          ],
          await ref.read(downloadNotificationProvider.future),
          request: request,
        );
        // Stopped in the app while the background check handed it over.
        final kept = await ref.read(downloadsRepositoryProvider).load();
        if (!kept.any((e) => e.id == entry.id && !e.paused)) {
          await _stopActive();
          return;
        }
        // Asks for what is next, or what failed, with the app closed.
        unawaited(ref.read(downloadJobProvider).keep());
      } on Object catch (e, s) {
        AppLogger.recovered(e, s, 'Recitation download could not start');
        _waiting.clear();
        state = AsyncData(
          _now.copyWith(
            activeId: () => null,
            failed: {..._now.failed, entry.id},
          ),
        );
        continue;
      }
      return;
    }
    if (_now.activeId != null) {
      state = AsyncData(_now.copyWith(activeId: () => null));
    }
  }

  /// The host of [reciter]'s surah recordings would not give [missing] of
  /// [entry]: the same ayahs are fetched as a file for each, where the reciter
  /// has those (D-258). Whether that was done.
  Future<bool> _asAyahClips(
    DownloadEntry entry,
    Reciter reciter,
    List<AudioFile> missing,
  ) async {
    if (!reciter.isSurahRecording || !reciter.hasAyahClips) return false;
    if (entry.ayahClips || !missing.any(_hostRefused.contains)) return false;
    final entries = [
      for (final e in _now.entries) e.id == entry.id ? e.asAyahClips() : e,
    ];
    _files.remove(entry.id);
    _repin(entries);
    state = AsyncData(_now.copyWith(entries: entries));
    await _save(entries);
    await _remeasure();
    return true;
  }

  Future<bool> _outOfSpace() async {
    final free = await ref.read(heardAudioProvider).freeBytes();
    return free != null && free < downloadFreeFloor;
  }

  void _forgetFailures() {
    _hostRefused.clear();
    _missed.clear();
    _failedOver.clear();
    _tried.clear();
  }

  bool get _mirrorsOn => ref.read(remoteValuesProvider).recitationMirrors;

  static Uri _url(Reciter reciter, AudioFile file) =>
      file.ayah == AyahClip.surahRecordingAyah && reciter.isSurahRecording
      ? surahRecordingUri(reciter, file.surah)
      : file.surah == AyahClip.basmalaSurah
      ? basmalaClipUri(reciter)
      : ayahClipUri(
          reciter,
          AyahClip(reciterId: reciter.id, surah: file.surah, ayah: file.ayah),
        );

  /// The mirrors of [file] not yet tried, the healthy ones first.
  List<Uri> _mirrors(Reciter reciter, AudioFile file) {
    final url = _url(reciter, file);
    return ref.read(audioHostHealthProvider).order([
      for (final mirror in [
        ...clipUriCandidates(url).skip(1),
        ?surahMirrorUri(url),
      ])
        if (!(_tried[file]?.contains(mirror.host) ?? false)) mirror,
    ]);
  }

  /// Where to ask for [file]: the first host, unless it already failed this
  /// file and mirrors are allowed.
  Uri _source(Reciter reciter, AudioFile file) {
    final mirror = _mirrorsOn && _failedOver.contains(file)
        ? _mirrors(reciter, file).firstOrNull
        : null;
    return mirror ?? _url(reciter, file);
  }

  /// Notes that [file] did not come: asked again from a mirror, or given up.
  void _failed(Reciter reciter, AudioTaskResult result) {
    final file = result.file;
    if (result.hostFailed) _hostRefused.add(file);
    final url = _asked[file];
    if (url != null && url != _url(reciter, file)) {
      (_tried[file] ??= {}).add(url.host);
      if (result.hostFailed) ref.read(audioHostHealthProvider).failed(url);
    } else if (result.hostFailed) {
      _failedOver.add(file);
    } else {
      _missed.add(file);
      return;
    }
    if (!_mirrorsOn || _mirrors(reciter, file).isEmpty) _missed.add(file);
  }

  /// A recording of a whole surah has come this far: shown on the bar of the
  /// entry being fetched, when it moved visibly.
  void _onProgress(AudioTaskProgress update) {
    if (!_waiting.contains(update.file)) return;
    final before = _partials[update.file] ?? 0;
    if (update.fraction - before < 0.005 && update.fraction < 1) return;
    _partials[update.file] = update.fraction;
    final id = _now.activeId;
    final p = id == null ? null : _now.progress[id];
    if (p == null) return;
    state = AsyncData(
      _now.copyWith(
        progress: {
          ..._now.progress,
          id!: DownloadProgress(
            done: p.done,
            total: p.total,
            surahs: p.surahs,
            surahAt: p.surahAt,
            partial: _partialSum(),
          ),
        },
      ),
    );
  }

  double _partialSum() => _partials.values.fold(0.0, (sum, f) => sum + f);

  void _onResult(AudioTaskResult result) {
    _partials.remove(result.file);
    if (!_waiting.remove(result.file)) return;
    final id = _now.activeId;
    final entry = _now.entries.where((e) => e.id == id).firstOrNull;
    if (entry == null) return;
    if (result.ok) {
      final p = _now.progress[entry.id]!;
      final surahAt = result.file.surah == AyahClip.basmalaSurah
          ? p.surahAt
          : (result.file.surah - entry.from.surah + 1).clamp(1, p.surahs);
      state = AsyncData(
        _now.copyWith(
          progress: {
            ..._now.progress,
            entry.id: DownloadProgress(
              done: p.done + 1,
              total: p.total,
              surahs: p.surahs,
              surahAt: surahAt,
              partial: _partialSum(),
            ),
          },
        ),
      );
    } else {
      _failed(RecitersCatalogue.byId(entry.reciterId)!, result);
    }
    final ended = _waiting.isEmpty;
    // So pages showing what is saved follow, without a listing per file.
    if (ended || ++_arrived >= _refreshEvery) {
      _arrived = 0;
      ref.read(ayahAudioStoreProvider).refresh();
    }
    if (!ended) return;
    unawaited(
      _serial(() async {
        state = AsyncData(_now.copyWith(activeId: () => null));
        await _remeasure();
        await _step();
      }),
    );
  }
}
