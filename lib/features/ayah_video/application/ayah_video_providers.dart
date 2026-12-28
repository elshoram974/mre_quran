import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/config/app_config.dart';
import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/application/tafsir_provider.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../recitation/application/recitation_providers.dart';
import '../../recitation/data/ayah_audio_fetcher.dart';
import '../../recitation/data/reciters_catalogue.dart';
import '../../recitation/domain/clip_map.dart';
import '../data/background_store.dart';
import '../data/made_videos_store.dart';
import '../data/preview_sound.dart';
import '../data/sound_files.dart';
import '../data/video_exporter.dart';
import '../data/word_timing_table.dart';
import '../domain/ayah_video.dart';
import '../domain/ayah_words.dart';
import '../domain/made_video.dart';
import '../domain/video_background.dart';
import '../domain/video_sound.dart';
import '../domain/video_timeline.dart';
import 'video_voice.dart';

/// Makes the films. Tests override it.
final videoExporterProvider = Provider<VideoExporter>(
  (ref) => PlatformVideoExporter(),
);

/// Whether this phone's app can make videos: false in one that was installed
/// before there were any, which a patch cannot teach it.
final videoSupportedProvider = FutureProvider<bool>(
  (ref) => ref.watch(videoExporterProvider).isSupported(),
);

/// A film of the person's own as it is at a moment, for its tile.
final filmFrameProvider = FutureProvider.autoDispose
    .family<Uint8List?, ({String path, int ms})>(
      (ref, at) => ref.watch(videoExporterProvider).filmFrame(at.path, at.ms),
    );

/// The sound of the preview. Tests override it.
final previewSoundProvider = Provider.autoDispose<PreviewSound>((ref) {
  final sound = PlayerPreviewSound();
  ref.onDispose(sound.dispose);
  return sound;
});

/// Where the sounds of nature are read from. Tests override it.
final soundFilesProvider = Provider<SoundFiles>((ref) => SoundFiles());

/// The path of a sound of nature.
final soundPathProvider = FutureProvider.autoDispose.family<String, VideoSound>(
  (ref, sound) => ref.watch(soundFilesProvider).pathOf(sound),
);

/// The files of a design's sounds of nature and how loud each is; null while
/// one is not ready.
final natureSoundsProvider = Provider.autoDispose
    .family<List<NatureSound>?, AyahVideoDesign>((ref, design) {
      final sounds = <NatureSound>[];
      for (final MapEntry(key: sound, value: gain) in VideoSound.gainsOf(
        design.sounds,
        film: design.filmSound,
      ).entries) {
        final path = ref.watch(soundPathProvider(sound)).value;
        if (path == null) return null;
        sounds.add((path: path, gain: gain));
      }
      return sounds;
    });

/// The films of the backgrounds on the phone. Tests override it.
final backgroundStoreProvider = Provider<BackgroundStore>(
  (ref) => BackgroundStore(),
);

/// Every background, in the order of the list.
final videoBackgroundsProvider = FutureProvider<List<VideoBackground>>((
  ref,
) async {
  final rows = jsonDecode(
    await rootBundle.loadString(AppAssets.videoBackgrounds, cache: false),
  );
  return [
    for (final row in rows as List<Object?>)
      ?VideoBackground.fromJson(row! as Map<String, Object?>),
  ];
});

/// The backgrounds that were downloaded, and the room they take.
typedef DownloadedBackgrounds = ({Set<String> ids, int bytes});

/// What is on the phone of the backgrounds.
final downloadedBackgroundsProvider =
    AsyncNotifierProvider<DownloadedBackgroundsNotifier, DownloadedBackgrounds>(
      DownloadedBackgroundsNotifier.new,
    );

/// Downloads backgrounds, deletes them, and tells which are here.
class DownloadedBackgroundsNotifier
    extends AsyncNotifier<DownloadedBackgrounds> {
  @override
  Future<DownloadedBackgrounds> build() async {
    final all = await ref.watch(videoBackgroundsProvider.future);
    final store = ref.watch(backgroundStoreProvider);
    return (
      ids: await store.downloadedIds(all),
      bytes: await store.downloadedBytes(all),
    );
  }

  /// Takes [background] off the phone.
  Future<void> delete(VideoBackground background) async {
    await ref.read(backgroundStoreProvider).delete(background);
    ref
      ..invalidate(backgroundFilmProvider(background.id))
      ..invalidateSelf();
  }

  /// Takes every one off the phone.
  Future<void> deleteAll() async {
    await ref.read(backgroundStoreProvider).deleteAll();
    ref
      ..invalidate(backgroundFilmProvider)
      ..invalidateSelf();
  }
}

/// How far the download of a background has come, 0 to 1; null while none is
/// running.
final backgroundProgressProvider =
    NotifierProvider.family<BackgroundProgress, double?, String>(
      BackgroundProgress.new,
    );

/// Holds one background's [backgroundProgressProvider].
class BackgroundProgress extends Notifier<double?> {
  /// Creates the progress of the background with id [id].
  BackgroundProgress(this.id);

  /// The background.
  final String id;

  @override
  double? build() => null;

  /// Sets how far it has come; null when it is over.
  void told(double? progress) => state = progress;
}

/// Where a background is kept, to play it from there while it downloads; null
/// when it is not downloading, so one on the phone never uses the network.
final backgroundAddressProvider = Provider.autoDispose.family<String?, String>((
  ref,
  id,
) {
  if (!ref.watch(backgroundProgressProvider(id).select((at) => at != null))) {
    return null;
  }
  final all = ref.watch(videoBackgroundsProvider).value ?? const [];
  final path = all.where((b) => b.id == id).firstOrNull?.path;
  return path == null ? null : '${AppConfig.mediaBase}$path';
});

/// The path of a background's film, downloaded when it is not on the phone.
/// Fails with a [BackgroundUnavailable].
final backgroundFilmProvider = FutureProvider.autoDispose
    .family<String, String>((ref, id) async {
      final store = ref.watch(backgroundStoreProvider);
      // It goes on when another is chosen meanwhile: it was asked for.
      final link = ref.keepAlive();
      final all = await ref.watch(videoBackgroundsProvider.future);
      final background = all.where((b) => b.id == id).firstOrNull;
      if (background == null) throw BackgroundUnavailable(id);
      final here = await store.saved(background);
      if (here != null) {
        link.close();
        return here.path;
      }
      final progress = ref.read(backgroundProgressProvider(id).notifier)
        ..told(0);
      try {
        final film = await store.get(background, onProgress: progress.told);
        ref.invalidate(downloadedBackgroundsProvider);
        return film.path;
      } finally {
        link.close();
        progress.told(null);
      }
    }, retry: (_, _) => null);

/// Turns the ayahs of a reading into the Hafs ones the recordings are
/// numbered by (as `clipMapProvider` does for the Mushaf that is open).
final videoClipMapProvider = FutureProvider.family<ClipMap, String>((
  ref,
  editionId,
) async {
  final edition = MushafEditions.byId(editionId)!;
  final map = await ref.watch(hafsMapProvider(edition).future);
  if (map.isEmpty) return ClipMap.identity;
  final texts = await ref.watch(editionTextsProvider(edition).future);
  return ClipMap(map, ayahCount: texts?.ayahCount);
});

/// The voice of a reciter for the ayahs of a reading.
final videoVoiceProvider = FutureProvider.autoDispose
    .family<VideoVoice, ({String editionId, String reciterId})>((
      ref,
      key,
    ) async {
      final reciter = RecitersCatalogue.byId(key.reciterId)!;
      final store = ref.watch(ayahAudioStoreProvider);
      final clipOf = ref.watch(surahClipOfProvider);
      final ayahItemOf = ref.watch(ayahItemOfProvider);
      final (map, units, lengths, timings) = await (
        ref.watch(videoClipMapProvider(key.editionId).future),
        ref.watch(voiceUnitsProvider(reciter).future),
        ref.watch(durationTableProvider(reciter).future),
        readWordTimings(reciter.id),
      ).wait;
      return VideoVoice(
        reciter: reciter,
        store: store,
        map: map,
        units: units,
        clipOf: clipOf,
        ayahItemOf: ayahItemOf,
        lengths: lengths,
        timings: timings,
        measure: PlayerPreviewSound.measure,
      );
    });

/// The words of an ayah as a video writes them.
final videoWordsProvider = FutureProvider.autoDispose
    .family<List<String>, ({String editionId, AyahRef ayah})>((ref, key) async {
      final texts = await ref.watch(
        editionTextsProvider(MushafEditions.byId(key.editionId)!).future,
      );
      return ayahWords(texts!.display(key.ayah), mark: texts.mark(key.ayah));
    });

/// One ayah recited by one reciter, on the phone and timed. Kept while a
/// video holds it, so adding an ayah fetches only that one.
final recitedAyahProvider = FutureProvider.autoDispose
    .family<RecitedAyah, ({String editionId, String reciterId, AyahRef ayah})>((
      ref,
      key,
    ) async {
      final token = AyahAudioToken();
      ref.onDispose(token.cancel);
      final (voice, words) = await (
        ref.watch(
          videoVoiceProvider((
            editionId: key.editionId,
            reciterId: key.reciterId,
          )).future,
        ),
        ref.watch(
          videoWordsProvider((editionId: key.editionId, ayah: key.ayah)).future,
        ),
      ).wait;
      final fetched = ref.read(videoFetchedProvider.notifier);
      return voice.recite(
        key.ayah,
        words,
        token: token,
        onProgress: (done) {
          if (ref.mounted) fetched.told(done);
        },
      );
    }, retry: (_, _) => null);

/// How far the recording now being got has come, 0 to 1: a whole surah's is
/// long on its way.
final videoFetchedProvider = NotifierProvider<VideoFetched, double>(
  VideoFetched.new,
);

/// Holds [videoFetchedProvider].
class VideoFetched extends Notifier<double> {
  @override
  double build() => 0;

  /// The recording is [done] of the way.
  void told(double done) {
    if (done != state) state = done;
  }
}

/// What a video can play so far: its words and voice from the first ayah, as
/// far as they are on the phone one after another, out of [of] ayahs.
typedef VideoSoFar = ({VideoTimeline? timeline, int got, int of});

/// What [VideoSpeech] can play so far: the preview starts with the first ayah
/// and takes the rest as they come. Whole once [VideoSoFar.got] is all of them.
final videoSoFarProvider = Provider.autoDispose.family<VideoSoFar, VideoSpeech>(
  (ref, speech) {
    final texts = ref
        .watch(editionTextsProvider(MushafEditions.byId(speech.editionId)!))
        .value;
    if (texts == null) return (timeline: null, got: 0, of: 0);
    final refs = AyahOrder.of(texts).refs(speech.range).toList();
    // Every one is asked for at once; those after a gap wait their turn.
    final all = [
      for (final ayah in refs)
        ref.watch(
          recitedAyahProvider((
            editionId: speech.editionId,
            reciterId: speech.reciterId,
            ayah: ayah,
          )),
        ),
    ];
    final got = <RecitedAyah>[
      for (final one in all.takeWhile((a) => a.hasValue && !a.isLoading))
        one.requireValue,
    ];
    return (
      timeline: got.isEmpty
          ? null
          : VideoTimeline.of(
              got,
              firstWord: speech.firstWord,
              lastWord: got.length == refs.length ? speech.lastWord : null,
            ),
      got: got.length,
      of: refs.length,
    );
  },
);

/// What a video says: its ayahs, voice and cut.
@immutable
class VideoSpeech {
  /// Creates the speech.
  const VideoSpeech({
    required this.editionId,
    required this.reciterId,
    required this.range,
    required this.firstWord,
    required this.lastWord,
  });

  /// The Mushaf whose reading it is.
  final String editionId;

  /// Who recites.
  final String reciterId;

  /// The ayahs.
  final AyahRange range;

  /// The word of the first ayah it starts from.
  final int firstWord;

  /// The word of the last ayah it stops after; null for its end.
  final int? lastWord;

  @override
  bool operator ==(Object other) =>
      other is VideoSpeech &&
      other.editionId == editionId &&
      other.reciterId == reciterId &&
      other.range == range &&
      other.firstWord == firstWord &&
      other.lastWord == lastWord;

  @override
  int get hashCode =>
      Object.hash(editionId, reciterId, range, firstWord, lastWord);
}

/// The ayahs of a video recited, one after another. Fails with the reason
/// the first that cannot be had gives.
final recitedAyahsProvider = FutureProvider.autoDispose
    .family<
      List<RecitedAyah>,
      ({String editionId, String reciterId, AyahRange range})
    >((ref, key) async {
      final texts = await ref.watch(
        editionTextsProvider(MushafEditions.byId(key.editionId)!).future,
      );
      // The person has gone on to other ayahs.
      if (!ref.mounted) return const [];
      return Future.wait([
        for (final ayah in AyahOrder.of(texts!).refs(key.range))
          ref.watch(
            recitedAyahProvider((
              editionId: key.editionId,
              reciterId: key.reciterId,
              ayah: ayah,
            )).future,
          ),
      ]);
    }, retry: (_, _) => null);

/// The words and the voice of a video on one clock.
final videoTimelineProvider = FutureProvider.autoDispose
    .family<VideoTimeline, VideoSpeech>((ref, speech) async {
      final ayahs = await ref.watch(
        recitedAyahsProvider((
          editionId: speech.editionId,
          reciterId: speech.reciterId,
          range: speech.range,
        )).future,
      );
      return VideoTimeline.of(
        ayahs,
        firstWord: speech.firstWord,
        lastWord: speech.lastWord,
      );
    }, retry: (_, _) => null);

/// Where the made videos are kept. Tests override it.
final madeVideosStoreProvider = Provider<MadeVideosStore>(
  (ref) => MadeVideosStore(),
);

/// The videos the person made, the newest first.
final madeVideosProvider =
    AsyncNotifierProvider<MadeVideosNotifier, List<MadeVideo>>(
      MadeVideosNotifier.new,
    );

/// Lists the made videos, marks and deletes them.
class MadeVideosNotifier extends AsyncNotifier<List<MadeVideo>> {
  @override
  Future<List<MadeVideo>> build() => ref.watch(madeVideosStoreProvider).all();

  /// Marks the video with id [id] as a favourite, or no longer.
  Future<void> setFavourite(String id, {required bool favourite}) async {
    await ref
        .read(madeVideosStoreProvider)
        .setFavourite(id, favourite: favourite);
    ref.invalidateSelf();
    await future;
  }

  /// Takes the video with id [id] off the phone.
  Future<void> delete(String id) async {
    await ref.read(madeVideosStoreProvider).delete(id);
    ref.invalidateSelf();
    await future;
  }

  /// Takes every one off the phone.
  Future<void> deleteAll() async {
    for (final video in await future) {
      await ref.read(madeVideosStoreProvider).delete(video.id);
    }
    ref.invalidateSelf();
    await future;
  }
}

/// Whether the ayah videos take any room on the phone: videos that were
/// made, or backgrounds that were downloaded.
final hasVideoStorageProvider = Provider.autoDispose<bool>(
  (ref) =>
      (ref.watch(madeVideosProvider).value?.isNotEmpty ?? false) ||
      (ref.watch(downloadedBackgroundsProvider).value?.bytes ?? 0) > 0,
);

/// The videos begun and not made, the newest first.
final videoDraftsProvider =
    AsyncNotifierProvider<VideoDrafts, List<VideoDraft>>(VideoDrafts.new);

/// Holds [videoDraftsProvider].
class VideoDrafts extends AsyncNotifier<List<VideoDraft>> {
  @override
  Future<List<VideoDraft>> build() =>
      ref.watch(madeVideosStoreProvider).drafts();

  // One write after another: a later design is never written over by an
  // earlier one still on its way.
  Future<void> _last = Future.value();

  Future<void> _then(Future<void> Function() next) =>
      _last = _last.then((_) => next(), onError: (_) => next());

  /// Keeps [design] as the draft [id], with its [still] when there is one.
  Future<void> keep(String id, AyahVideoDesign design, {Uint8List? still}) =>
      _then(() async {
        await ref
            .read(madeVideosStoreProvider)
            .saveDraft(id, design: design, still: still, at: DateTime.now());
        ref.invalidateSelf();
      });

  /// Takes the draft [id] off the phone.
  Future<void> delete(String id) => _then(() async {
    await ref.read(madeVideosStoreProvider).delete(id);
    ref.invalidateSelf();
  });
}
