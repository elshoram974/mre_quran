import '../../quran_index/domain/quran_metadata.dart';
import '../../recitation/application/recitation_engine.dart';
import '../../recitation/application/recitation_source_resolver.dart';
import '../../recitation/data/ayah_audio_fetcher.dart';
import '../../recitation/data/ayah_audio_store.dart';
import '../../recitation/data/ayah_clip_url.dart';
import '../../recitation/data/clip_cuts.dart';
import '../../recitation/data/duration_table.dart';
import '../../recitation/data/repaired_clips.dart';
import '../../recitation/domain/clip_map.dart';
import '../../recitation/domain/recitation_item.dart';
import '../../recitation/domain/reciter.dart';
import '../../recitation/domain/voice_units.dart';
import '../data/word_timing_table.dart';
import '../domain/video_timeline.dart';
import '../domain/word_times.dart';

/// Gets the recitation of ayahs onto the phone, cut just as the player cuts
/// it, and says when each word is heard.
class VideoVoice {
  /// Creates the voice of [reciter]. [map] is of the reading the ayahs are
  /// counted in, [units] of the reciter's own.
  VideoVoice({
    required this.reciter,
    required AyahAudioStore store,
    required this.map,
    required this.units,
    required Future<SurahClip?> Function(RecitationItem item) clipOf,
    required Future<RecitationItem?> Function(RecitationItem item) ayahItemOf,
    required this.lengths,
    required this.timings,
    required this.measure,
  }) : _store = store,
       _ayahItemOf = ayahItemOf,
       _resolver = RecitationSourceResolver(
         store,
         // Plays from what is on the phone, an ayah's own file included.
         online: () async => false,
         clipOf: clipOf,
         ayahItemOf: ayahItemOf,
       );

  /// Who recites.
  final Reciter reciter;

  /// The reading's ayahs in the count of the recordings.
  final ClipMap map;

  /// How the reciter's recordings divide the ayahs.
  final VoiceUnits units;

  /// The lengths of the recordings, where the app ships them.
  final DurationTable? lengths;

  /// When each word is said, where it is known.
  final WordTimingTable? timings;

  /// Measures the recording at a path, where [lengths] does not have it.
  final Future<Duration?> Function(String path) measure;

  final AyahAudioStore _store;
  final Future<RecitationItem?> Function(RecitationItem item) _ayahItemOf;
  final RecitationSourceResolver _resolver;

  /// [ayah], whose words are [words], on the phone and timed. Throws an
  /// [AyahAudioException] when its recording cannot be had.
  Future<RecitedAyah> recite(
    AyahRef ayah,
    List<String> words, {
    AyahAudioToken? token,
    void Function(double progress)? onProgress,
  }) async {
    final items = units.divide([
      for (final hafs in map.hafsOf(ayah))
        RecitationItem(
          reciter: reciter,
          surah: hafs.surah,
          ayah: hafs.ayah,
          half: map.halfOf(ayah, hafs),
        ),
    ]).items;
    final parts = <VoicePart>[];
    WordTimes? known;
    for (final item in items) {
      final said = await _save(item, token, onProgress);
      final source = await _resolver.resolve(item);
      if (source is! FileRecitationSource) {
        throw const AyahAudioException(AyahAudioFailure.storage);
      }
      final before = parts.length;
      parts.addAll(await _partsOf(said, source));
      if (items.length == 1 && parts.length > before) {
        known = _timesOf(said, source, words.length);
      }
    }
    final total = parts.fold(0, (sum, p) => sum + p.endMs - p.startMs);
    if (total <= 0) throw const AyahAudioException(AyahAudioFailure.notFound);
    return (
      ref: ayah,
      words: words,
      parts: parts,
      times: known != null && known.starts.last < total
          ? known
          : WordTimes.estimated(words, to: total),
    );
  }

  /// Sees that what [item] plays is on the phone, and returns the item whose
  /// file it is: the ayah's own where the surah's recording is not saved, so
  /// a video of an ayah does not fetch a whole surah.
  Future<RecitationItem> _save(
    RecitationItem item,
    AyahAudioToken? token,
    void Function(double progress)? onProgress,
  ) async {
    if (!reciter.isSurahRecording) {
      return _saveAyah(item, token, onProgress);
    }
    if (await _resolver.savedFile(item) != null) return item;
    final own = reciter.hasAyahClips ? await _ayahItemOf(item) : null;
    if (own != null) return _saveAyah(own, token, onProgress);
    final (surah, ayah) = RecitationSourceResolver.storeKey(item);
    await _store.save(
      reciter.id,
      surah,
      ayah,
      recitationItemUri(item),
      token: token,
      onProgress: onProgress,
    );
    return item;
  }

  Future<RecitationItem> _saveAyah(
    RecitationItem item,
    AyahAudioToken? token,
    void Function(double progress)? onProgress,
  ) async {
    // The first sound of its words may be at the end of the file before it.
    for (final ayah in [?ClipCuts.lead(item)?.ayah, item.ayah]) {
      if (await _store.fileOf(reciter.id, item.surah, ayah) != null) continue;
      await _store.save(
        reciter.id,
        item.surah,
        ayah,
        ayahItemUri(
          RecitationItem(reciter: reciter, surah: item.surah, ayah: ayah),
        ),
        token: token,
        onProgress: onProgress,
      );
    }
    return item;
  }

  Future<List<VoicePart>> _partsOf(
    RecitationItem item,
    FileRecitationSource source,
  ) async {
    final parts = <VoicePart>[];
    if (source.lead case RecitationLead(
      source: FileRecitationSource(:final path, :final start),
      :final length,
    )) {
      final from = start?.inMilliseconds ?? 0;
      parts.add((
        path: path,
        startMs: from,
        endMs: from + length.inMilliseconds,
      ));
    }
    var at = source.start?.inMilliseconds ?? 0;
    final end =
        (source.end ?? await _lengthOf(item, source.path))?.inMilliseconds;
    if (end == null) throw const AyahAudioException(AyahAudioFailure.integrity);
    for (final skip in source.skips) {
      parts.add((
        path: source.path,
        startMs: at,
        endMs: skip.from.inMilliseconds,
      ));
      at = skip.to.inMilliseconds;
    }
    parts.add((path: source.path, startMs: at, endMs: end));
    return [
      for (final part in parts)
        if (part.endMs > part.startMs) part,
    ];
  }

  Future<Duration?> _lengthOf(RecitationItem item, String path) async {
    final table = item.reciter.isSurahRecording && !_isAyahFile(path)
        ? lengths?.surah(item.surah)
        : RepairedClips.has(reciter, item.clip)
        ? null
        : lengths?.ayah(item.surah, item.ayah);
    return table ?? await measure(path);
  }

  static final RegExp _surahFile = RegExp(r'\D\d{3}000\.mp3$');

  static bool _isAyahFile(String path) => !_surahFile.hasMatch(path);

  /// The measured times of [item]'s words on the clock of what is heard of
  /// it, or null where they are not of the file that is heard.
  WordTimes? _timesOf(
    RecitationItem item,
    FileRecitationSource source,
    int words,
  ) {
    if (item.half != null ||
        source.skips.isNotEmpty ||
        reciter.isSurahRecording && !_isAyahFile(source.path) ||
        RepairedClips.has(reciter, item.clip)) {
      return null;
    }
    final times = timings?.ayah(item.surah, item.ayah);
    if (times == null || times.starts.length != words) return null;
    final by =
        (source.lead?.length ?? Duration.zero) -
        (source.start ?? Duration.zero);
    final heard = times.shifted(by.inMilliseconds);
    return heard.starts.length > 1 && heard.starts[1] <= 0 ? null : heard;
  }
}
