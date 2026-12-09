import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../data/ayah_audio_fetcher.dart';
import '../domain/last_played.dart';
import '../domain/recitation_item.dart';
import '../domain/recitation_prefs.dart';
import '../domain/qiraa.dart';
import '../domain/reciter.dart';
import '../data/reciters_catalogue.dart';
import 'last_played_provider.dart';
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
/// nothing plays. The basmala that opens a surah counts as part of its first
/// ayah.
final currentAyahProvider = Provider<AyahRef?>((ref) {
  final hafs = ref.watch(
    recitationControllerProvider.select((state) => state.item?.ayahRef),
  );
  if (hafs == null) return null;
  return ref.watch(clipMapProvider).value?.editionOf(hafs);
});

/// One place in the engine's playlist: a recording of an item, in which
/// repetition. An item that opens with the basmala takes two places in a row,
/// the basmala's and the ayah's; the player shows them as one.
class _Slot {
  const _Slot(this.item, this.round, {this.basmala = false});
  final int item;
  final int round;

  /// Whether this place is the basmala that opens the item.
  final bool basmala;

  /// Whether [other] is a place of the same item and repetition.
  bool sameUnit(_Slot other) => item == other.item && round == other.round;

  @override
  bool operator ==(Object other) =>
      other is _Slot &&
      other.item == item &&
      other.round == round &&
      other.basmala == basmala;

  @override
  int get hashCode => Object.hash(item, round, basmala);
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

  /// Places already given their one recovery since they last played.
  final Set<(RecitationItem, bool)> _recovered = <(RecitationItem, bool)>{};

  /// How long the basmala and the ayah of the current item are, once the
  /// player has said. The item's length is their sum.
  Duration? _basmalaLength;
  Duration? _ayahLength;

  /// A place to go to inside the item just loaded (a resumed recitation),
  /// done when the player knows the lengths it needs; [_pendingSeekGeneration]
  /// is the request it belongs to.
  Duration? _pendingSeek;
  int _pendingSeekGeneration = 0;

  /// Set after a resume into the ayah's part of an item with a basmala:
  /// when its length arrives, a place within a second of its end is dropped
  /// for the start.
  bool _pendingNearEndCheck = false;
  DateTime? _lastSaved;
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

  /// Goes on from where the person stopped last time: the saved reciter's
  /// recordings from the saved surah and ayah, at the saved place in it.
  /// Does nothing when nothing was saved. The reciter becomes the current one.
  ///
  /// A newer request (any play, next, stop) wins: this one stops quietly at
  /// the next step.
  Future<void> resumeLastPlayed() async {
    if (state.queue.isEmpty && state.status == RecitationStatus.loading) {
      return;
    }
    final generation = ++_generation;
    final saved = await ref.read(lastPlayedProvider.future);
    if (saved == null || _stale(generation)) return;
    final metadata = await ref.read(quranMetadataProvider.future);
    if (_stale(generation)) return;
    final Reciter reciter =
        RecitersCatalogue.byId(saved.reciterId) ??
        ref.read(currentReciterProvider);
    final queue = saved.queue(
      reciter,
      (s) => metadata.surahs[s - 1].ayahCount,
      surahCount: metadata.surahs.length,
    );
    if (queue == null || queue.isEmpty) return;
    await ref.read(recitationPrefsProvider.future);
    if (_stale(generation)) return;
    final prefs = ref.read(recitationPrefsProvider.notifier);
    if (ref.read(listeningQiraaProvider).id != reciter.qiraaId) {
      final qiraa = Qiraa.byId(reciter.qiraaId);
      final own = Qiraa.forEdition(ref.read(printedEditionProvider).id);
      await prefs.setQiraa(qiraa == own ? null : qiraa);
      if (_stale(generation)) return;
    }
    await prefs.setReciter(reciter);
    if (_stale(generation)) return;
    await _play(
      queue,
      saved.indexIn(queue),
      generation,
      seek: saved.position > _restartBeyond ? saved.position : null,
    );
  }

  /// Plays [surah] from its ayah [hafsAyah] (Hafs numbering, the clips' own)
  /// to its end, then the next surahs when the person allows it.
  Future<void> playSurahFromAyah(int surah, int hafsAyah) async {
    final reciter = ref.read(currentReciterProvider);
    final metadata = await ref.read(quranMetadataProvider.future);
    await playQueue(
      RecitationQueue.fromAyah(
        reciter,
        AyahRef(surah, hafsAyah),
        (s) => metadata.surahs[s - 1].ayahCount,
        continueIntoNext: true,
      ),
    );
  }

  /// Plays [queue] from [startIndex].
  Future<void> playQueue(RecitationQueue queue, {int startIndex = 0}) =>
      _play(queue, startIndex, ++_generation);

  Future<void> _play(
    RecitationQueue queue,
    int startIndex,
    int generation, {
    Duration? seek,
  }) async {
    if (queue.isEmpty) return;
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
    await _startAt(_first(start), generation, seek: seek);
  }

  /// The first place of the item at [index]: its basmala when it has one.
  _Slot _first(int index, [int round = 0]) =>
      _Slot(index, round, basmala: state.queue.items[index].hasBasmala);

  // ---- controls ---------------------------------------------------------

  /// Plays or resumes; retries the current recording after an error.
  @override
  Future<void> resume() async {
    final engine = _engine;
    final item = state.item;
    if (engine == null || item == null) return;
    if (state.status == RecitationStatus.error || _slots.isEmpty) {
      _recovered.removeWhere((r) => r.$1 == item);
      await _startAt(_first(state.index), ++_generation);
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
    await _startAt(_first(state.index + 1), ++_generation);
  }

  /// Plays the recording at [index] of the queue now. An index outside the
  /// queue, or the one playing, does nothing.
  Future<void> jumpTo(int index) async {
    if (_engine == null || state.item == null) return;
    if (index < 0 || index >= state.queue.length || index == state.index) {
      return;
    }
    await _startAt(_first(index), ++_generation);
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
    await _startAt(_first(state.index - 1), ++_generation);
  }

  /// Moves to [position] in the current item, never before its start nor
  /// past its end when the length is known.
  ///
  /// The position shown is the target at once, so a bar does not snap back
  /// while the engine catches up. For an item that opens with the basmala the
  /// position runs over both recordings; the engine is sent to the one it
  /// falls in.
  @override
  Future<void> seekTo(Duration position) async {
    final item = state.item;
    if (item == null) return;
    var target = position < Duration.zero ? Duration.zero : position;
    final length = state.duration;
    if (length != null && target > length) target = length;
    final at = state.index;
    state = state.copyWith(position: target);
    await _seekEngine(item, target);
    // Another recording may have started while the engine seeked.
    if (_disposed || state.item == null || state.index != at) return;
    state = state.copyWith(position: target);
    _publishPlayback();
  }

  Future<void> _seekEngine(RecitationItem item, Duration target) async {
    final engine = _engine;
    if (engine == null) return;
    if (!item.hasBasmala || _slots.isEmpty) {
      await engine.seek(target);
      return;
    }
    final basmala = _basmalaLength;
    if (_slots[_slot].basmala) {
      if (basmala != null && target >= basmala && _slots.length > _slot + 1) {
        await engine.seek(target - basmala, index: _slot + 1);
      } else {
        await engine.seek(
          basmala != null && target > basmala ? basmala : target,
        );
      }
    } else if (basmala != null && target < basmala && _slot > 0) {
      await engine.seek(target, index: _slot - 1);
    } else {
      await engine.seek(target - (basmala ?? Duration.zero));
    }
  }

  /// Stops, drops the queue and removes the notification.
  @override
  Future<void> stop() async {
    _saveLastPlayed(force: true);
    _generation++;
    _playlistEpoch++;
    _resolver.cancelPrefetch();
    _recovered.clear();
    _slots = <_Slot>[];
    _pendingSeek = null;
    final engine = _engine;
    state = const RecitationState();
    _engineWantsToPlay = false;
    _handler?.clearItem();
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
    final items = <RecitationItem>[
      for (final item in queue.items)
        RecitationItem(
          reciter: reciter,
          surah: item.surah,
          ayah: item.ayah,
          hasBasmala: item.hasBasmala && reciter.basmalaFile != null,
        ),
    ];
    final index = state.index;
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
  Future<void> _startAt(_Slot slot, int generation, {Duration? seek}) async {
    final engine = _engine!;
    final item = state.queue.items[slot.item];
    _loading = generation;
    final epoch = ++_playlistEpoch;
    _pendingSeek = null;
    _pendingNearEndCheck = false;
    _basmalaLength = null;
    _ayahLength = null;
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
        source = await _resolver.resolve(item, basmala: slot.basmala);
      } on Object catch (e, s) {
        if (!_stale(generation)) await _recover(slot, generation, e, s);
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
        await _recover(slot, generation, e, s);
        return;
      }
      if (_stale(generation)) return;
      _publishItem();
      if (seek != null) {
        _pendingSeek = seek;
        _pendingSeekGeneration = generation;
      }
      // play() ends when the sound does, so it is not awaited; its failure is
      // handled like a load failure.
      unawaited(
        engine.play().then<void>(
          (_) {},
          onError: (Object e, StackTrace s) {
            if (!_stale(generation) && epoch == _playlistEpoch) {
              unawaited(_recover(slot, generation, e, s));
            }
          },
        ),
      );
      _afterSlotChanged();
      _saveLastPlayed(force: true);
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
    // The basmala is followed by its ayah, the same repetition.
    if (slot.basmala) return _Slot(slot.item, slot.round);
    if (slot.round + 1 < _prefs.repeat) {
      return _first(slot.item, slot.round + 1);
    }
    if (slot.item + 1 < state.queue.length) return _first(slot.item + 1);
    return _extendQueue() ? _first(slot.item + 1) : null;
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
      final source = await _resolver.resolve(
        state.queue.items[next.item],
        basmala: next.basmala,
      );
      if (epoch != _playlistEpoch || slots.length - 1 > _slot) return;
      slots.add(added = next);
      await engine.append(source);
      added = null;
      _applyPendingSeek();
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
    final before = _slots.isEmpty
        ? null
        : _slots[_slot.clamp(0, _slots.length - 1)];
    final slot = _slots[index];
    if (index == _slot && state.index == slot.item) return;
    _slot = index;
    if (before != null && before.sameUnit(slot)) {
      // From the basmala to its ayah (or back): the same item goes on, from
      // where the first recording left off.
      final start = _inItem(Duration.zero);
      if (state.position < start || slot.basmala) {
        state = state.copyWith(position: start);
      }
      _afterSlotChanged();
      _applyPendingSeek();
      return;
    }
    if (before == null || before.item != slot.item) {
      _basmalaLength = null;
      _ayahLength = null;
    }
    state = state.copyWith(
      index: slot.item,
      position: Duration.zero,
      clearDuration: true,
      clearError: true,
    );
    _publishItem();
    _afterSlotChanged();
  }

  /// The place in the item of the engine's position [engine] in the current
  /// recording: after the basmala, the basmala's length is added.
  Duration _inItem(Duration engine) {
    final item = state.item;
    if (item == null || !item.hasBasmala || _slots.isEmpty) return engine;
    return _slots[_slot].basmala
        ? engine
        : engine + (_basmalaLength ?? Duration.zero);
  }

  void _onPosition(Duration engine) {
    if (_disposed || state.item == null) return;
    final position = _inItem(engine);
    if (position == state.position) return;
    if (position > Duration.zero) {
      _recovered.removeWhere((r) => r.$1 == state.item);
    }
    state = state.copyWith(position: position);
    if (_engineWantsToPlay) _saveLastPlayed();
  }

  /// The engine says how long the current recording is. The item's length is
  /// known when it has no basmala, or once both of its recordings were heard.
  void _onDuration(Duration? duration) {
    final item = state.item;
    if (_disposed || item == null) return;
    Duration? length = duration;
    if (item.hasBasmala && _slots.isNotEmpty) {
      if (_slots[_slot].basmala) {
        _basmalaLength = duration;
      } else {
        _ayahLength = duration;
      }
      final b = _basmalaLength;
      final a = _ayahLength;
      length = b != null && a != null ? b + a : null;
    }
    if (_pendingNearEndCheck && !_slots[_slot].basmala && length != null) {
      _pendingNearEndCheck = false;
      if (state.position > length - const Duration(seconds: 1)) {
        unawaited(seekTo(Duration.zero));
      }
    }
    if (length != state.duration) {
      state = state.copyWith(duration: length, clearDuration: length == null);
      _publishItem();
    }
    _applyPendingSeek();
  }

  /// Does the place a resume asked for, when the player knows what it needs.
  /// It does nothing for a request that has been replaced. A place within a
  /// second of the end of the item is dropped for the start.
  void _applyPendingSeek() {
    final target = _pendingSeek;
    final item = state.item;
    final engine = _engine;
    if (target == null ||
        item == null ||
        engine == null ||
        _slots.isEmpty ||
        _pendingSeekGeneration != _generation) {
      return;
    }
    const nearEnd = Duration(seconds: 1);
    final slot = _slots[_slot];
    if (!item.hasBasmala) {
      final length = _ayahLength ?? state.duration;
      if (length == null) return;
      _pendingSeek = null;
      if (target < length - nearEnd) unawaited(seekTo(target));
      return;
    }
    final basmala = _basmalaLength;
    if (basmala == null) return;
    if (target < basmala) {
      _pendingSeek = null;
      unawaited(seekTo(target));
    } else if (slot.basmala) {
      // Needs the ayah's place in the playlist; tried again when it is added.
      if (_slots.length <= _slot + 1) return;
      _pendingSeek = null;
      _pendingNearEndCheck = true;
      state = state.copyWith(position: target);
      unawaited(engine.seek(target - basmala, index: _slot + 1));
    } else {
      _pendingSeek = null;
      state = state.copyWith(position: target);
      unawaited(engine.seek(target - basmala));
    }
  }

  void _onPlaying(bool playing) {
    _engineWantsToPlay = playing;
    _syncStatus();
    _publishPlayback();
    if (!playing && !_busy) _saveLastPlayed(force: true);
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
    // Ended: what is kept is the last recording, from its start.
    state = state.copyWith(position: Duration.zero);
    await stop();
  }

  void _onError(RecitationEngineError error) {
    if (_disposed || _busy || state.item == null) return;
    AppLogger.debug('Recitation: player error (${error.cause.runtimeType})');
    if (_slots.isEmpty) {
      unawaited(
        _recover(
          _first(state.index),
          _generation,
          error.cause,
          StackTrace.current,
        ),
      );
      return;
    }
    final at = error.index;
    final index = at != null && at >= 0 && at < _slots.length
        ? at
        : _slot.clamp(0, _slots.length - 1);
    final failed = _slots[index];
    if (index != _slot) {
      // A clip loaded for later failed: save it now, so it plays from the
      // phone when its turn comes.
      unawaited(_saveAhead(failed));
      return;
    }
    unawaited(_recover(failed, _generation, error.cause, StackTrace.current));
  }

  Future<void> _saveAhead(_Slot slot) async {
    try {
      await _resolver.recover(
        state.queue.items[slot.item],
        basmala: slot.basmala,
      );
    } on Object catch (e) {
      AppLogger.debug('Recitation: could not save ahead (${e.runtimeType})');
    }
  }

  /// A recording failed to play. Each one is recovered once: its file is
  /// fetched again (the reason it cannot be had is the error to show) and the
  /// item plays again from the phone. When it fails again the file is broken,
  /// so it is deleted and the error is shown. After a failure the next saved
  /// item plays if there is one.
  Future<void> _recover(
    _Slot failed,
    int generation,
    Object cause,
    StackTrace stack,
  ) async {
    final engine = _engine;
    if (engine == null || _stale(generation)) return;
    _loading = generation;
    try {
      final item = state.queue.items[failed.item];
      var kind = RecitationErrorKind.other;
      if (_recovered.add((item, failed.basmala))) {
        try {
          await _resolver.recover(item, basmala: failed.basmala);
          if (_stale(generation)) return;
          _loading = null;
          await _startAt(_first(failed.item), generation);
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
        _recovered.remove((item, failed.basmala));
        try {
          await _resolver.discard(item, basmala: failed.basmala);
        } on Object catch (e, s) {
          AppLogger.recovered(e, s, 'Recitation could not delete a clip');
        }
      }
      if (_stale(generation)) return;
      for (var i = failed.item + 1; i < state.queue.length; i++) {
        if (await _resolver.isSaved(state.queue.items[i])) {
          if (_stale(generation)) return;
          _loading = null;
          await _startAt(_first(i), generation);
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

  /// Keeps the place on the device: at most every [lastPlayedSaveEvery]
  /// while playing, and at once with [force] (a new recording, a pause, a
  /// stop).
  void _saveLastPlayed({bool force = false}) {
    final item = state.item;
    if (_disposed ||
        item == null ||
        state.status == RecitationStatus.idle ||
        state.status == RecitationStatus.error) {
      return;
    }
    final now = ref.read(lastPlayedClockProvider)();
    final last = _lastSaved;
    if (!force && last != null && now.difference(last) < lastPlayedSaveEvery) {
      return;
    }
    final record = LastPlayed.ofQueue(state.queue, item, state.position);
    if (record == null) return;
    _lastSaved = now;
    unawaited(
      ref
          .read(lastPlayedProvider.notifier)
          .save(record)
          .then<void>(
            (_) {},
            onError: (Object e, StackTrace s) =>
                AppLogger.recovered(e, s, 'Last played could not be saved'),
          ),
    );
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
      juz: _metadata?.juzOf(item.ayahRef),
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
