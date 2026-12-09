import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../data/ayah_audio_fetcher.dart';
import '../domain/recitation_item.dart';
import '../domain/recitation_prefs.dart';
import '../domain/reciter.dart';
import 'recitation_engine.dart';
import 'recitation_handler.dart';
import 'recitation_providers.dart';
import 'recitation_source_resolver.dart';

/// What the player is doing.
enum RecitationStatus {
  /// Nothing is queued.
  idle,

  /// Loading or buffering.
  loading,

  /// Playing.
  playing,

  /// Paused.
  paused,

  /// The current recording could not be played; see [RecitationState.error].
  error,
}

/// Why a recording could not be played.
enum RecitationErrorKind {
  /// It is not saved and there is no connection.
  offline,

  /// The server has no such recording.
  notFound,

  /// The server asked to try again later.
  busy,

  /// Anything else.
  other,
}

/// What the player shows.
class RecitationState {
  /// Creates a state; the default is idle.
  const RecitationState({
    this.queue = RecitationQueue.empty,
    this.index = 0,
    this.status = RecitationStatus.idle,
    this.error,
    this.position = Duration.zero,
    this.duration,
  });

  /// The recordings being played.
  final RecitationQueue queue;

  /// Index in [queue] of the current recording.
  final int index;

  /// What the player is doing.
  final RecitationStatus status;

  /// Why [status] is [RecitationStatus.error].
  final RecitationErrorKind? error;

  /// Where the current recording is.
  final Duration position;

  /// Length of the current recording, when known.
  final Duration? duration;

  /// The recording now playing, or null when idle.
  RecitationItem? get item =>
      index >= 0 && index < queue.length ? queue.items[index] : null;

  /// Whether sound is coming out (or about to).
  bool get playing => status == RecitationStatus.playing;

  /// Whether something is queued, playing or not.
  bool get isActive => status != RecitationStatus.idle;

  /// Returns a copy with the given changes; [error] is kept unless
  /// [clearError].
  RecitationState copyWith({
    RecitationQueue? queue,
    int? index,
    RecitationStatus? status,
    RecitationErrorKind? error,
    bool clearError = false,
    Duration? position,
    Duration? duration,
    bool clearDuration = false,
  }) => RecitationState(
    queue: queue ?? this.queue,
    index: index ?? this.index,
    status: status ?? this.status,
    error: clearError ? null : (error ?? this.error),
    position: position ?? this.position,
    duration: clearDuration ? null : (duration ?? this.duration),
  );
}

/// The engine, made on first use. Tests override it.
final recitationEngineProvider = Provider<RecitationEngine>((ref) {
  final engine = JustAudioRecitationEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

/// The saving and choosing of sources. Tests override it.
final recitationSourceResolverProvider = Provider<RecitationSourceResolver>(
  (ref) => RecitationSourceResolver(ref.watch(ayahAudioStoreProvider)),
);

/// The notification words, in the app's current language and digits. The
/// controller reads it at each new queue, so a language change shows up at the
/// next recitation. Tests override it.
final recitationLabelsProvider = FutureProvider<RecitationLabels>((ref) async {
  final metadata = await ref.watch(quranMetadataProvider.future);
  final settings = await ref.watch(settingsProvider.future);
  return RecitationLabels(
    languageCode: settings.localeCode,
    surahName: (surah) =>
        metadata.surahs[surah - 1].nameIn(settings.localeCode),
    formatNumber: (number) =>
        formatDigits(number, arabic: settings.appArabicDigits),
  );
});

/// The system audio service, started the first time something plays and never
/// at app start. Tests override it.
final recitationHandlerProvider = FutureProvider<RecitationHandler>((
  ref,
) async {
  final settings = await ref.read(settingsProvider.future);
  // Speech: an adhan or a call interrupts the recitation, and it picks up
  // again afterwards; unplugging headphones pauses it (just_audio listens).
  final session = await AudioSession.instance;
  await session.configure(const AudioSessionConfiguration.speech());
  return AudioService.init<RecitationHandler>(
    builder: RecitationHandler.new,
    config: AudioServiceConfig(
      androidNotificationChannelId: 'net.mrecode.mre_quran.recitation',
      androidNotificationChannelName: RecitationLabels.channelName(
        settings.localeCode,
      ),
      androidNotificationIcon: 'drawable/ic_stat_mre',
      androidNotificationOngoing: false,
      // The notification stays after a pause, so a headset button or the
      // lock screen can resume. With `true` the service leaves the foreground
      // on pause, and on Android 12+ starting it again from the background
      // can throw ForegroundServiceStartNotAllowedException. The notification
      // goes with the stop button or when the recitation ends.
      androidStopForegroundOnPause: false,
    ),
  );
});

/// The player. Starts nothing until a recitation is asked for.
final recitationControllerProvider =
    NotifierProvider<RecitationController, RecitationState>(
      RecitationController.new,
    );

/// The Mushaf edition's ayah of the recording playing now, or null when
/// nothing plays or it is a basmala.
final currentAyahProvider = Provider<AyahRef?>((ref) {
  final hafs = ref.watch(
    recitationControllerProvider.select((state) => state.item?.ayahRef),
  );
  if (hafs == null) return null;
  return ref.watch(clipMapProvider).value?.editionOf(hafs);
});

/// One place in the engine's playlist: a recording and which time it is
/// being repeated.
class _Slot {
  const _Slot(this.item, this.round);
  final int item;
  final int round;
}

/// Owns the queue, drives the engine and shows it in the notification.
class RecitationController extends Notifier<RecitationState>
    implements RecitationCommands {
  static const Duration _restartBeyond = Duration(seconds: 3);

  RecitationEngine? _engine;
  RecitationHandler? _handler;
  RecitationLabels? _labels;
  QuranMetadata? _metadata;
  RecitationPrefs _prefs = const RecitationPrefs();
  final List<StreamSubscription<Object?>> _subscriptions = [];
  Future<void>? _init;

  /// The engine's playlist, by position.
  List<_Slot> _slots = <_Slot>[];
  int _slot = 0;

  /// Bumped by each request that replaces what plays (a new queue, next,
  /// previous, a retry, stop). Work that finds it changed is out of date.
  int _generation = 0;

  /// Bumped by each load of the engine's playlist and by stop. A gapless
  /// append that finds it changed belongs to a playlist that is gone.
  int _playlistEpoch = 0;

  /// The generation of the load in progress, or null.
  int? _loading;

  /// The epoch a next-item load is in progress for, or null.
  int? _fillingEpoch;

  /// Items already given their one recovery since they last played.
  final Set<RecitationItem> _recovered = <RecitationItem>{};
  bool _engineLoading = false;
  bool _engineWantsToPlay = false;
  bool _disposed = false;

  bool get _busy => _loading != null;
  bool _stale(int generation) => _disposed || generation != _generation;

  RecitationSourceResolver get _resolver =>
      ref.read(recitationSourceResolverProvider);

  @override
  RecitationState build() {
    final resolver = _resolver;
    ref.onDispose(() {
      _disposed = true;
      resolver.cancelPrefetch();
      for (final subscription in _subscriptions) {
        unawaited(subscription.cancel());
      }
      _subscriptions.clear();
    });
    return const RecitationState();
  }

  // ---- asking for a recitation ----------------------------------------

  /// Shows "loading" at once for a play asked from idle, so a second tap
  /// finds the button already busy, then builds the queue and plays it. A
  /// second request made while the first is still being built is ignored.
  Future<void> _playBuilt(Future<RecitationQueue> Function() build) async {
    final starting = state.status == RecitationStatus.idle;
    if (state.queue.isEmpty && state.status == RecitationStatus.loading) {
      return;
    }
    if (starting) {
      state = const RecitationState(status: RecitationStatus.loading);
    }
    final RecitationQueue queue;
    try {
      queue = await build();
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Recitation could not be queued');
      if (starting && state.queue.isEmpty) state = const RecitationState();
      return;
    }
    if (queue.isEmpty) {
      if (starting && state.queue.isEmpty) state = const RecitationState();
      return;
    }
    await playQueue(queue);
  }

  /// Plays one ayah of the Mushaf edition (two clips when the reading's ayah
  /// holds two Hafs ayahs).
  Future<void> playAyah(AyahRef editionAyah) => _playBuilt(() async {
    final reciter = ref.read(currentReciterProvider);
    final map = await ref.read(clipMapProvider.future);
    return RecitationQueue(<RecitationItem>[
      for (final hafs in map.hafsOf(editionAyah))
        RecitationItem(reciter: reciter, surah: hafs.surah, ayah: hafs.ayah),
    ]);
  });

  /// Plays from [editionAyah] to the end of its surah, then on to the next
  /// surahs when the person allows it.
  Future<void> playFromAyah(AyahRef editionAyah, {String? title}) =>
      _playBuilt(() async {
        final reciter = ref.read(currentReciterProvider);
        final map = await ref.read(clipMapProvider.future);
        final metadata = await ref.read(quranMetadataProvider.future);
        return RecitationQueue.fromAyah(
          reciter,
          map.hafsOf(editionAyah).first,
          (surah) => metadata.surahs[surah - 1].ayahCount,
          continueIntoNext: true,
          title: title,
        );
      });

  /// Plays the whole of [surah], then the next ones when the person allows it.
  Future<void> playSurah(int surah, {String? title}) async {
    final reciter = ref.read(currentReciterProvider);
    final metadata = await ref.read(quranMetadataProvider.future);
    await playQueue(
      RecitationQueue.forSurah(
        reciter,
        surah,
        (s) => metadata.surahs[s - 1].ayahCount,
        continueIntoNext: true,
        title: title,
      ),
    );
  }

  /// Plays [queue] from [startIndex].
  Future<void> playQueue(RecitationQueue queue, {int startIndex = 0}) async {
    if (queue.isEmpty) return;
    final generation = ++_generation;
    final start = startIndex.clamp(0, queue.length - 1);
    _resolver.cancelPrefetch();
    _recovered.clear();
    state = RecitationState(
      queue: queue,
      index: start,
      status: RecitationStatus.loading,
    );
    try {
      await _ensureReady();
      // Read at each new queue so the language and digits are the current ones.
      _labels = await ref.read(recitationLabelsProvider.future);
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Recitation could not start');
      if (!_stale(generation)) _fail(RecitationErrorKind.other);
      return;
    }
    if (_stale(generation)) return;
    await _startAt(_Slot(start, 0), generation);
  }

  // ---- controls ---------------------------------------------------------

  /// Plays or resumes; retries the current recording after an error.
  @override
  Future<void> resume() async {
    final engine = _engine;
    final item = state.item;
    if (engine == null || item == null) return;
    if (state.status == RecitationStatus.error || _slots.isEmpty) {
      _recovered.remove(item);
      await _startAt(_Slot(state.index, 0), ++_generation);
      return;
    }
    await engine.play();
  }

  /// Pauses.
  @override
  Future<void> pause() async => _engine?.pause();

  /// Goes to the next recording.
  @override
  Future<void> next() async {
    if (state.item == null) return;
    if (state.index + 1 >= state.queue.length && !_extendQueue()) return;
    await _startAt(_Slot(state.index + 1, 0), ++_generation);
  }

  /// Restarts the current recording when it has played a while, else goes to
  /// the one before.
  @override
  Future<void> previous() async {
    if (state.item == null) return;
    if (state.position > _restartBeyond || state.index == 0) {
      await seekTo(Duration.zero);
      return;
    }
    await _startAt(_Slot(state.index - 1, 0), ++_generation);
  }

  /// Moves to [position] in the current recording.
  @override
  Future<void> seekTo(Duration position) async {
    await _engine?.seek(position);
    state = state.copyWith(position: position);
    _publishPlayback();
  }

  /// Stops, drops the queue and removes the notification.
  @override
  Future<void> stop() async {
    _generation++;
    _playlistEpoch++;
    _resolver.cancelPrefetch();
    _recovered.clear();
    _slots = <_Slot>[];
    final engine = _engine;
    state = const RecitationState();
    _engineWantsToPlay = false;
    _publishPlayback();
    await engine?.stop();
  }

  /// Sets the speed (0.5 to 2) and remembers it.
  @override
  Future<void> setSpeed(double speed) async {
    final clamped = speed.clamp(
      RecitationPrefs.minSpeed,
      RecitationPrefs.maxSpeed,
    );
    await _engine?.setSpeed(clamped);
    await ref
        .read(recitationPrefsProvider.notifier)
        .change((prefs) => prefs.copyWith(speed: clamped));
    _prefs = _prefs.copyWith(speed: clamped);
    _publishPlayback();
  }

  /// Plays each ayah [times] times (1 to 99) from the next one loaded on.
  Future<void> setRepeat(int times) async {
    final repeat = times.clamp(
      RecitationPrefs.minRepeat,
      RecitationPrefs.maxRepeat,
    );
    _prefs = _prefs.copyWith(repeat: repeat);
    await ref
        .read(recitationPrefsProvider.notifier)
        .change((prefs) => prefs.copyWith(repeat: repeat));
  }

  /// Remembers [reciter] for their reading and, when something is queued,
  /// puts the whole queue in their voice, at the same place in it.
  ///
  /// Playing or loading, it goes on playing; paused, it stays paused. A
  /// recording heard for more than a few seconds goes on from where it was,
  /// else it starts again. After an error it only changes the queue: the
  /// retry is the person's.
  Future<void> changeReciter(Reciter reciter) async {
    await ref.read(recitationPrefsProvider.future);
    await ref.read(recitationPrefsProvider.notifier).setReciter(reciter);
    final current = state.item;
    if (current == null || current.reciter == reciter) return;
    final queue = state.queue;
    var index = 0;
    final items = <RecitationItem>[];
    for (var i = 0; i < queue.length; i++) {
      final item = queue.items[i];
      if (i == state.index) index = items.length;
      if (!item.isBasmala) {
        items.add(
          RecitationItem(reciter: reciter, surah: item.surah, ayah: item.ayah),
        );
      } else if (reciter.basmalaFile != null) {
        items.add(RecitationItem.basmala(reciter: reciter, surah: item.surah));
      }
    }
    if (items.isEmpty) return;
    final rebuilt = RecitationQueue(
      items,
      title: queue.title,
      continuesToNextSurah: queue.continuesToNextSurah,
    );
    final status = state.status;
    if (status == RecitationStatus.error) {
      state = state.copyWith(queue: rebuilt, index: index);
      return;
    }
    final position = state.position;
    await playQueue(rebuilt, startIndex: index);
    if (_engine == null || state.item == null) return;
    if (position > _restartBeyond) await seekTo(position);
    if (status == RecitationStatus.paused) await pause();
  }

  // ---- inside -----------------------------------------------------------

  /// Loads what the first play needs, once. Plays that start together share
  /// the one run; a failed run is forgotten (and the handler provider reset)
  /// so a later play tries again.
  Future<void> _ensureReady() =>
      _init ??= _initialise().catchError((Object error, StackTrace stack) {
        _init = null;
        ref.invalidate(recitationHandlerProvider);
        Error.throwWithStackTrace(error, stack);
      });

  Future<void> _initialise() async {
    final prefs = await ref.read(recitationPrefsProvider.future);
    final metadata = await ref.read(quranMetadataProvider.future);
    final handler = await ref.read(recitationHandlerProvider.future);
    final engine = ref.read(recitationEngineProvider);
    await engine.setSpeed(prefs.speed);
    _prefs = prefs;
    _metadata = metadata;
    handler.commands = this;
    _handler = handler;
    _subscriptions
      ..add(engine.positionStream.listen(_onPosition))
      ..add(engine.durationStream.listen(_onDuration))
      ..add(engine.playingStream.listen(_onPlaying))
      ..add(engine.stateStream.listen(_onEngineState))
      ..add(engine.indexStream.listen(_onIndex))
      ..add(engine.errors.listen(_onError));
    _engine = engine;
  }

  /// Plays [slot] now, replacing what the engine has loaded. [generation] is
  /// the request's own; if a newer one arrives this one stops quietly.
  Future<void> _startAt(_Slot slot, int generation) async {
    final engine = _engine!;
    final item = state.queue.items[slot.item];
    _loading = generation;
    final epoch = ++_playlistEpoch;
    try {
      state = state.copyWith(
        index: slot.item,
        status: RecitationStatus.loading,
        clearError: true,
        position: Duration.zero,
        clearDuration: true,
      );
      final RecitationSource source;
      try {
        source = await _resolver.resolve(item);
      } on Object catch (e, s) {
        if (!_stale(generation)) await _recover(slot.item, generation, e, s);
        return;
      }
      if (_stale(generation)) return;
      _slots = <_Slot>[slot];
      _slot = 0;
      _engineWantsToPlay = true;
      try {
        await engine.setSource(source);
      } on RecitationLoadSuperseded {
        return;
      } on Object catch (e, s) {
        AppLogger.debug('Recitation: could not load (${e.runtimeType})');
        if (_stale(generation)) return;
        _slots = <_Slot>[];
        await _recover(slot.item, generation, e, s);
        return;
      }
      if (_stale(generation)) return;
      _publishItem();
      // play() ends when the sound does, so it is not awaited; its failure is
      // handled like a load failure.
      unawaited(
        engine.play().then<void>(
          (_) {},
          onError: (Object e, StackTrace s) {
            if (!_stale(generation) && epoch == _playlistEpoch) {
              unawaited(_recover(slot.item, generation, e, s));
            }
          },
        ),
      );
      _afterSlotChanged();
    } finally {
      // Only the load that is still the newest is done; an older one ending
      // late must not hide the newer one.
      if (_loading == generation) {
        _loading = null;
        _syncStatus();
      }
    }
  }

  /// The place after [slot], or null at the end. Past the end of a surah
  /// queue it takes the next surah when the person allows it.
  _Slot? _after(_Slot slot) {
    if (slot.round + 1 < _prefs.repeat) return _Slot(slot.item, slot.round + 1);
    if (slot.item + 1 < state.queue.length) return _Slot(slot.item + 1, 0);
    return _extendQueue() ? _Slot(slot.item + 1, 0) : null;
  }

  /// Adds the next surah to a queue that goes on; false when it does not.
  bool _extendQueue() {
    final queue = state.queue;
    final metadata = _metadata;
    if (metadata == null ||
        !queue.continuesToNextSurah ||
        !_prefs.autoNextSurah ||
        queue.isEmpty) {
      return false;
    }
    final last = queue.items.last;
    if (last.surah >= metadata.surahs.length) return false;
    state = state.copyWith(
      queue: queue.extendedWith(
        RecitationQueue.surahItems(
          last.reciter,
          last.surah + 1,
          (s) => metadata.surahs[s - 1].ayahCount,
        ),
      ),
    );
    return true;
  }

  /// Loads the place after the current one so the step is gapless, and saves
  /// the next few recordings.
  void _afterSlotChanged() {
    final current = _slots[_slot];
    final upcoming = <RecitationItem>[
      for (var i = current.item + 1; i < state.queue.length; i++)
        state.queue.items[i],
    ];
    _resolver.prefetch(upcoming);
    unawaited(_fillAhead());
  }

  /// Appends the place after the last loaded one, unless the playlist was
  /// replaced meanwhile. The slot is recorded before the append, because the
  /// engine may report it as playing as soon as it is added.
  Future<void> _fillAhead() async {
    final engine = _engine;
    final epoch = _playlistEpoch;
    final slots = _slots;
    if (engine == null || slots.isEmpty || _fillingEpoch == epoch) return;
    if (slots.length - 1 > _slot) return;
    _fillingEpoch = epoch;
    _Slot? added;
    try {
      final next = _after(slots.last);
      if (next == null) return;
      final source = await _resolver.resolve(state.queue.items[next.item]);
      if (epoch != _playlistEpoch || slots.length - 1 > _slot) return;
      slots.add(added = next);
      await engine.append(source);
      added = null;
    } on Object catch (e) {
      AppLogger.debug('Recitation: next not loaded (${e.runtimeType})');
      if (added != null && epoch == _playlistEpoch && slots.last == added) {
        slots.removeLast();
      }
    } finally {
      if (_fillingEpoch == epoch) _fillingEpoch = null;
    }
  }

  void _onIndex(int? index) {
    if (_disposed || index == null || index >= _slots.length) return;
    if (index == _slot && state.index == _slots[index].item) return;
    _slot = index;
    final slot = _slots[index];
    state = state.copyWith(
      index: slot.item,
      position: Duration.zero,
      clearDuration: true,
      clearError: true,
    );
    _publishItem();
    _afterSlotChanged();
  }

  void _onPosition(Duration position) {
    if (_disposed || state.item == null || position == state.position) return;
    if (position > Duration.zero) _recovered.remove(state.item);
    state = state.copyWith(position: position);
  }

  void _onDuration(Duration? duration) {
    if (_disposed || state.item == null || duration == state.duration) return;
    state = state.copyWith(duration: duration);
    _publishItem();
  }

  void _onPlaying(bool playing) {
    _engineWantsToPlay = playing;
    _syncStatus();
    _publishPlayback();
  }

  void _onEngineState(RecitationEngineState engineState) {
    _engineLoading =
        engineState == RecitationEngineState.loading ||
        engineState == RecitationEngineState.buffering;
    if (engineState == RecitationEngineState.completed && !_busy) {
      unawaited(_onCompleted());
      return;
    }
    _syncStatus();
  }

  /// Mirrors the engine's state into [state], unless an error is shown.
  void _syncStatus() {
    if (_disposed || state.item == null) return;
    if (state.status == RecitationStatus.error) return;
    final status = _engineLoading && _engineWantsToPlay
        ? RecitationStatus.loading
        : (_engineWantsToPlay
              ? RecitationStatus.playing
              : RecitationStatus.paused);
    if (_busy && status != RecitationStatus.playing) return;
    if (status == state.status) return;
    state = state.copyWith(status: status);
    _publishPlayback();
  }

  /// The last loaded recording ended: go on with the next place if one was
  /// not loaded in time, else the recitation is over.
  Future<void> _onCompleted() async {
    if (_disposed || _slots.isEmpty) return;
    final next = _after(_slots.last);
    if (next != null) {
      await _startAt(next, ++_generation);
      return;
    }
    await stop();
  }

  void _onError(RecitationEngineError error) {
    if (_disposed || _busy || state.item == null) return;
    AppLogger.debug('Recitation: player error (${error.cause.runtimeType})');
    final at = error.index;
    final slot = at != null && at >= 0 && at < _slots.length
        ? at
        : _slot.clamp(0, _slots.isEmpty ? 0 : _slots.length - 1);
    if (_slots.isEmpty) {
      unawaited(
        _recover(state.index, _generation, error.cause, StackTrace.current),
      );
      return;
    }
    final failed = _slots[slot].item;
    if (slot != _slot) {
      // A clip loaded for later failed: save it now, so it plays from the
      // phone when its turn comes.
      unawaited(_saveAhead(failed));
      return;
    }
    unawaited(_recover(failed, _generation, error.cause, StackTrace.current));
  }

  Future<void> _saveAhead(int itemIndex) async {
    try {
      await _resolver.recover(state.queue.items[itemIndex]);
    } on Object catch (e) {
      AppLogger.debug('Recitation: could not save ahead (${e.runtimeType})');
    }
  }

  /// A recording failed to play. Each recording is recovered once: its file
  /// is fetched again (the reason it cannot be had is the error to show) and
  /// played from the phone. When it fails again the file is broken, so it is
  /// deleted and the error is shown. After a failure the next saved
  /// recording plays if there is one.
  Future<void> _recover(
    int itemIndex,
    int generation,
    Object cause,
    StackTrace stack,
  ) async {
    final engine = _engine;
    if (engine == null || _stale(generation)) return;
    _loading = generation;
    try {
      final item = state.queue.items[itemIndex];
      RecitationErrorKind kind = RecitationErrorKind.other;
      if (_recovered.add(item)) {
        try {
          await _resolver.recover(item);
          if (_stale(generation)) return;
          _loading = null;
          await _startAt(_Slot(itemIndex, 0), generation);
          return;
        } on AyahAudioException catch (e) {
          kind = switch (e.failure) {
            AyahAudioFailure.network => RecitationErrorKind.offline,
            AyahAudioFailure.notFound => RecitationErrorKind.notFound,
            AyahAudioFailure.busy => RecitationErrorKind.busy,
            _ => RecitationErrorKind.other,
          };
        } on Object catch (e, s) {
          AppLogger.recovered(e, s, 'Recitation could not recover a clip');
        }
      } else {
        // The saved file was fetched and still does not play.
        _recovered.remove(item);
        try {
          await _resolver.discard(item);
        } on Object catch (e, s) {
          AppLogger.recovered(e, s, 'Recitation could not delete a clip');
        }
      }
      if (_stale(generation)) return;
      for (var i = itemIndex + 1; i < state.queue.length; i++) {
        if (await _resolver.savedFile(state.queue.items[i]) != null) {
          if (_stale(generation)) return;
          _loading = null;
          await _startAt(_Slot(i, 0), generation);
          return;
        }
      }
      _slots = <_Slot>[];
      _playlistEpoch++;
      await engine.pause();
      _fail(kind);
    } finally {
      if (_loading == generation) _loading = null;
    }
  }

  void _fail(RecitationErrorKind kind) {
    if (_disposed) return;
    state = state.copyWith(status: RecitationStatus.error, error: kind);
    _publishPlayback();
  }

  void _publishItem() {
    final item = state.item;
    final handler = _handler;
    final labels = _labels;
    if (item == null || handler == null || labels == null) return;
    handler.showItem(
      item,
      labels: labels,
      queue: state.queue,
      juz: item.ayahRef == null ? null : _metadata?.juzOf(item.ayahRef!),
      duration: state.duration,
    );
    _publishPlayback();
  }

  /// Tells the system what it draws. The play/pause button follows what the
  /// player wants (it is still "playing" while buffering); an error is its
  /// own processing state, not a pause.
  void _publishPlayback() {
    final handler = _handler;
    if (handler == null) return;
    final status = state.status;
    handler.showPlayback(
      processing: switch (status) {
        RecitationStatus.idle => AudioProcessingState.idle,
        RecitationStatus.loading => AudioProcessingState.loading,
        RecitationStatus.error => AudioProcessingState.error,
        _ => AudioProcessingState.ready,
      },
      playing:
          _engineWantsToPlay &&
          status != RecitationStatus.idle &&
          status != RecitationStatus.error,
      position: state.position,
      speed: _prefs.speed,
    );
  }
}
