import 'dart:async';
import 'dart:math' show Random, max, min;
import 'dart:ui' show PlatformDispatcher;

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart' show listEquals, visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/network/network_status.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/remote_config/remote_values_provider.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/quran_text_providers.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../data/ayah_audio_fetcher.dart';
import '../data/ayah_clip_url.dart';
import '../domain/clip_map.dart';
import '../domain/last_played.dart';
import '../domain/passage_breaks.dart';
import '../domain/playlist.dart';
import '../domain/queue_timeline.dart';
import '../domain/recitation_item.dart';
import '../domain/recitation_prefs.dart';
import '../domain/qiraa.dart';
import '../domain/reciter.dart';
import '../domain/sleep_timer.dart';
import '../domain/surah_bar.dart';
import '../domain/voice_units.dart';
import '../data/clip_cuts.dart';
import '../data/reciters_catalogue.dart';
import 'clip_lengths.dart';
import 'last_played_provider.dart';
import 'playlist_memory_provider.dart';
import 'playlists_providers.dart';
import 'recitation_engine.dart';
import 'recitation_handler.dart';
import 'recitation_providers.dart';
import 'recitation_source_resolver.dart';
import 'span_items.dart';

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
    this._timeline,
    this.repeatEach = RecitationPrefs.defaultRepeat,
    this.repeatQueue = defaultRepeatQueue,
    this.sleep,
    this.basmalaPlaying = false,
    this.istiadhaPlaying = false,
    this.basmalaLength,
  });

  /// The value of [repeatQueue] that plays the queue without end.
  static const int repeatForever = 0;

  /// Most times a queue is played.
  static const int maxRepeatQueue = 99;

  /// Times a queue is played unless asked otherwise: once.
  static const int defaultRepeatQueue = 1;

  /// The recordings being played.
  final RecitationQueue queue;

  /// Index in [queue] of the current item.
  final int index;

  /// What the player is doing.
  final RecitationStatus status;

  /// Why [status] is [RecitationStatus.error].
  final RecitationErrorKind? error;

  /// Where the current item is: for an item that opens with the basmala, the
  /// place runs over both recordings.
  final Duration position;

  /// Length of the current item, when known.
  final Duration? duration;

  /// The whole queue laid out in time, for the seek bar. Empty while nothing
  /// is known about the lengths.
  QueueTimeline get timeline => _timeline ?? QueueTimeline.empty;
  final QueueTimeline? _timeline;

  /// Times each ayah is played (1 to 99).
  final int repeatEach;

  /// Times the whole queue is played: 1 once, 2 to 99, or 0 without end. It
  /// belongs to this queue only: every new queue starts at once.
  final int repeatQueue;

  /// The running sleep timer, or null. It belongs to the queue playing: stop
  /// and starting a new queue cancel it.
  final SleepTimerState? sleep;

  /// Whether the clip playing now is the basmala that opens the surah of
  /// [item] (heard as part of its ayah 1, which [currentAyahProvider] still
  /// reports).
  final bool basmalaPlaying;

  /// Whether the isti'adha said before a passage that does not follow the one
  /// heard is what is playing (D-295).
  final bool istiadhaPlaying;

  /// How long the basmala that opens the current item is, once the player has
  /// said; null before that and for an item without one.
  final Duration? basmalaLength;

  /// The surah whose opening basmala is playing, or null.
  int? get basmalaSurah => basmalaPlaying ? item?.surah : null;

  /// The item now playing, or null when idle.
  RecitationItem? get item =>
      index >= 0 && index < queue.length ? queue.items[index] : null;

  /// For a playlist queue, the id of the playlist entry now playing; null
  /// otherwise.
  String? get entryId => item?.entryId;

  /// Whether sound is coming out (or about to).
  bool get playing => status == RecitationStatus.playing;

  /// Whether something is queued, playing or not.
  bool get isActive => status != RecitationStatus.idle;

  /// Where the player is on the whole queue's bar: the start of the current
  /// item plus [position] in it (the basmala part included), stretched over
  /// the item's place on the bar when its true length differs (D-229).
  Duration get queuePosition {
    if (timeline.isEmpty || index < 0 || index >= timeline.length) {
      return position;
    }
    return timeline.positionOf(
      index,
      timeline.onBar(index, position, length: duration, head: basmalaLength),
    );
  }

  /// Length of the whole queue, or null while nothing is known about it.
  Duration? get queueDuration => timeline.isEmpty ? null : timeline.total;

  /// The items of the current one's section, from its first to its last: its
  /// surah, or a playlist entry's part of it. Null while nothing is known about
  /// the lengths.
  ({int first, int last})? get _section {
    final now = item;
    final count = min(timeline.length, queue.length);
    if (now == null || index >= count) return null;
    bool same(int i) =>
        queue.items[i].surah == now.surah &&
        queue.items[i].entryId == now.entryId;
    var first = index;
    while (first > 0 && same(first - 1)) {
      first--;
    }
    var last = index;
    while (last + 1 < count && same(last + 1)) {
      last++;
    }
    return (first: first, last: last);
  }

  /// Where the current section, what the players' bars show, starts in the
  /// queue: a queue of many surahs shows one at a time (D-267).
  Duration get sectionStart => switch (_section) {
    final section? => timeline.offsetOf(section.first),
    null => Duration.zero,
  };

  /// Length of the current section, or null while nothing is known about it.
  Duration? get sectionDuration => switch (_section) {
    final section? =>
      timeline.offsetOf(section.last) +
          timeline.lengthOf(section.last) -
          timeline.offsetOf(section.first),
    null => null,
  };

  /// Where the player is in the current section.
  Duration get sectionPosition => queuePosition - sectionStart;

  /// Whether [queueDuration] has estimated parts in it.
  bool get queueEstimated => timeline.estimated;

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
    QueueTimeline? timeline,
    int? repeatEach,
    int? repeatQueue,
    SleepTimerState? sleep,
    bool clearSleep = false,
    bool? basmalaPlaying,
    bool? istiadhaPlaying,
    Duration? basmalaLength,
  }) => RecitationState(
    queue: queue ?? this.queue,
    index: index ?? this.index,
    status: status ?? this.status,
    error: clearError ? null : (error ?? this.error),
    position: position ?? this.position,
    duration: clearDuration ? null : (duration ?? this.duration),
    timeline: timeline ?? _timeline,
    repeatEach: repeatEach ?? this.repeatEach,
    repeatQueue: repeatQueue ?? this.repeatQueue,
    sleep: clearSleep ? null : (sleep ?? this.sleep),
    basmalaPlaying: basmalaPlaying ?? this.basmalaPlaying,
    istiadhaPlaying: istiadhaPlaying ?? this.istiadhaPlaying,
    basmalaLength: basmalaLength ?? (clearDuration ? null : this.basmalaLength),
  );
}

/// The number of letters of each ayah (Hafs numbering), for estimating how
/// long a recording is before it is heard. Tests override it.
final recitationLettersProvider = FutureProvider<int? Function(AyahRef)>((
  ref,
) async {
  final text = await ref.watch(quranTextProvider.future);
  return (AyahRef ayah) => text.clean(ayah).length;
});

/// The engine, made on first use. Tests override it.
final recitationEngineProvider = Provider<RecitationEngine>((ref) {
  final engine = JustAudioRecitationEngine(
    // What is heard is kept within the person's limit on the space.
    prepare: () async {
      final prefs = await ref.read(recitationPrefsProvider.future);
      await ref
          .read(heardAudioProvider)
          .configure(prefs.storageCapBytes, keep: prefs.keepHeard);
    },
  );
  ref.onDispose(engine.dispose);
  return engine;
});

/// The saving and choosing of sources. Tests override it.
final recitationSourceResolverProvider = Provider<RecitationSourceResolver>(
  (ref) => RecitationSourceResolver(
    ref.watch(ayahAudioStoreProvider),
    clipOf: ref.watch(surahClipOfProvider),
    ayahItemOf: ref.watch(ayahItemOfProvider),
    health: ref.watch(audioHostHealthProvider),
    online: () async =>
        await ref.read(networkKindProvider)() != NetworkKind.offline,
    keptWhole: (url) async => (await ref.read(heardAudioProvider).recordings())
        .any((r) => r.complete && r.url == url),
    forgetKept: ref.watch(heardAudioProvider).remove,
    // Waited for: playback may start before the choice is read.
    keeps: () async =>
        (await ref.read(recitationPrefsProvider.future)).keepHeard,
    mirrorOf: (url) => ref.read(remoteValuesProvider).recitationMirrors
        ? surahMirrorUri(url)
        : null,
  ),
);

/// The notification words, in the app's current language and digits. The
/// controller reads it at each new queue, so a language change shows up at the
/// next recitation. Tests override it.
final recitationLabelsProvider = FutureProvider<RecitationLabels>((ref) async {
  final metadata = await ref.watch(quranMetadataProvider.future);
  final settings = await ref.watch(settingsProvider.future);
  await initializeDateFormatting(settings.localeCode);
  return RecitationLabels(
    languageCode: settings.localeCode,
    surahName: (surah) =>
        metadata.surahs[surah - 1].nameIn(settings.localeCode),
    formatNumber: (number) =>
        formatDigits(number, arabic: settings.appArabicDigits),
    formatTime: (at) => formatDisplayDigits(
      (PlatformDispatcher.instance.alwaysUse24HourFormat
              ? DateFormat.Hm(settings.localeCode)
              : DateFormat.jm(settings.localeCode))
          .format(at),
      arabic: settings.appArabicDigits,
    ),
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
    builder: () =>
        RecitationHandler(releaseForeground: releaseRecitationForeground),
    config: AudioServiceConfig(
      androidNotificationChannelId: 'net.mrecode.mre_quran.recitation',
      androidNotificationChannelName: RecitationLabels.channelName(
        settings.localeCode,
      ),
      androidNotificationIcon: 'drawable/ic_stat_mre',
      androidNotificationOngoing: false,
      // What a headset or a watch's skip keys move by.
      fastForwardInterval: recitationSkip,
      rewindInterval: recitationSkip,
      // The notification stays after a pause, so a headset button or the
      // lock screen can resume. With `true` the service leaves the foreground
      // on pause, and on Android 12+ starting it again from the background
      // (after a call, say) can throw
      // ForegroundServiceStartNotAllowedException. The notification goes with
      // the stop button or when the recitation ends.
      androidStopForegroundOnPause: false,
    ),
  );
});

/// Starts the periodic tick of the sleep timer. Tests override it with a
/// ticker they drive by hand.
typedef SleepTicker = Timer Function(Duration period, void Function() onTick);

/// The ticker of the sleep timer: a plain [Timer] owned by the controller, so
/// it needs no widget and keeps running when the Activity is gone.
final sleepTickerProvider = Provider<SleepTicker>(
  (ref) =>
      (period, onTick) => Timer.periodic(period, (_) => onTick()),
);

/// The clock the sleep timer counts by. Tests override it.
final sleepClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// How long the volume takes to fade to silence at the end of a sleep timer.
const Duration sleepFadeDuration = Duration(seconds: 30);

/// The source of randomness for shuffling a playlist's entries. Tests
/// override it with a seeded one.
final playlistShuffleRandomProvider = Provider<Random>((ref) => Random());

/// The last lesson heard to its end; null until one was. Each end is a new
/// value, also of the same surah again.
final lessonEndProvider = NotifierProvider<LessonEndNotifier, LessonEnd?>(
  LessonEndNotifier.new,
);

/// A lesson of [surah] heard to its end, the [number]th lesson to end.
typedef LessonEnd = ({int surah, int number});

/// Owns [lessonEndProvider].
class LessonEndNotifier extends Notifier<LessonEnd?> {
  @override
  LessonEnd? build() => null;

  /// Notes that the lesson of [surah] ended.
  void ended(int surah) =>
      state = (surah: surah, number: (state?.number ?? 0) + 1);
}

/// The player. Starts nothing until a recitation is asked for.
final recitationControllerProvider =
    NotifierProvider<RecitationController, RecitationState>(
      RecitationController.new,
    );

/// The Mushaf edition's ayah of the recording playing now, or null when
/// nothing plays. While a surah's basmala plays it is its first ayah: the
/// basmala itself is told by [RecitationState.basmalaSurah].
final currentAyahProvider = Provider<AyahRef?>((ref) {
  final (hafs, half) = ref.watch(
    recitationControllerProvider.select(
      (state) => (state.item?.ayahRef, state.item?.half),
    ),
  );
  if (hafs == null) return null;
  return ref.watch(clipMapProvider).value?.editionOf(hafs, half: half);
});

/// One place in the engine's playlist: a recording of an item, in which
/// repetition. An item that opens with the basmala takes two kinds of place,
/// the basmala's and then the ayah's: each is repeated and stepped to on its
/// own, as an ayah is.
class _Slot {
  const _Slot(
    this.item,
    this.round, {
    this.basmala = false,
    this.istiadha = false,
    this.lap = 0,
  });
  final int item;
  final int round;

  /// How many times the whole queue has been played before this place.
  final int lap;

  /// Whether this place is the basmala that opens the item.
  final bool basmala;

  /// Whether this place is the isti'adha said before the item, which does not
  /// follow what was heard (D-295). No part of the item's time.
  final bool istiadha;

  /// The same place of the item now at [index] of the queue.
  _Slot movedTo(int index) =>
      _Slot(index, round, basmala: basmala, istiadha: istiadha, lap: lap);

  /// Whether going from this place to [other] goes on within one item, from
  /// its isti'adha or basmala to its ayah or back, rather than starting
  /// something again.
  bool goesOnTo(_Slot other) =>
      item == other.item &&
      lap == other.lap &&
      (basmala != other.basmala || istiadha != other.istiadha);

  @override
  bool operator ==(Object other) =>
      other is _Slot &&
      other.item == item &&
      other.round == round &&
      other.lap == lap &&
      other.basmala == basmala &&
      other.istiadha == istiadha;

  @override
  int get hashCode => Object.hash(item, round, basmala, istiadha, lap);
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

  /// Whether the last load was asked to play, not only to be ready.
  bool _loadPlays = true;

  /// The furthest surah this queue has played into: what a queue that goes on
  /// has loaded past it is not on the seek bar yet.
  int _reachedSurah = 0;

  /// Whether the person has it paused, loading or not.
  bool get _paused =>
      state.status == RecitationStatus.paused ||
      (_busy && !_loadPlays && !_engineWantsToPlay);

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
  Timer? _pendingTimer;

  /// How long a place to go to waits for the lengths it needs before it is
  /// given up.
  @visibleForTesting
  static Duration pendingSeekTimeout = const Duration(seconds: 15);

  /// Forgets the place waiting for the player, so a newer request is never
  /// overridden by it and the position follows the player again.
  void _dropPendingSeek() {
    _pendingSeek = null;
    _pendingNearEndCheck = false;
    _pendingTimer?.cancel();
    _pendingTimer = null;
  }

  /// Set after a resume into the ayah's part of an item with a basmala:
  /// when its length arrives, a place within a second of its end is dropped
  /// for the start.
  bool _pendingNearEndCheck = false;

  /// Whether a pending place is kept inside the item (a seek in the queue)
  /// rather than dropped for the start when it falls at the end (a resume).
  bool _pendingClamp = false;
  DateTime? _lastSaved;

  /// What is known about how long the recordings are, for the timeline.
  final ClipLengths _lengths = ClipLengths();

  /// The length each item of the queue was laid out with.
  final HeldLengths _held = HeldLengths();

  /// Whether the place waited for is one on the bar, not a time in the item.
  bool _pendingOnBar = false;
  final SteadyLength _barLength = SteadyLength();

  /// The queue whose saved files were measured, so it is done once.
  RecitationQueue? _probedQueue;
  bool _engineLoading = false;
  bool _engineWantsToPlay = false;
  bool _disposed = false;

  bool get _busy => _loading != null;

  /// The queue's own count of plays of each ayah, or null for the person's
  /// saved choice.
  int? _ownRepeatEach;

  /// How many times each ayah of the queue plays.
  int get _each => _ownRepeatEach ?? _prefs.repeat;

  /// The speed heard now: the saved one, and normal for a lesson.
  double _speed = RecitationPrefs.defaultSpeed;

  /// A state with nothing queued that keeps the repeat choices.
  RecitationState _fresh([RecitationStatus status = RecitationStatus.idle]) =>
      RecitationState(status: status, repeatEach: _prefs.repeat);
  bool _stale(int generation) => _disposed || generation != _generation;

  RecitationSourceResolver get _resolver =>
      ref.read(recitationSourceResolverProvider);

  @override
  RecitationState build() {
    ref.listen(featuresProvider, (_, features) {
      if (!features.recites) unawaited(stop());
    });
    final resolver = _resolver;
    ref.onDispose(() {
      _disposed = true;
      _pendingTimer?.cancel();
      _sleepTicker?.cancel();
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
  Future<void> _playBuilt(
    Future<RecitationQueue> Function() build, {
    int? repeat = RecitationState.defaultRepeatQueue,
    int Function(RecitationQueue queue)? startAt,
    int? repeatEach,
  }) async {
    final starting = state.status == RecitationStatus.idle;
    if (state.queue.isEmpty && state.status == RecitationStatus.loading) {
      return;
    }
    if (starting) {
      state = _fresh(RecitationStatus.loading);
    }
    final RecitationQueue queue;
    try {
      queue = await build();
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Recitation could not be queued');
      if (starting && state.queue.isEmpty) state = _fresh();
      return;
    }
    if (queue.isEmpty) {
      if (starting && state.queue.isEmpty) state = _fresh();
      return;
    }
    await playQueue(
      queue,
      startIndex: startAt?.call(queue) ?? 0,
      repeat: repeat ?? await _repeatOf(queue),
      repeatEach: repeatEach,
    );
  }

  /// How many times over [queue] is played when nothing else is said: a
  /// playlist's own choice, else once.
  Future<int> _repeatOf(RecitationQueue queue) async {
    final id = queue.playlistId;
    if (id == null) return RecitationState.defaultRepeatQueue;
    return (await ref.read(playlistMemoriesProvider.notifier).of(id)).repeat;
  }

  /// Plays one ayah of the Mushaf edition (two clips when the reading's ayah
  /// holds two Hafs ayahs, half a clip when it is half of one).
  Future<void> playAyah(AyahRef editionAyah) => _playBuilt(() async {
    final reciter = ref.read(currentReciterProvider);
    final map = await ref.read(clipMapProvider.future);
    return RecitationQueue(<RecitationItem>[
      for (final hafs in map.hafsOf(editionAyah))
        RecitationItem(
          reciter: reciter,
          surah: hafs.surah,
          ayah: hafs.ayah,
          half: map.halfOf(editionAyah, hafs),
        ),
    ]);
  });

  /// Plays from [editionAyah] to the end of its surah, then on to the next
  /// surahs when the person allows it.
  Future<void> playFromAyah(AyahRef editionAyah, {String? title}) => _playBuilt(
    () async {
      final reciter = ref.read(currentReciterProvider);
      final map = await ref.read(clipMapProvider.future);
      final metadata = await ref.read(quranMetadataProvider.future);
      final first = map.hafsOf(editionAyah).first;
      final queue = RecitationQueue.fromAyah(
        reciter,
        first,
        (surah) => metadata.surahs[surah - 1].ayahCount,
        continueIntoNext: true,
        title: title,
      );
      // Starting at the second ayah of a split one leaves the first out.
      final half = map.halfOf(editionAyah, first);
      if (half != AyahHalf.second || queue.isEmpty) return queue;
      return RecitationQueue(
        <RecitationItem>[queue.items.first.only(half), ...queue.items.skip(1)],
        title: title,
        continuesToNextSurah: true,
      );
    },
  );

  /// Plays one ayah given in Hafs numbering, the numbering of the recordings,
  /// whatever Mushaf edition is open. For an ayah of the open edition use
  /// [playAyah].
  Future<void> playHafsAyah(int surah, int ayah) => _playBuilt(
    () async => RecitationQueue.forAyah(
      ref.read(currentReciterProvider),
      AyahRef(surah, ayah),
    ),
  );

  /// Plays the ayahs from [from] to [to] inclusive (Hafs numbering; swapped
  /// when reversed, kept within the Quran), across any number of surahs. Each
  /// surah's part that starts at ayah 1 opens with its basmala. It stops at
  /// [to], never going on past it, after [repeat] plays of it (1 once, 2 to
  /// 99, 0 without end). [reciterId] null is the current reciter.
  /// [repeatEach] plays each ayah that many times in this queue alone, without
  /// touching the saved choice. A [lesson] leaves the person's own listening
  /// as it was (see [RecitationQueue.lesson]). A span of the Mushaf edition
  /// that opens on the second half of [from] ([fromHalf]) or closes on the
  /// first half of [to] ([toHalf]) leaves the other half out.
  Future<void> playSpan({
    required AyahRef from,
    required AyahRef to,
    String? title,
    int repeat = RecitationState.defaultRepeatQueue,
    String? reciterId,
    int? repeatEach,
    bool lesson = false,
    AyahHalf? fromHalf,
    AyahHalf? toHalf,
  }) => _playBuilt(
    () async {
      final metadata = await ref.read(quranMetadataProvider.future);
      final items = spanItems(metadata, _reciterFor(reciterId), from, to);
      if (items.isNotEmpty) {
        if (fromHalf == AyahHalf.second && items.first.ayahRef == from) {
          items.first = items.first.only(fromHalf);
        }
        if (toHalf == AyahHalf.first && items.last.ayahRef == to) {
          items.last = items.last.only(toHalf);
        }
      }
      return RecitationQueue(items, title: title, lesson: lesson);
    },
    repeat: repeat,
    repeatEach: repeatEach,
  );

  /// Plays [runs] of ayahs (Hafs numbering), one after the other as one
  /// queue, each as [playSpan] would.
  Future<void> playSpans(
    List<({AyahRef from, AyahRef to})> runs, {
    String? reciterId,
  }) => _playBuilt(() async {
    final metadata = await ref.read(quranMetadataProvider.future);
    final reciter = _reciterFor(reciterId);
    return RecitationQueue(<RecitationItem>[
      for (final run in runs) ...spanItems(metadata, reciter, run.from, run.to),
    ]);
  });

  Reciter _reciterFor(String? id, [Reciter? fallback]) =>
      (id == null ? null : RecitersCatalogue.byId(id)) ??
      fallback ??
      ref.read(currentReciterProvider);

  /// The queue of [playlist]: its entries in order (or shuffled), each as
  /// [playSpan] would play it, with the entry's own reciter or the current
  /// one (or [fallback] when given, for a resume). Every item knows its entry's
  /// id. With [shuffle] the entries (not the ayahs) are put in random order
  /// once, the entry at index [first] leading when given.
  RecitationQueue _playlistQueue(
    Playlist playlist,
    QuranMetadata metadata, {
    bool shuffle = false,
    int? first,
    Reciter? fallback,
  }) {
    final order = <int>[for (var i = 0; i < playlist.entries.length; i++) i];
    if (shuffle) {
      order.shuffle(ref.read(playlistShuffleRandomProvider));
      // A short list often comes out as it was written, and then the button
      // seems to do nothing.
      if (order.length > 1 && listEquals(order, _written(order.length))) {
        order.add(order.removeAt(0));
      }
      if (first != null && order.remove(first)) order.insert(0, first);
    }
    return RecitationQueue(
      <RecitationItem>[
        for (final i in order)
          ...spanItems(
            metadata,
            _reciterFor(playlist.entries[i].reciterId, fallback),
            playlist.entries[i].from,
            playlist.entries[i].to,
            entryId: playlist.entries[i].id,
          ),
      ],
      title: playlist.name,
      playlistId: playlist.id,
    );
  }

  static List<int> _written(int length) => <int>[
    for (var i = 0; i < length; i++) i,
  ];

  /// Whether the playlist [id] is still there: one deleted while it plays is
  /// not remembered again.
  bool _isKept(String id) => ref.read(playlistProvider(id)) != null;

  Future<Playlist?> _playlistById(String id) async {
    await ref.read(playlistsProvider.future);
    return ref.read(playlistProvider(id));
  }

  /// Plays the playlist [playlistId] as one gapless queue named after it:
  /// its entries in order, each entry with its own reciter or the current
  /// one. [startEntry] (an index into its entries; null for none) starts at
  /// that entry. With [shuffle] the entries are put in random order once, as
  /// remembered for this playlist when null; the start entry, only when one is
  /// given, leads. [repeat] is the queue repeat
  /// (1 once, 2 to 99, 0 without end), the one remembered for this playlist
  /// when null.
  /// A missing or empty playlist does nothing. The queue is a snapshot:
  /// editing the playlist while it plays changes nothing.
  Future<void> playPlaylist(
    String playlistId, {
    int? startEntry,
    bool? shuffle,
    int? repeat,
  }) {
    String? startId;
    return _playBuilt(
      () async {
        final playlist = await _playlistById(playlistId);
        if (playlist == null || playlist.entries.isEmpty) {
          return RecitationQueue.empty;
        }
        final metadata = await ref.read(quranMetadataProvider.future);
        final first = startEntry?.clamp(0, playlist.entries.length - 1);
        startId = first == null ? null : playlist.entries[first].id;
        return _playlistQueue(
          playlist,
          metadata,
          shuffle: shuffle ?? await _isShuffled(playlist.id),
          first: first,
        );
      },
      repeat: repeat,
      startAt: (queue) {
        final id = startId;
        if (id == null) return 0;
        final i = queue.items.indexWhere((item) => item.entryId == id);
        return i < 0 ? 0 : i;
      },
    );
  }

  /// Plays the playlist [playlistId] from its entry [entryId] on, in the order
  /// it is heard in (shuffled or not).
  /// Does nothing when the playlist or the entry is not there.
  Future<void> playPlaylistEntry(String playlistId, String entryId) async {
    final playlist = await _playlistById(playlistId);
    final index = playlist?.entries.indexWhere((e) => e.id == entryId) ?? -1;
    if (index < 0) return;
    await playPlaylist(playlistId, startEntry: index);
  }

  /// Goes on with the playlist [playlistId] from where it was left, in the
  /// voices it would be played in now, or plays it from its start when there is
  /// nowhere to go on from.
  Future<void> resumePlaylist(String playlistId) async {
    if (state.queue.isEmpty && state.status == RecitationStatus.loading) {
      return;
    }
    final generation = ++_generation;
    final memory = await ref
        .read(playlistMemoriesProvider.notifier)
        .of(playlistId);
    final playlist = await _playlistById(playlistId);
    if (_stale(generation)) return;
    final place = playlist == null ? null : memory.placeIn(playlist);
    if (place == null) return playPlaylist(playlistId);
    final metadata = await ref.read(quranMetadataProvider.future);
    if (_stale(generation)) return;
    final built = await _resumePlaylist(place, metadata, sameVoice: false);
    if (_stale(generation)) return;
    if (built == null) return playPlaylist(playlistId);
    await _playFrom(built, place, generation);
  }

  /// Plays or pauses the playlist [playlistId]: the one playing pauses, paused
  /// it goes on, and another one takes over from where it was left.
  Future<void> togglePlaylist(String playlistId) {
    if (!state.isActive || state.queue.playlistId != playlistId) {
      return resumePlaylist(playlistId);
    }
    return state.status == RecitationStatus.playing ? pause() : resume();
  }

  /// Plays [built], a playlist, from [place] in it.
  Future<void> _playFrom(
    ({RecitationQueue queue, int index}) built,
    LastPlayed place,
    int generation,
  ) async {
    final repeat = await _repeatOf(built.queue);
    if (_stale(generation)) return;
    // A time in one voice says nothing in another.
    final same = built.queue.items[built.index].reciter.id == place.reciterId;
    await _play(
      built.queue,
      built.index,
      generation,
      repeatQueue: repeat,
      seek: same && place.position > _restartBeyond ? place.position : null,
      secondHalf: place.secondHalf,
    );
  }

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
    if (saved.playlistId != null) {
      // A playlist is rebuilt from the playlist itself; if it was deleted or
      // changed shape, the saved surah and ayah are played without its name.
      final built = await _resumePlaylist(saved, metadata);
      if (_stale(generation)) return;
      if (built != null) {
        return _playFrom(built, saved, generation);
      }
      return _resume(saved.withoutPlaylist(), metadata, generation);
    }
    return _resume(saved, metadata, generation);
  }

  Future<({RecitationQueue queue, int index})?> _resumePlaylist(
    LastPlayed saved,
    QuranMetadata metadata, {
    bool sameVoice = true,
  }) async {
    try {
      final playlist = await _playlistById(saved.playlistId!);
      if (playlist == null || playlist.entries.isEmpty) return null;
      final saved0 = saved.entryId;
      if (saved0 == null) return null;
      final at = playlist.entries.indexWhere((e) => e.id == saved0);
      final queue = _playlistQueue(
        playlist,
        metadata,
        // Shuffled, what was being heard leads and the rest follow it.
        shuffle: await _isShuffled(playlist.id),
        first: at < 0 ? null : at,
        fallback: sameVoice ? RecitersCatalogue.byId(saved.reciterId) : null,
      );
      final index = queue.items.indexWhere(
        (item) =>
            item.entryId == saved0 &&
            item.surah == saved.surah &&
            item.ayah == saved.ayah.clamp(1, 1 << 20),
      );
      return index < 0 ? null : (queue: queue, index: index);
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Playlist could not be resumed');
      return null;
    }
  }

  Future<void> _resume(
    LastPlayed saved,
    QuranMetadata metadata,
    int generation,
  ) async {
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
      secondHalf: saved.secondHalf,
    );
  }

  /// Plays [queue] from [startIndex], [repeat] times over (1 once, 2 to 99,
  /// 0 without end). The repeat is the queue's own and ends with it.
  Future<void> playQueue(
    RecitationQueue queue, {
    int startIndex = 0,
    int repeat = RecitationState.defaultRepeatQueue,
    int? repeatEach,
  }) => _play(
    queue,
    startIndex,
    ++_generation,
    repeatQueue: _queueRepeat(repeat),
    repeatEach: repeatEach,
  );

  static int _queueRepeat(int times) => times < 0
      ? RecitationState.defaultRepeatQueue
      : times.clamp(
          RecitationState.repeatForever,
          RecitationState.maxRepeatQueue,
        );

  Future<void> _play(
    RecitationQueue wanted,
    int wantedStart,
    int generation, {
    Duration? seek,
    bool secondHalf = false,
    int repeatQueue = RecitationState.defaultRepeatQueue,
    int? repeatEach,
  }) async {
    if (wanted.isEmpty || !ref.read(featuresProvider).recites) return;
    var queue = wanted;
    var startIndex = wantedStart;
    if (wanted.items.any((item) => item.reciter.isSurahRecording)) {
      try {
        (:queue, start: startIndex) = await _divided(wanted, wantedStart);
      } on Object catch (e, s) {
        AppLogger.recovered(e, s, 'Recitation could not divide the queue');
        if (_stale(generation)) return;
        state = RecitationState(
          queue: wanted,
          index: wantedStart.clamp(0, wanted.length - 1),
          status: RecitationStatus.loading,
          repeatEach: _each,
          repeatQueue: repeatQueue,
        );
        _fail(RecitationErrorKind.other);
        return;
      }
      if (_stale(generation)) return;
      if (queue.isEmpty) {
        // The reading counts no ayah in what was asked.
        if (state.queue.isEmpty && state.status == RecitationStatus.loading) {
          state = _fresh();
        }
        return;
      }
    }
    await _loadLengths(queue);
    if (_stale(generation)) return;
    var start = startIndex.clamp(0, queue.length - 1);
    // A resume into the second part of an ayah: its unit follows the first.
    if (secondHalf &&
        start + 1 < queue.length &&
        queue.items[start + 1].half == AyahHalf.second &&
        queue.items[start + 1].ayahRef == queue.items[start].ayahRef) {
      start++;
    }
    _resolver.cancelPrefetch();
    _recovered.clear();
    _reachedSurah = 0;
    // Another playlist takes over: this one is left where it is.
    if (state.queue.playlistId != null) _saveLastPlayed(force: true);
    // A new queue started by the person cancels the sleep timer.
    _endSleep();
    _held.clear();
    _ownRepeatEach = repeatEach?.clamp(
      RecitationPrefs.minRepeat,
      RecitationPrefs.maxRepeat,
    );
    state = RecitationState(
      queue: queue,
      index: start,
      status: RecitationStatus.loading,
      repeatEach: _each,
      repeatQueue: repeatQueue,
    );
    _lastLap = 0;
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
    _speed = queue.lesson ? RecitationPrefs.defaultSpeed : _prefs.speed;
    await _engine?.setSpeed(_speed);
    if (_stale(generation)) return;
    _rebuildTimeline();
    unawaited(_probeSaved());
    unawaited(_keepSeparators());
    await _startAt(_first(start, 0, 0), generation, seek: seek);
  }

  /// Fetches the isti'adha a queue with breaks will say, so that it is there
  /// if the connection is lost on the way (D-295).
  Future<void> _keepSeparators() async {
    final metadata = _metadata;
    final queue = state.queue;
    if (metadata == null || queue.lesson) return;
    final items = queue.items;
    int ayahCount(int surah) => metadata.surahs[surah - 1].ayahCount;
    if (!hasBreak(items, ayahCount, unitsOf: _unitsOf)) return;
    await ref.read(istiadhaStoreProvider).prefetch({
      for (final item in items) item.reciter,
    });
  }

  /// How [reciter] divides a queue of Hafs ayahs, once loaded (see
  /// [VoiceUnits]); a Hafs reciter's every ayah is one.
  VoiceUnits _unitsOf(Reciter reciter) => reciter.isSurahRecording
      ? ref.read(voiceUnitsProvider(reciter)).value ?? VoiceUnits.identity
      : VoiceUnits.identity;

  /// [items] as the ayahs each reciter says: for a reciter whose recordings
  /// are one for each surah, one item for each ayah of his own reading, so no
  /// word is played twice. The units of those reciters are loaded already.
  ({List<RecitationItem> items, List<int> indexOf}) _divide(
    List<RecitationItem> items,
  ) {
    final out = <RecitationItem>[];
    final indexOf = <int>[];
    var i = 0;
    while (i < items.length) {
      final reciter = items[i].reciter;
      var j = i;
      while (j < items.length && items[j].reciter == reciter) {
        j++;
      }
      final run = _unitsOf(reciter).divide(items.sublist(i, j));
      for (final at in run.indexOf) {
        indexOf.add(out.length + at);
      }
      out.addAll(run.items);
      i = j;
    }
    return (items: out, indexOf: indexOf);
  }

  /// [queue] divided (see [_divide]), and the place [start] has in it.
  Future<({RecitationQueue queue, int start})> _divided(
    RecitationQueue queue,
    int start,
  ) async {
    for (final reciter in {
      for (final item in queue.items)
        if (item.reciter.isSurahRecording) item.reciter,
    }) {
      await ref.read(voiceUnitsProvider(reciter).future);
    }
    final divided = _divide(queue.items);
    final at = divided.indexOf.isEmpty
        ? 0
        : divided.indexOf[start.clamp(0, divided.indexOf.length - 1)];
    return (queue: queue.withItems(divided.items), start: at);
  }

  /// The first place of the item at [index]: its basmala when it has one.
  /// It is in the lap now playing unless [lap] is given.
  _Slot _first(int index, [int round = 0, int? lap]) => _Slot(
    index,
    round,
    basmala: state.queue.items[index].hasBasmala,
    lap: lap ?? _lap,
  );

  /// The lap of the queue now playing (0 for the first), kept when no place
  /// is loaded.
  int get _lap =>
      _slots.isEmpty ? _lastLap : _slots[_slot.clamp(0, _slots.length - 1)].lap;
  int _lastLap = 0;

  // ---- controls ---------------------------------------------------------

  /// Plays or resumes; retries the current recording after an error.
  @override
  Future<void> resume() async {
    final engine = _engine;
    final item = state.item;
    if (engine == null || item == null) return;
    if (_sleepEnded) {
      // The sleep timer stopped after the last recording: play it again.
      await _startAt(_first(state.index), ++_generation);
      return;
    }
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
  Future<void> next() async {
    if (state.item == null) return;
    final next = _nextItemSlot();
    if (next == null) return;
    await _startAt(next, ++_generation);
  }

  /// The first place of the item after the current one: the next item, the
  /// start of the queue when it is played again, or the next surah. Null at
  /// the end.
  _Slot? _nextItemSlot() {
    final lap = _lap;
    // What the isti'adha or a basmala opens comes right after it.
    if (state.istiadhaPlaying) return _first(state.index, 0, lap);
    if (state.basmalaPlaying) return _Slot(state.index, 0, lap: lap);
    if (state.index + 1 < state.queue.length) {
      return _first(state.index + 1, 0, lap);
    }
    final times = state.repeatQueue;
    if (times == RecitationState.repeatForever || lap + 1 < times) {
      return _first(0, 0, lap + 1);
    }
    return _extendQueue() ? _first(state.index + 1, 0, lap) : null;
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
  /// the one before. A surah's basmala is a recording of its own.
  Future<void> previous() async {
    final item = state.item;
    if (item == null) return;
    final afterBasmala =
        item.hasBasmala && !state.basmalaPlaying && !state.istiadhaPlaying;
    // Where the recording being heard starts within its item.
    final start = afterBasmala
        ? _basmalaLength ?? Duration.zero
        : Duration.zero;
    if (state.position - start > _restartBeyond) {
      await _seekWithinItem(start);
      return;
    }
    if (afterBasmala) {
      await _startAt(_first(state.index), ++_generation);
      return;
    }
    if (state.index == 0) return _openBefore(item);
    await _startAt(_Slot(state.index - 1, 0, lap: _lap), ++_generation);
  }

  /// A surah queue begins where the listening did, so the ayah before its
  /// first is not in it: the queue is made again from that ayah. A chosen
  /// passage or a playlist holds only what was chosen, and restarts.
  Future<void> _openBefore(RecitationItem item) async {
    final metadata = _metadata;
    if (metadata == null || !state.queue.continuesToNextSurah) {
      return _seekWithinItem(Duration.zero);
    }
    List<RecitationItem> surahOf(int surah) => _divide(
      RecitationQueue.surahItems(
        item.reciter,
        surah,
        (s) => metadata.surahs[s - 1].ayahCount,
      ),
    ).items;
    final here = surahOf(item.surah);
    final at = here.indexWhere(
      (i) => i.ayah == item.ayah && i.half == item.half,
    );
    if (at > 0) return _replaceQueue(here.sublist(at - 1));
    if (item.surah == 1) return _seekWithinItem(Duration.zero);
    return _replaceQueue([surahOf(item.surah - 1).last]);
  }

  // The part of the queue an item belongs to: its playlist entry, else its
  // surah.
  static Object _sectionOf(RecitationItem item) => item.entryId ?? item.surah;

  /// The index of the first item of the section [index] is in.
  int _sectionStart(int index) {
    final items = state.queue.items;
    final section = _sectionOf(items[index]);
    var first = index;
    while (first > 0 && _sectionOf(items[first - 1]) == section) {
      first--;
    }
    return first;
  }

  bool get _oneSection {
    final items = state.queue.items;
    return items.every((i) => _sectionOf(i) == _sectionOf(items.first));
  }

  /// Starts the item at [index] in lap [lap], staying paused when paused.
  Future<void> _skipTo(int index, [int? lap]) =>
      _startAt(_first(index, 0, lap), ++_generation, autoplay: !_paused);

  /// The next surah, or the next entry of a playlist: what the next button of
  /// the notification, the lock screen and a headset does. A surah queue goes
  /// on to the following surah even when it does not by itself. A passage
  /// inside one surah has no next part, so it goes to the next ayah.
  @override
  Future<void> nextSection() async {
    final item = state.item;
    if (item == null) return;
    final items = state.queue.items;
    var at = state.index + 1;
    while (at < items.length && _sectionOf(items[at]) == _sectionOf(item)) {
      at++;
    }
    if (state.queue.continuesToNextSurah) {
      if (at < items.length) return _skipTo(at);
      return _openSurah(item.surah + 1);
    }
    if (_oneSection) at = state.index + 1;
    if (at < items.length) return _skipTo(at);
    final times = state.repeatQueue;
    if (!_oneSection &&
        (times == RecitationState.repeatForever || _lap + 1 < times)) {
      return _skipTo(0, _lap + 1);
    }
  }

  /// Back to the start of this surah or playlist entry; pressed there, to the
  /// one before. A passage inside one surah goes back an ayah instead.
  @override
  Future<void> previousSection() async {
    final item = state.item;
    if (item == null) return;
    final surahs = state.queue.continuesToNextSurah;
    final restart = state.position > _restartBeyond;
    if (!surahs && _oneSection) {
      if (restart || state.index == 0) return _seekWithinItem(Duration.zero);
      return _skipTo(state.index - 1);
    }
    final first = _sectionStart(state.index);
    // A surah queue may start mid-surah: the surah's start is its ayah 1.
    final whole = !surahs || state.queue.items[first].ayah == 1;
    if (state.index != first || restart || !whole) {
      if (!whole) return _openSurah(item.surah);
      if (state.index == first) return _seekWithinItem(Duration.zero);
      return _skipTo(first);
    }
    if (first > 0) {
      final before = _sectionStart(first - 1);
      if (!surahs || state.queue.items[before].ayah == 1) {
        return _skipTo(before);
      }
    }
    if (surahs && item.surah > 1) return _openSurah(item.surah - 1);
    return _seekWithinItem(Duration.zero);
  }

  /// Replaces a surah queue with the whole of [surah] in the same voice. The
  /// sleep timer stays: it is the same listening. Past the last surah it does
  /// nothing.
  Future<void> _openSurah(int surah) async {
    final item = state.item;
    final metadata = _metadata;
    if (item == null || metadata == null || surah > metadata.surahs.length) {
      return;
    }
    final whole = RecitationQueue.forSurah(
      item.reciter,
      surah,
      (s) => metadata.surahs[s - 1].ayahCount,
      continueIntoNext: true,
    );
    await _replaceQueue(_divide(whole.items).items);
  }

  /// Plays [items] as a surah queue that goes on, paused when paused.
  Future<void> _replaceQueue(List<RecitationItem> items) async {
    final autoplay = !_paused;
    final queue = RecitationQueue(items, continuesToNextSurah: true);
    final generation = ++_generation;
    await _loadLengths(queue);
    if (_stale(generation)) return;
    // What is loaded belongs to the old queue.
    _slots = <_Slot>[];
    _playlistEpoch++;
    _lastLap = 0;
    _reachedSurah = 0;
    _resolver.cancelPrefetch();
    _recovered.clear();
    state = state.copyWith(
      queue: queue,
      index: 0,
      repeatQueue: RecitationState.defaultRepeatQueue,
    );
    _held.clear();
    _rebuildTimeline();
    unawaited(_probeSaved());
    await _startAt(_first(0, 0, 0), generation, autoplay: autoplay);
  }

  @override
  Duration get skipStep {
    final seconds = ref.read(recitationPrefsProvider).value?.skipSeconds;
    return seconds == null ? recitationSkip : Duration(seconds: seconds);
  }

  @override
  Future<void> skipBy(Duration by) {
    // Inside the item it is that much of the recording, not of the bar.
    final length = state.duration;
    final at = state.position + by;
    if (!_busy && length != null && at >= Duration.zero && at <= length) {
      return _seekWithinItem(at);
    }
    return seekInQueue(state.queuePosition + by);
  }

  /// Moves to [target] in the whole queue: clamped to it, then to the item it
  /// falls in and the place in that item (and, for an item that opens with the
  /// basmala, the recording it falls in).
  ///
  /// The place shown is the target at once and stays there until the player
  /// has got there, so a bar does not snap back. If the item turns out to be
  /// shorter than its estimate, the place is kept inside it.
  Future<void> seekInQueue(Duration target) async {
    if (state.item == null) return;
    final timeline = state.timeline;
    if (timeline.isEmpty) {
      await _seekWithinItem(target);
      return;
    }
    var at = target < Duration.zero ? Duration.zero : target;
    if (at > timeline.total) at = timeline.total;
    final index = timeline.itemAt(at);
    final inItem = at - timeline.offsetOf(index);
    // While the item is still loading, a seek within it would be lost with the
    // old playlist, so it is loaded again with the new place.
    if (index == state.index && !_busy) {
      await _seekWithinItem(
        timeline.timeAt(
          index,
          inItem,
          length: state.duration,
          head: state.basmalaLength,
        ),
      );
      return;
    }
    await _startAt(
      _first(index),
      ++_generation,
      seek: inItem,
      clamp: true,
      shown: inItem,
      onBar: true,
      autoplay: !_paused,
    );
  }

  /// Moves to [target] in the section shown on the players' bars, never past
  /// its end into the next one.
  Future<void> seekInSection(Duration target) {
    final length = state.sectionDuration;
    if (length == null) return seekInQueue(target);
    final end = length - const Duration(milliseconds: 200);
    var at = target > end ? end : target;
    if (at < Duration.zero) at = Duration.zero;
    return seekInQueue(state.sectionStart + at);
  }

  /// A place on the notification's bar: that place of the surah being heard,
  /// loading the whole surah first when it lies before what is queued.
  @override
  Future<void> seekInSurah(Duration target) async {
    final item = state.item;
    if (item == null) return;
    final bar = _surahBar();
    if (bar == null) return seekInQueue(target);
    var at = SteadyLength.rescale(
      target,
      from: _shownLength(bar),
      to: bar.total,
    );
    // The end of the bar is the end of this surah, not the start of the next.
    final end = bar.total - const Duration(milliseconds: 200);
    if (at > end) at = end;
    if (at < Duration.zero) at = Duration.zero;
    if (at < bar.before) {
      await _openSurah(item.surah);
      return seekInQueue(at);
    }
    await seekInQueue(state.timeline.offsetOf(bar.first) + at - bar.before);
  }

  /// Moves to [position] in the current item, never before its start nor
  /// past its end when the length is known. The position shown is the target
  /// at once; for an item that opens with the basmala it runs over both
  /// recordings and the engine is sent to the one it falls in.
  Future<void> _seekWithinItem(Duration position) async {
    final item = state.item;
    if (item == null) return;
    // This seek is the newest word: a place still waiting is dropped.
    _dropPendingSeek();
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
    if (_slots.isNotEmpty && _slots[_slot].istiadha) {
      // A place in the item: the isti'adha is passed over.
      await _startAt(
        _first(state.index),
        ++_generation,
        seek: target,
        clamp: true,
        shown: target,
        autoplay: !_paused,
      );
      return;
    }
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
    } else if (basmala != null && target < basmala) {
      // Back into the basmala: its place is just before only when the ayah is
      // not on a repetition; else the basmala is loaded again.
      final before = _slot > 0 ? _slots[_slot - 1] : null;
      if (before != null && before.basmala && before.goesOnTo(_slots[_slot])) {
        await engine.seek(target, index: _slot - 1);
      } else {
        await _startAt(
          _first(state.index),
          ++_generation,
          seek: target,
          clamp: true,
          shown: target,
          autoplay: !_paused,
        );
      }
    } else {
      await engine.seek(target - (basmala ?? Duration.zero));
    }
  }

  /// Stops, drops the queue and removes the notification.
  @override
  Future<void> stop() async {
    _saveLastPlayed(force: true);
    _endSleep();
    _generation++;
    _playlistEpoch++;
    _resolver.cancelPrefetch();
    _recovered.clear();
    _slots = <_Slot>[];
    _held.clear();
    _dropPendingSeek();
    final engine = _engine;
    _ownRepeatEach = null;
    state = _fresh();
    _engineWantsToPlay = false;
    _handler?.clearItem();
    _publishPlayback();
    await engine?.stop();
  }

  // ---- sleep timer ------------------------------------------------------

  Timer? _sleepTicker;
  DateTime? _sleepDeadline;

  /// The clock at the timer's last tick.
  DateTime? _sleepSeen;
  double _sleepVolume = 1;
  bool _sleepEnded = false;

  static bool _endKind(SleepTimerSpec? spec) =>
      spec != null && spec.kind != SleepTimerKind.minutes;

  /// Starts a sleep timer for the queue playing (one at a time: a new one
  /// replaces the old). Does nothing when nothing is queued.
  ///
  /// Minutes: the volume fades to silence over the last
  /// [sleepFadeDuration], then the player pauses (it does not stop: the
  /// notification stays and the place is saved) and the volume goes back to
  /// full. The time runs in real time, paused or not.
  ///
  /// End of the surah or of the juz: after the last recording of the one now
  /// playing the player fades the last [sleepFadeDuration] (when the length
  /// is known), then pauses at the end; it never goes on to the next surah
  /// nor plays the queue again.
  ///
  /// Stop, and any new queue the person starts, cancel it; pause and resume
  /// do not.
  Future<void> startSleepTimer(SleepTimerSpec spec) async {
    if (!ref.read(featuresProvider).has(AppFeature.sleepTimer)) return;
    if (_disposed || state.item == null) return;
    final hadEnd = _endKind(state.sleep?.spec);
    _sleepTicker?.cancel();
    _sleepEnded = false;
    final started = ref.read(sleepClockProvider)();
    _sleepSeen = started;
    _sleepDeadline = spec.kind == SleepTimerKind.minutes
        ? started.add(Duration(minutes: spec.minutes!))
        : null;
    state = state.copyWith(
      sleep: SleepTimerState(
        spec: spec,
        remaining: spec.kind == SleepTimerKind.minutes
            ? Duration(minutes: spec.minutes!)
            : null,
        endsAt: _sleepDeadline,
      ),
    );
    _setSleepVolume(1);
    _sleepTicker = ref.read(sleepTickerProvider)(
      const Duration(seconds: 1),
      _sleepTick,
    );
    _sleepTick();
    // What is loaded ahead may go past the end the timer waits for (or may
    // have to be put back).
    if (hadEnd || _endKind(spec)) await _rebuildAhead();
  }

  /// Cancels the sleep timer, putting the volume back.
  void cancelSleepTimer() {
    final hadEnd = _endKind(state.sleep?.spec);
    _endSleep();
    if (hadEnd) unawaited(_rebuildAhead());
  }

  /// Adds [by] to a timer of minutes; does nothing for the other kinds or
  /// when no timer runs.
  void extendSleepTimer(Duration by) {
    final deadline = _sleepDeadline;
    if (state.sleep?.spec.kind != SleepTimerKind.minutes || deadline == null) {
      return;
    }
    _sleepDeadline = deadline.add(by);
    _sleepTick();
  }

  /// When a timer of [spec] started now would stop the player, by the phone's
  /// clock; null when that is not known (paused, or lengths unknown).
  DateTime? sleepEndFor(SleepTimerSpec spec) {
    final now = ref.read(sleepClockProvider)();
    if (spec.minutes case final minutes?) {
      return now.add(Duration(minutes: minutes));
    }
    if (_disposed || !state.playing) return null;
    final left = _sleepLeft(spec);
    return left == null ? null : now.add(left);
  }

  /// The listening left before a timer of [spec] (an end of surah or juz)
  /// stops, at the speed heard now; null when the queue does not reach that
  /// end or its lengths are not known.
  Duration? _sleepLeft(SleepTimerSpec spec) {
    final timeline = state.timeline;
    final at = state.index;
    final count = min(timeline.length, state.queue.length);
    if (_slots.isEmpty || at < 0 || at >= count) return null;
    // Looked for again only when the recording changes: a surah has hundreds.
    final key = (spec, at, count);
    if (_sleepLastKey != key || !identical(_sleepLastQueue, state.queue)) {
      _sleepLastKey = key;
      _sleepLastQueue = state.queue;
      _sleepLast = null;
      for (var i = at; i < count; i++) {
        if (_endsAfter(spec, state.queue.items[i])) {
          _sleepLast = i;
          break;
        }
      }
    }
    final last = _sleepLast;
    if (last == null) return null;
    final here = timeline.lengthOf(at);
    final played = state.queuePosition - timeline.offsetOf(at);
    final after =
        timeline.offsetOf(last) +
        timeline.lengthOf(last) -
        timeline.offsetOf(at) -
        here;
    final left =
        here * max(1, _each - _slots[_slot].round) - played + after * _each;
    return left <= Duration.zero
        ? Duration.zero
        : Duration(milliseconds: (left.inMilliseconds / _speed).round());
  }

  int? _sleepLast;
  Object? _sleepLastKey;
  RecitationQueue? _sleepLastQueue;

  /// [SleepTimerState.endsAt] of a timer for the end of a surah or juz. It
  /// stays put while the estimate only wavers, so the time shown is steady.
  DateTime? _sleepEstimate(SleepTimerState sleep) {
    final shown = sleep.endsAt;
    if (state.status == RecitationStatus.loading) return shown;
    final next = sleepEndFor(sleep.spec);
    return next != null &&
            shown != null &&
            next.difference(shown).abs() < const Duration(seconds: 20)
        ? shown
        : next;
  }

  /// Whether the recording after which the timer stops is [item].
  bool _sleepEndsAfter(RecitationItem item) =>
      _endsAfter(state.sleep?.spec, item);

  bool _endsAfter(SleepTimerSpec? spec, RecitationItem item) {
    final metadata = _metadata;
    if (!_endKind(spec) || metadata == null) return false;
    // The last Hafs ayah of the item: a unit of another count may hold more
    // than one.
    final through = _unitsOf(item.reciter).hafsItemsOf(item).last.ayahRef;
    final last = through.ayah >= metadata.surahs[item.surah - 1].ayahCount;
    if (spec!.kind == SleepTimerKind.endOfSurah) return last;
    final AyahRef? next = last
        ? (item.surah < metadata.surahs.length
              ? AyahRef(item.surah + 1, 1)
              : null)
        : AyahRef(item.surah, through.ayah + 1);
    return next == null || metadata.juzOf(next) != metadata.juzOf(through);
  }

  void _sleepTick() {
    final sleep = state.sleep;
    if (_disposed || sleep == null) {
      _sleepTicker?.cancel();
      return;
    }
    final SleepTimerState next;
    double volume;
    if (sleep.spec.kind == SleepTimerKind.minutes) {
      final now = ref.read(sleepClockProvider)();
      // A clock set back by hand must not make the timer longer.
      if (_sleepSeen case final seen? when now.isBefore(seen)) {
        _sleepDeadline = _sleepDeadline!.subtract(seen.difference(now));
      }
      _sleepSeen = now;
      final remaining = _sleepDeadline!.difference(now);
      if (remaining <= Duration.zero) {
        unawaited(_sleepFinish());
        return;
      }
      final fading = remaining <= sleepFadeDuration;
      volume = fading
          ? remaining.inMilliseconds / sleepFadeDuration.inMilliseconds
          : 1;
      next = SleepTimerState(
        spec: sleep.spec,
        remaining: remaining,
        endsAt: _sleepDeadline,
        fading: fading,
      );
    } else {
      final slot = _slots.isEmpty ? null : _slots[_slot];
      final last =
          slot != null &&
          !slot.basmala &&
          !slot.istiadha &&
          slot.round + 1 >= _each &&
          _sleepEndsAfter(state.queue.items[slot.item]);
      final length = state.duration;
      final left = last && length != null ? length - state.position : null;
      final fading = left != null && left <= sleepFadeDuration;
      volume = fading
          ? (left.inMilliseconds / sleepFadeDuration.inMilliseconds).clamp(
              0.0,
              1.0,
            )
          : 1;
      next = SleepTimerState(
        spec: sleep.spec,
        endsAt: _sleepEstimate(sleep),
        fading: fading,
        endsAfterItem: last,
      );
    }
    _setSleepVolume(volume);
    if (next != sleep) state = state.copyWith(sleep: next);
    _publishSleep();
  }

  void _setSleepVolume(double volume) {
    if ((volume - _sleepVolume).abs() < 0.005) return;
    _sleepVolume = volume;
    final engine = _engine;
    if (engine != null) {
      unawaited(
        engine.setVolume(volume).then<void>((_) {}, onError: (Object _) {}),
      );
    }
  }

  void _publishSleep() {
    final sleep = state.sleep;
    final labels = _labels;
    _handler?.showSleep(
      sleep == null || labels == null ? null : labels.sleep(sleep),
    );
  }

  /// The timer is over: pause (not stop), then put the volume back and forget
  /// the timer. [ended] when the last recording has played to its end.
  Future<void> _sleepFinish({bool ended = false}) async {
    final engine = _engine;
    _sleepTicker?.cancel();
    try {
      await engine?.pause();
    } on Object catch (e) {
      AppLogger.debug('Recitation: sleep pause failed (${e.runtimeType})');
    }
    if (_disposed || state.sleep == null) return;
    _sleepEnded = ended;
    _endSleep();
    _saveLastPlayed(force: true);
  }

  /// Forgets the timer and puts the volume back.
  void _endSleep() {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _sleepDeadline = null;
    _setSleepVolume(1);
    if (state.sleep != null) state = state.copyWith(clearSleep: true);
    _handler?.showSleep(null);
  }

  /// Sets the speed (0.5 to 2) and remembers it.
  @override
  Future<void> setSpeed(double speed) async {
    final clamped = speed.clamp(
      RecitationPrefs.minSpeed,
      RecitationPrefs.maxSpeed,
    );
    await _engine?.setSpeed(clamped);
    _speed = clamped;
    await ref
        .read(recitationPrefsProvider.notifier)
        .change((prefs) => prefs.copyWith(speed: clamped));
    _prefs = _prefs.copyWith(speed: clamped);
    _publishPlayback();
  }

  /// Plays each ayah [times] times (1 to 99), from now on: what is loaded
  /// ahead is loaded again with the new count.
  Future<void> setRepeat(int times) async {
    final repeat = times.clamp(
      RecitationPrefs.minRepeat,
      RecitationPrefs.maxRepeat,
    );
    _ownRepeatEach = null;
    _prefs = _prefs.copyWith(repeat: repeat);
    state = state.copyWith(repeatEach: repeat);
    await ref
        .read(recitationPrefsProvider.notifier)
        .change((prefs) => prefs.copyWith(repeat: repeat));
    await _rebuildAhead();
  }

  /// Plays the queue now playing [times] times over (1 once, 2 to 99, 0
  /// without end), from now on. It is the active queue's own choice, and the
  /// next queue starts at once; a playlist's is remembered for it. More than
  /// once, or without end, plays the queue again at its end instead of going on
  /// to the next surah. Does nothing when nothing is queued.
  Future<void> setQueueRepeat(int times) async {
    if (state.queue.isEmpty) return;
    final repeat = _queueRepeat(times);
    state = state.copyWith(repeatQueue: repeat);
    if (state.queue.playlistId case final id? when _isKept(id)) {
      unawaited(
        ref.read(playlistMemoriesProvider.notifier).setRepeat(id, repeat),
      );
    }
    await _rebuildAhead();
  }

  /// Turns the shuffle of the playlist [playlistId] on or off, and keeps the
  /// choice for it. While it plays, what is being heard goes on and only what
  /// comes around it is put in the new order (D-296).
  Future<void> setPlaylistShuffle(
    String playlistId, {
    required bool shuffle,
  }) async {
    await ref
        .read(playlistMemoriesProvider.notifier)
        .setShuffle(playlistId, shuffle: shuffle);
    final playlist = await _playlistById(playlistId);
    if (_disposed || playlist == null) return;
    await _reorder(playlist, shuffle: shuffle);
  }

  Future<bool> _isShuffled(String playlistId) async =>
      (await ref.read(playlistMemoriesProvider.notifier).of(playlistId))
          .shuffle;

  /// Puts the queue of [playlist], when that is what is queued, in its written
  /// order, or with [shuffle] the passage being heard first and the others at
  /// random after it.
  Future<void> _reorder(Playlist playlist, {required bool shuffle}) async {
    final queue = state.queue;
    final current = state.item;
    if (current == null || queue.playlistId != playlist.id) return;
    final passages = <String?, List<RecitationItem>>{};
    for (final item in queue.items) {
      (passages[item.entryId] ??= <RecitationItem>[]).add(item);
    }
    // As the list is written; one taken away meanwhile is heard last.
    final written = <String?>[
      for (final entry in playlist.entries)
        if (passages.containsKey(entry.id)) entry.id,
    ];
    written.addAll([
      for (final id in passages.keys)
        if (!written.contains(id)) id,
    ]);
    var order = written;
    if (shuffle) {
      final others = [
        for (final id in written)
          if (id != current.entryId) id,
      ]..shuffle(ref.read(playlistShuffleRandomProvider));
      order = <String?>[current.entryId, ...others];
      if (others.length > 1 && listEquals(order, written)) {
        order = <String?>[current.entryId, ...others.skip(1), others.first];
      }
    }
    final items = <RecitationItem>[for (final id in order) ...passages[id]!];
    if (listEquals(items, queue.items)) return;
    final index = items.indexOf(current);
    state = state.copyWith(queue: queue.withItems(items), index: index);
    // Every place the engine holds names its item by position, those ahead
    // too: it may step into one before they are loaded again.
    for (var i = 0; i < _slots.length; i++) {
      final held = queue.items[_slots[i].item];
      _slots[i] = _slots[i].movedTo(items.indexOf(held));
    }
    _rebuildTimeline();
    unawaited(_probeSaved());
    unawaited(_keepSeparators());
    // Still loading: it is loaded again, at its new place.
    if (_busy) {
      await _startAt(
        _first(index, 0, _lastLap),
        ++_generation,
        seek: _pendingSeek,
        clamp: _pendingClamp,
        onBar: _pendingOnBar,
        autoplay: !_paused,
      );
      return;
    }
    await _rebuildAhead();
    _publishItem();
  }

  /// Runs the changes to the engine's playlist one after the other, so a
  /// load of the next place and a reload of what is ahead never interleave.
  Future<void> _serial(Future<void> Function() change) {
    final run = _mutation.then((_) => change());
    _mutation = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }

  Future<void> _mutation = Future<void>.value();

  /// Drops what the engine has loaded after the current place and loads it
  /// again, so a changed repeat shows at once and not from the next place.
  /// While a recording is being loaded it does nothing: the load fills the
  /// places ahead with the repeat as it is by then.
  Future<void> _rebuildAhead() async {
    final engine = _engine;
    if (engine == null || _slots.isEmpty || _busy) return;
    // Work started for the old playlist is dropped when it finishes.
    final epoch = ++_playlistEpoch;
    await _serial(() async {
      if (epoch != _playlistEpoch || _slots.length - 1 <= _slot) return;
      _slots.removeRange(_slot + 1, _slots.length);
      try {
        await engine.removeAfter(_slot);
      } on Object catch (e) {
        AppLogger.debug(
          'Recitation: could not reload ahead (${e.runtimeType})',
        );
      }
    });
    if (epoch == _playlistEpoch) unawaited(_fillAhead());
  }

  /// The queue as it would be in the voice of [reciter]; null with nothing
  /// queued. With it, the place each item of the queue has in it: a reciter
  /// whose recordings are one for each surah counts the ayahs of his own
  /// reading, so the queue may hold more or fewer items in his voice (see
  /// [VoiceUnits]).
  Future<({List<RecitationItem> items, List<int> indexOf})?> _revoiced(
    Reciter reciter,
  ) async {
    final playlistId = state.queue.playlistId;
    final playlist = playlistId == null
        ? null
        : await _playlistById(playlistId);
    final current = state.item;
    if (current == null) return null;
    final pinned = <String>{
      for (final entry in playlist?.entries ?? const <PlaylistEntry>[])
        if (entry.reciterId != null) entry.id,
    };
    bool changes(RecitationItem item) =>
        item.reciter != reciter &&
        (item.reciter == current.reciter || !pinned.contains(item.entryId));
    final items = state.queue.items;
    final fromUnits = items.any(
      (item) => changes(item) && item.reciter.isSurahRecording,
    );
    final toUnits = reciter.isSurahRecording;
    // What the Mushaf counts, to cut a Hafs recording where it divides.
    final ClipMap? mushaf = fromUnits && !toUnits
        ? await ref.read(clipMapProvider.future)
        : null;
    final VoiceUnits into = toUnits
        ? await ref.read(voiceUnitsProvider(reciter).future)
        : VoiceUnits.identity;
    final out = <RecitationItem>[];
    final indexOf = <int>[];
    var i = 0;
    while (i < items.length) {
      if (!changes(items[i])) {
        indexOf.add(out.length);
        out.add(items[i++]);
        continue;
      }
      // The items of one entry that change voice together.
      var j = i;
      while (j < items.length &&
          changes(items[j]) &&
          items[j].entryId == items[i].entryId) {
        j++;
      }
      final pieces = <RecitationItem>[];
      final pieceOf = <int>[];
      for (var k = i; k < j; k++) {
        pieceOf.add(pieces.length);
        var first = true;
        for (final piece in _unitsOf(items[k].reciter).hafsItemsOf(items[k])) {
          final said = piece.recitedBy(reciter);
          final part = mushaf != null && items[k].reciter.isSurahRecording
              ? said.only(_mushafHalf(mushaf, piece))
              : said;
          // Two parts the Mushaf does not tell apart are one ayah, once.
          if (!first && pieces.last == part) continue;
          // So are two halves with nowhere measured to cut their one file.
          if (pieces.isNotEmpty && _sameFile(pieces.last, part)) {
            pieces.last = pieces.last.only(null);
            if (first) pieceOf.last = pieces.length - 1;
            first = false;
            continue;
          }
          pieces.add(part);
          first = false;
        }
      }
      final run = into.divide(pieces);
      for (final at in pieceOf) {
        indexOf.add(out.length + run.indexOf[at]);
      }
      out.addAll(run.items);
      i = j;
    }
    return (items: out, indexOf: indexOf);
  }

  /// Whether [next] is the second half of [first]'s ayah in a voice that
  /// would play the same whole file for both.
  static bool _sameFile(RecitationItem first, RecitationItem next) =>
      first.half == AyahHalf.first &&
      next.half == AyahHalf.second &&
      first.ayahRef == next.ayahRef &&
      !next.reciter.isSurahRecording &&
      !ClipCuts.splits(next);

  /// Which part of its Hafs ayah the Mushaf's reading counts [piece] as.
  static AyahHalf? _mushafHalf(ClipMap mushaf, RecitationItem piece) {
    final ayah = mushaf.editionOf(piece.ayahRef, half: piece.half);
    return ayah == null ? null : mushaf.halfOf(ayah, piece.ayahRef);
  }

  /// What [changeReciter] to [reciter] would say anew, in that voice; empty
  /// with nothing queued or nothing to change.
  Future<List<RecitationItem>> itemsRevoicedBy(Reciter reciter) async {
    final revoiced = await _revoiced(reciter);
    if (revoiced == null) return const <RecitationItem>[];
    final before = state.queue.items.toSet();
    return <RecitationItem>[
      for (final item in revoiced.items)
        if (!before.contains(item)) item,
    ];
  }

  /// Remembers [reciter] for their reading and, when something is queued,
  /// puts the queue in their voice, at the same place in it. It is still the
  /// same queue: its name, playlist, repeats and sleep timer stay.
  ///
  /// A playlist entry with a reciter of its own keeps it, unless that is the
  /// voice being heard, which is the one the person asks to change.
  ///
  /// Playing or loading, it goes on playing; paused, it stays paused. A
  /// recording heard for more than a few seconds goes on from where it was,
  /// else it starts again. After an error it only changes the queue: the
  /// retry is the person's.
  Future<void> changeReciter(Reciter reciter) async {
    await ref.read(recitationPrefsProvider.future);
    await ref.read(recitationPrefsProvider.notifier).setReciter(reciter);
    final revoiced = await _revoiced(reciter);
    if (revoiced != null) {
      await _loadLengths(state.queue.withItems(revoiced.items));
    }
    final current = state.item;
    if (revoiced == null || current == null || revoiced.items.isEmpty) return;
    final items = revoiced.items;
    final queue = state.queue;
    if (listEquals(items, queue.items)) return;
    final rebuilt = queue.withItems(items);
    final index = revoiced.indexOf[state.index].clamp(0, items.length - 1);
    // A place in a recording is kept only between recordings counted alike:
    // from one count to another the same ayah is not the same stretch.
    final keepPlace =
        !current.reciter.isSurahRecording && !reciter.isSurahRecording;
    if (state.status == RecitationStatus.error) {
      state = state.copyWith(queue: rebuilt);
      _rebuildTimeline();
      return;
    }
    // Still starting: nothing is loaded to keep the place in.
    if (_engine == null || _labels == null) {
      await playQueue(
        rebuilt,
        startIndex: index,
        repeat: state.repeatQueue,
        repeatEach: _ownRepeatEach,
      );
      return;
    }
    _resolver.cancelPrefetch();
    _recovered.clear();
    state = state.copyWith(queue: rebuilt);
    _rebuildTimeline();
    unawaited(_probeSaved());
    // Only what comes later changed voice.
    if (items[index] == current) {
      await _rebuildAhead();
      return;
    }
    // After a sleep timer ran out at the end there is no place to keep.
    final position = _sleepEnded ? Duration.zero : state.position;
    final generation = ++_generation;
    final round = _slots.isEmpty ? 0 : _slots[_slot].round;
    await _startAt(_first(index, round), generation, autoplay: !_paused);
    if (_stale(generation) || state.item == null) return;
    if (keepPlace && position > _restartBeyond) {
      await _seekWithinItem(position);
    }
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
    _speed = prefs.speed;
    _prefs = prefs;
    _metadata = metadata;
    state = state.copyWith(repeatEach: _each);
    unawaited(_loadLetters());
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
  ///
  /// [seek] is a place to go to inside the item once the player knows its
  /// lengths; [clamp] keeps it inside the item if the item is shorter than
  /// thought, and [shown] is what the position reads meanwhile. Without
  /// [autoplay] it is only made ready: a paused recitation stays paused.
  Future<void> _startAt(
    _Slot slot,
    int generation, {
    Duration? seek,
    bool clamp = false,
    Duration? shown,
    bool onBar = false,
    bool autoplay = true,
  }) async {
    final engine = _engine!;
    _loading = generation;
    _loadPlays = autoplay;
    _sleepEnded = false;
    final epoch = ++_playlistEpoch;
    _dropPendingSeek();
    _pendingClamp = clamp;
    _pendingOnBar = onBar;
    _lastLap = slot.lap;
    _basmalaLength = null;
    _ayahLength = null;
    try {
      state = state.copyWith(
        index: slot.item,
        basmalaPlaying: slot.basmala,
        istiadhaPlaying: slot.istiadha,
        status: RecitationStatus.loading,
        clearError: true,
        position: shown ?? Duration.zero,
        clearDuration: true,
        timeline: _timelineAt(slot.item),
      );
      final _Slot place;
      final RecitationSource source;
      try {
        (place, source) = await _load(slot);
      } on Object catch (e, s) {
        if (!_stale(generation)) {
          await _recover(slot, generation, e, s, autoplay: autoplay);
        }
        return;
      }
      if (_stale(generation)) return;
      if (place != slot) {
        state = state.copyWith(
          basmalaPlaying: place.basmala,
          istiadhaPlaying: place.istiadha,
        );
      }
      _slots = <_Slot>[place];
      _slot = 0;
      // A play asked while this was loading is not taken back.
      if (autoplay) _engineWantsToPlay = true;
      try {
        await engine.setSource(source);
      } on RecitationLoadSuperseded {
        return;
      } on Object catch (e, s) {
        AppLogger.debug('Recitation: could not load (${e.runtimeType})');
        if (_stale(generation)) return;
        _slots = <_Slot>[];
        await _recover(slot, generation, e, s, autoplay: autoplay);
        return;
      }
      if (_stale(generation)) return;
      _publishItem();
      if (seek != null) {
        _pendingSeek = seek;
        _pendingSeekGeneration = generation;
        // A place that cannot be reached (a stream that never says how long
        // it is) must not freeze the position for ever.
        _pendingTimer = Timer(pendingSeekTimeout, () {
          if (_pendingSeekGeneration == generation) _dropPendingSeek();
        });
      }
      // play() ends when the sound does, so it is not awaited; its failure is
      // handled like a load failure.
      if (autoplay) {
        unawaited(
          engine.play().then<void>(
            (_) {},
            onError: (Object e, StackTrace s) {
              if (!_stale(generation) && epoch == _playlistEpoch) {
                unawaited(_recover(slot, generation, e, s, autoplay: true));
              }
            },
          ),
        );
      }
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
    // The isti'adha is said once, then what it opens.
    if (slot.istiadha) return _first(slot.item, 0, slot.lap);
    // The basmala is repeated on its own, then its ayah is.
    if (slot.round + 1 < _each) {
      return _Slot(
        slot.item,
        slot.round + 1,
        basmala: slot.basmala,
        lap: slot.lap,
      );
    }
    if (slot.basmala) return _Slot(slot.item, 0, lap: slot.lap);
    // A sleep timer for the end of the surah or juz stops here: no next
    // surah, no other lap.
    if (_sleepEndsAfter(state.queue.items[slot.item])) return null;
    if (slot.item + 1 < state.queue.length) {
      return _entering(slot.item, _first(slot.item + 1, 0, slot.lap));
    }
    // The end of the queue: play it again if asked, else go on.
    final times = state.repeatQueue;
    if (times == RecitationState.repeatForever || slot.lap + 1 < times) {
      return _entering(slot.item, _first(0, 0, slot.lap + 1));
    }
    return _extendQueue() ? _first(slot.item + 1, 0, slot.lap) : null;
  }

  /// [next], or the isti'adha before it when its item does not follow the item
  /// [from] that was heard (D-295). A queue that is one unbroken passage is
  /// only repeating it when it starts over, and nothing is said then.
  _Slot _entering(int from, _Slot next) {
    final metadata = _metadata;
    final queue = state.queue;
    if (metadata == null || queue.lesson || next.item == from) return next;
    int ayahCount(int surah) => metadata.surahs[surah - 1].ayahCount;
    final items = queue.items;
    if (!isBreak(items[from], items[next.item], ayahCount, unitsOf: _unitsOf)) {
      return next;
    }
    if (next.item < from && !hasBreak(items, ayahCount, unitsOf: _unitsOf)) {
      return next;
    }
    return _Slot(next.item, 0, istiadha: true, lap: next.lap);
  }

  /// The place to load for [slot] and what it plays. An isti'adha that cannot
  /// be written at all is left out.
  Future<(_Slot, RecitationSource)> _load(_Slot slot) async {
    var place = slot;
    if (place.istiadha) {
      final path = await ref
          .read(istiadhaStoreProvider)
          .fileFor(state.queue.items[place.item].reciter);
      if (path != null) return (place, FileRecitationSource(path));
      place = _first(place.item, 0, place.lap);
    }
    final source = await _resolver.resolve(
      state.queue.items[place.item],
      basmala: place.basmala,
      following: _following(place),
    );
    return (place, source);
  }

  /// What is heard right after [slot] in the queue as it is, each once: nothing
  /// when each ayah is repeated, as the one after it is then itself.
  Iterable<RecitationItem> _following(_Slot slot) => _each > 1
      ? const <RecitationItem>[]
      : state.queue.items.skip(slot.basmala ? slot.item : slot.item + 1);

  /// Whether nothing of the queue as it is comes after [slot].
  bool _endsQueue(_Slot slot) =>
      !slot.basmala &&
      !slot.istiadha &&
      slot.round + 1 >= _each &&
      slot.item + 1 >= state.queue.length;

  /// Adds the next surah to a queue that goes on; false when it does not.
  /// A queue to be played more than once, or without end, plays itself again
  /// instead.
  bool _extendQueue() {
    final queue = state.queue;
    final metadata = _metadata;
    if (metadata == null ||
        state.repeatQueue != RecitationState.defaultRepeatQueue ||
        !queue.continuesToNextSurah ||
        !_prefs.autoNextSurah ||
        queue.isEmpty) {
      return false;
    }
    final last = queue.items.last;
    if (last.surah >= metadata.surahs.length) return false;
    state = state.copyWith(
      queue: queue.extendedWith(
        _divide(
          RecitationQueue.surahItems(
            last.reciter,
            last.surah + 1,
            (s) => metadata.surahs[s - 1].ayahCount,
          ),
        ).items,
      ),
    );
    _rebuildTimeline();
    unawaited(_probeSaved());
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

  /// How many places are loaded after the current one. The player buffers
  /// the next recording while this one plays; with more than one in hand a
  /// very short ayah does not leave the one after it too late (D-229).
  static const int loadedAhead = 3;

  /// Appends the places after the last loaded one until [loadedAhead] are
  /// ahead, unless the playlist was replaced meanwhile. A slot is recorded
  /// before its append, because the engine may report it as playing as soon
  /// as it is added.
  Future<void> _fillAhead() async {
    final engine = _engine;
    final epoch = _playlistEpoch;
    final slots = _slots;
    if (engine == null || slots.isEmpty || _fillingEpoch == epoch) return;
    bool wanted() =>
        epoch == _playlistEpoch && slots.length - 1 - _slot < loadedAhead;
    _fillingEpoch = epoch;
    try {
      while (wanted()) {
        // Going past the queue's end (a next surah, another lap) waits until
        // nothing is ahead, so a queue grows only when playback is there.
        if (slots.length - 1 > _slot && _endsQueue(slots.last)) return;
        final after = _after(slots.last);
        if (after == null) return;
        final (next, source) = await _load(after);
        // The append and the reload of what is ahead take turns; the check
        // is made when it is this one's turn.
        await _serial(() async {
          if (!wanted()) return;
          slots.add(next);
          try {
            await engine.append(source);
          } on Object {
            if (epoch == _playlistEpoch && slots.last == next) {
              slots.removeLast();
            }
            rethrow;
          }
          _applyPendingSeek();
          // The playlist was replaced or reloaded while this was appended:
          // the place is not wanted. If no load is under way (which would
          // replace everything anyway) it is taken out again.
          if (epoch != _playlistEpoch && !_busy && _slots.length - 1 <= _slot) {
            await engine.removeAfter(_slot);
          }
        });
      }
    } on Object catch (e) {
      AppLogger.debug('Recitation: next not loaded (${e.runtimeType})');
      // A place waiting for the next one can never be reached.
      if (epoch == _playlistEpoch && slots.length - 1 <= _slot) {
        _dropPendingSeek();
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
    if (state.basmalaPlaying != slot.basmala ||
        state.istiadhaPlaying != slot.istiadha) {
      state = state.copyWith(
        basmalaPlaying: slot.basmala,
        istiadhaPlaying: slot.istiadha,
      );
    }
    if (before != null && before.goesOnTo(slot)) {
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
      basmalaPlaying: slot.basmala,
      istiadhaPlaying: slot.istiadha,
      position: Duration.zero,
      clearDuration: true,
      basmalaLength: _basmalaLength,
      clearError: true,
      timeline: _timelineAt(slot.item),
    );
    // A repeated ayah of an item with a basmala starts after it on the bar.
    state = state.copyWith(position: _inItem(Duration.zero));
    _publishItem();
    _afterSlotChanged();
  }

  /// The place in the item of the engine's position [engine] in the current
  /// recording: after the basmala, the basmala's length is added.
  Duration _inItem(Duration engine) {
    final item = state.item;
    if (item == null || _slots.isEmpty) return engine;
    if (_slots[_slot].istiadha) return Duration.zero;
    if (!item.hasBasmala) return engine;
    return _slots[_slot].basmala
        ? engine
        : engine + (_basmalaLength ?? Duration.zero);
  }

  void _onPosition(Duration engine) {
    // While a place is being gone to, the bar reads that place, not what the
    // player still says.
    if (_disposed || state.item == null || _busy || _pendingSeek != null) {
      return;
    }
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
    // The isti'adha's length is no part of the item's.
    if (_slots.isNotEmpty && _slots[_slot].istiadha) return;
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
    if (duration != null && _slots.isNotEmpty) {
      final slot = _slots[_slot];
      _lengths.measured(
        state.queue.items[slot.item],
        basmala: slot.basmala,
        length: duration,
      );
      // A basmala alone says little; its ayah's length follows.
      _adoptLength(slot.item);
    }
    if (_pendingNearEndCheck && !_slots[_slot].basmala && length != null) {
      _pendingNearEndCheck = false;
      final top = length - const Duration(milliseconds: 200);
      if (_pendingClamp) {
        if (state.position > top) unawaited(_seekWithinItem(top));
      } else if (state.position > length - const Duration(seconds: 1)) {
        unawaited(_seekWithinItem(Duration.zero));
      }
    }
    if (length != state.duration ||
        (item.hasBasmala && _basmalaLength != state.basmalaLength)) {
      state = state.copyWith(
        duration: length,
        clearDuration: length == null,
        basmalaLength: _basmalaLength,
      );
    }
    _rebuildTimeline();
    _publishItem();
    _applyPendingSeek();
  }

  /// Does the place a resume or a seek in the queue asked for, when the
  /// player knows what it needs. It does nothing for a request that has been
  /// replaced. After a resume, a place within a second of the end of the item
  /// is dropped for the start; after a seek, it is kept inside the item.
  void _applyPendingSeek() {
    var target = _pendingSeek;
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
    const keepInside = Duration(milliseconds: 200);
    final slot = _slots[_slot];
    // Asked for while the isti'adha is said: tried again once it is over.
    if (slot.istiadha) return;
    if (!item.hasBasmala) {
      final length = state.duration;
      if (length == null) return;
      _pendingSeek = null;
      target = _timeOfPending(slot.item, target, length);
      if (_pendingClamp) {
        final top = length - keepInside;
        final inside = top < Duration.zero ? Duration.zero : top;
        unawaited(_seekWithinItem(target > inside ? inside : target));
      } else if (target < length - nearEnd) {
        unawaited(_seekWithinItem(target));
      } else {
        state = state.copyWith(position: Duration.zero);
      }
      return;
    }
    final basmala = _basmalaLength;
    if (basmala == null) return;
    final ayah = _lengths.exact(item);
    target = _timeOfPending(
      slot.item,
      target,
      state.duration ?? (ayah == null ? null : basmala + ayah),
    );
    if (target < basmala) {
      _pendingSeek = null;
      unawaited(_seekWithinItem(target));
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

  /// [target] as a time in the item [index], which is [length] long: a place
  /// asked for on the bar is stretched back to the recording.
  Duration _timeOfPending(int index, Duration target, Duration? length) {
    if (!_pendingOnBar || index >= state.timeline.length) return target;
    return state.timeline.timeAt(
      index,
      target,
      length: length,
      head: _basmalaLength,
    );
  }

  /// How far the thumb may move, as a share of the bar, for the current item
  /// to take its measured length.
  static const double _unseenMove = 0.005;

  /// Gives item [index], whose length the player has just said, that length on
  /// the bar when the thumb would not visibly move (at the queue's start, or in
  /// a long queue, so its total tightens as it is heard), or would move less
  /// than by stretching the time already played over the old one (a length said
  /// late). Else the item keeps its place and the time is stretched (D-229).
  void _adoptLength(int index) {
    final timeline = state.timeline;
    // A place still waited for is one on the bar as it is now.
    if (_pendingSeek != null ||
        index != state.index ||
        index >= timeline.length) {
      return;
    }
    final item = state.queue.items[index];
    final best = _lengths.lengthOf(item);
    // The bar is that of the section the item is in.
    final whole = state.sectionDuration ?? timeline.total;
    if (best == null || whole <= Duration.zero) return;
    final slot = timeline.lengthOf(index);
    final total = whole - slot + best.length;
    if (total <= Duration.zero) return;
    final at = timeline.offsetOf(index) - state.sectionStart;
    final within = state.position < best.length ? state.position : best.length;
    double share(Duration place, Duration of) =>
        place.inMicroseconds / of.inMicroseconds;
    // Where the thumb was: the length just said was not yet laid over it.
    final was = share(at + (within < slot ? within : slot), whole);
    final adopted = (share(at + within, total) - was).abs();
    final kept = timeline.onBar(
      index,
      state.position,
      length: best.length,
      head: _basmalaLength,
    );
    final stretched = (share(at + kept, whole) - was).abs();
    final late = state.duration == null;
    if (adopted <= _unseenMove || (late && adopted < stretched)) {
      _held.replace(item, best);
    }
  }

  /// Lays the queue out again when what is known about it changed.
  void _rebuildTimeline() {
    if (_disposed) return;
    final timeline = _timelineAt(state.index);
    if (timeline != state.timeline) state = state.copyWith(timeline: timeline);
  }

  /// The queue laid out in time from what is known about the recordings, with
  /// the item at [index] playing. Empty while nothing is known; an item with no
  /// estimate takes the average of the others.
  ///
  /// A queue that goes on loads the next surah while the last ayah of this one
  /// still plays: that surah joins the layout only when playback gets there, so
  /// the bar does not jump back before.
  QueueTimeline _timelineAt(int index) {
    final queue = state.queue;
    var count = queue.length;
    if (queue.continuesToNextSurah && index >= 0 && index < count) {
      _reachedSurah = max(_reachedSurah, queue.items[index].surah);
      while (count > 0 && queue.items[count - 1].surah > _reachedSurah) {
        count--;
      }
    }
    final lengths = <Duration?>[];
    final heads = <Duration>[];
    var estimated = false;
    var known = Duration.zero;
    var knownCount = 0;
    for (final item in queue.items.take(count)) {
      final length = _laidLength(item);
      lengths.add(length?.length);
      heads.add(length?.head ?? Duration.zero);
      if (length == null) continue;
      estimated = estimated || length.estimated;
      known += length.length;
      knownCount++;
    }
    if (knownCount == 0) return QueueTimeline.empty;
    final average = known ~/ knownCount;
    return QueueTimeline(
      [for (final length in lengths) length ?? average],
      heads: heads,
      estimated: estimated || knownCount < count,
    );
  }

  /// The length [item] is laid out with: the first one known, kept still while
  /// recordings are measured ([HeldLengths]).
  ItemLength? _laidLength(RecitationItem item) {
    final best = _lengths.lengthOf(item);
    return best == null ? null : _held.of(item, best);
  }

  /// Gets the letters of each ayah, once, to estimate lengths with.
  Future<void> _loadLetters() async {
    try {
      final lettersOf = await ref.read(recitationLettersProvider.future);
      if (_disposed) return;
      _lengths
        ..lettersOf = lettersOf
        ..textReady();
      // What was laid out without the text is laid out again, once.
      _held.clear();
      _rebuildTimeline();
    } on Object catch (e) {
      AppLogger.debug(
        'Recitation: no text to estimate with (${e.runtimeType})',
      );
    }
  }

  /// Takes the length of [item], an ayah of a surah recording, from where its
  /// ayah ends; the last one ends with the recording, whose length ships with
  /// the app.
  Future<void> _planLength(RecitationItem item) async {
    if (_lengths.known(item) != null) return;
    try {
      final clip = await ref.read(surahClipOfProvider)(item);
      if (clip != null && item.hasBasmala) {
        _lengths.planned(item, clip.start, basmala: true);
      }
      final end =
          clip?.end ?? _lengths.tableOf(item.reciterId)?.surah(item.surah);
      if (clip == null || end == null) return;
      _lengths.planned(item, end - clip.start);
    } on Object {
      // The length is then estimated.
    }
  }

  /// Gets what the app knows of the lengths of [queue] before they are heard.
  /// Awaited before a queue is shown, so it is laid out once. A length that
  /// cannot be read is estimated.
  Future<void> _loadLengths(RecitationQueue queue) async {
    for (final reciter in {for (final item in queue.items) item.reciter}) {
      try {
        final table = await ref.read(durationTableProvider(reciter).future);
        if (_disposed) return;
        if (table != null) _lengths.addTable(reciter.id, table);
      } on Object catch (e, s) {
        AppLogger.recovered(e, s, 'Recitation lengths could not be read');
      }
    }
    for (final item in queue.items) {
      if (_disposed) return;
      if (item.reciter.isSurahRecording) await _planLength(item);
    }
  }

  /// Gets the lengths of the queue in the background: the app's own (of a
  /// surah added to it), then the saved recordings' by their size.
  Future<void> _probeSaved() async {
    final queue = state.queue;
    if (queue.isEmpty || identical(_probedQueue, queue)) return;
    _probedQueue = queue;
    await _loadLengths(queue);
    if (_disposed || !identical(state.queue, queue)) return;
    _rebuildTimeline();
    var changed = 0;
    for (final item in queue.items) {
      if (item.reciter.isSurahRecording) continue;
      for (final basmala in <bool>[if (item.hasBasmala) true, false]) {
        if (_disposed || !identical(state.queue, queue)) return;
        if (_lengths.exact(item, basmala: basmala) != null) continue;
        try {
          final file = await _resolver.savedFile(item, basmala: basmala);
          if (file == null) continue;
          _lengths.fromBytes(
            item,
            basmala: basmala,
            bytes: await file.length(),
          );
          changed++;
        } on Object {
          // A file that cannot be measured is simply estimated.
        }
      }
      if (changed >= 40) {
        changed = 0;
        _rebuildTimeline();
        await Future<void>.delayed(Duration.zero);
      }
    }
    if (changed > 0 && !_disposed && identical(state.queue, queue)) {
      _rebuildTimeline();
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
    if (_sleepEndsAfter(state.queue.items[_slots.last.item])) {
      await _sleepFinish(ended: true);
      return;
    }
    // Ended: what is kept is the last recording, from its start.
    final lessonOf = state.queue.lesson ? state.queue.items.last.surah : null;
    final playlistId = state.queue.playlistId;
    state = state.copyWith(position: Duration.zero);
    await stop();
    if (playlistId != null) {
      // Heard to its end: it starts over the next time.
      await ref
          .read(playlistMemoriesProvider.notifier)
          .setPlace(playlistId, null);
      if (_disposed) return;
    }
    if (lessonOf != null) ref.read(lessonEndProvider.notifier).ended(lessonOf);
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
          autoplay: _engineWantsToPlay,
        ),
      );
      return;
    }
    final at = error.index;
    final index = at != null && at >= 0 && at < _slots.length
        ? at
        : _slot.clamp(0, _slots.length - 1);
    final failed = _slots[index];
    if (failed.istiadha) {
      // A separator that will not play is passed over, not made up for.
      if (index != _slot) return;
      unawaited(
        _startAt(
          _first(failed.item, 0, failed.lap),
          ++_generation,
          autoplay: _engineWantsToPlay,
        ),
      );
      return;
    }
    if (index != _slot) {
      // A clip loaded for later failed: save it now, so it plays from the
      // phone when its turn comes.
      unawaited(_saveAhead(failed));
      return;
    }
    unawaited(
      _recover(
        failed,
        _generation,
        error.cause,
        StackTrace.current,
        autoplay: _engineWantsToPlay,
      ),
    );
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
    StackTrace stack, {
    required bool autoplay,
  }) async {
    final engine = _engine;
    if (engine == null || _stale(generation)) return;
    if (failed.istiadha) {
      // Never made up for as the ayah would be: the passage is heard.
      final opening = _first(failed.item, 0, failed.lap);
      await _startAt(opening, generation, autoplay: autoplay);
      return;
    }
    _loading = generation;
    try {
      final item = state.queue.items[failed.item];
      var kind = RecitationErrorKind.other;
      if (_recovered.add((item, failed.basmala))) {
        try {
          final other = await _resolver.recover(item, basmala: failed.basmala);
          if (_stale(generation)) return;
          // Another source now: it has its own chance to be recovered.
          if (other) _recovered.remove((item, failed.basmala));
          _loading = null;
          await _startAt(failed, generation, autoplay: autoplay);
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
      } else if (await _resolver.standIn(item)) {
        // The recording answers and still does not play: the ayah's file.
        if (_stale(generation)) return;
        _recovered.remove((item, failed.basmala));
        _loading = null;
        await _startAt(failed, generation, autoplay: autoplay);
        return;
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
          // What was last heard is what came before the one that failed.
          final next = failed.item == 0
              ? _first(i)
              : _entering(failed.item - 1, _first(i));
          await _startAt(next, generation, autoplay: autoplay);
          return;
        }
      }
      _lastLap = _lap;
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
    _dropPendingSeek();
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
        state.queue.lesson ||
        state.status == RecitationStatus.idle ||
        state.status == RecitationStatus.error) {
      return;
    }
    final now = ref.read(lastPlayedClockProvider)();
    final last = _lastSaved;
    if (!force &&
        last != null &&
        now.difference(last).abs() < lastPlayedSaveEvery) {
      return;
    }
    // Kept as a place in the whole file, which is what a resume plays. A
    // resume plays an ayah of a surah recording as the same part of it, so
    // there it is the place in that part.
    final record = LastPlayed.ofQueue(
      _hafsQueue(state.queue),
      item,
      item.reciter.isSurahRecording
          ? state.position
          : state.position + (ClipCuts.of(item).start ?? Duration.zero),
    );
    if (record == null) return;
    _lastSaved = now;
    if (record.playlistId case final id? when _isKept(id)) {
      unawaited(
        ref.read(playlistMemoriesProvider.notifier).setPlace(id, record),
      );
    }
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

  /// [queue] as the Hafs ayahs it says, which is what a saved place and a
  /// playlist are made of; [queue] itself unless a reciter counts otherwise.
  RecitationQueue _hafsQueue(RecitationQueue queue) {
    if (!queue.items.any((item) => item.reciter.isSurahRecording)) return queue;
    return queue.withItems(<RecitationItem>[
      for (final item in queue.items)
        ..._unitsOf(item.reciter).hafsItemsOf(item),
    ]);
  }

  /// The surah being heard, laid out for the notification's bar; null while
  /// nothing is known about the lengths, or nothing is queued.
  SurahBar? _surahBar() {
    final item = state.item;
    final timeline = state.timeline;
    final index = state.index;
    if (item == null || index >= timeline.length) return null;
    final items = state.queue.items;
    bool same(int i) =>
        items[i].surah == item.surah && items[i].entryId == item.entryId;
    var first = index;
    while (first > 0 && same(first - 1)) {
      first--;
    }
    var last = index;
    while (last + 1 < timeline.length && same(last + 1)) {
      last++;
    }
    final queued =
        timeline.offsetOf(last) +
        timeline.lengthOf(last) -
        timeline.offsetOf(first);
    var before = Duration.zero;
    var estimated = timeline.estimated;
    // Listening to surahs may start in the middle of one.
    if (state.queue.continuesToNextSurah && items[first].ayah > 1) {
      final average = queued ~/ (last - first + 1);
      for (final earlier in RecitationQueue.surahItems(
        item.reciter,
        item.surah,
        (_) => items[first].ayah - 1,
      )) {
        final known = _laidLength(earlier);
        before += known?.length ?? average;
        estimated = estimated || (known?.estimated ?? true);
      }
    }
    return SurahBar(
      first: first,
      last: last,
      before: before,
      total: before + queued,
      estimated: estimated,
    );
  }

  /// The length published for [bar], still while it is an estimate.
  Duration _shownLength(SurahBar bar) {
    final items = state.queue.items;
    final first = items[bar.first];
    return _barLength.of(
      (
        first.reciterId,
        first.surah,
        first.entryId,
        state.queue.continuesToNextSurah ? 1 : first.ayah,
        items[bar.last].ayah,
      ),
      bar.total,
      estimated: bar.estimated,
    );
  }

  /// The length of the notification's bar and the place on it.
  ({Duration? length, Duration position}) _notificationBar() {
    final bar = _surahBar();
    if (bar == null) {
      return (length: state.queueDuration, position: state.queuePosition);
    }
    var at =
        bar.before + state.queuePosition - state.timeline.offsetOf(bar.first);
    if (at > bar.total) at = bar.total;
    final length = _shownLength(bar);
    return (
      length: length,
      position: SteadyLength.rescale(at, from: bar.total, to: length),
    );
  }

  void _publishItem() {
    if (state.item == null || _handler == null || _labels == null) return;
    _showItem(_notificationBar().length);
    _publishPlayback();
  }

  void _showItem(Duration? length) {
    final item = state.item;
    final handler = _handler;
    final labels = _labels;
    if (item == null || handler == null || labels == null) return;
    handler.showItem(
      item,
      labels: labels,
      queue: state.queue,
      juz: _metadata?.juzOf(item.ayahRef),
      duration: length,
    );
  }

  /// Tells the system what it draws. The play/pause button follows what the
  /// player wants (it is still "playing" while buffering); an error is its
  /// own processing state, not a pause.
  void _publishPlayback() {
    final handler = _handler;
    if (handler == null) return;
    final status = state.status;
    final bar = _notificationBar();
    final shown = handler.mediaItem.value;
    // The bar's length and the place on it must go together.
    if (shown != null && shown.duration != bar.length) _showItem(bar.length);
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
      position: bar.position,
      speed: _speed,
    );
  }
}
