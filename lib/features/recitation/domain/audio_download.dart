import 'package:meta/meta.dart';

import '../../quran_index/domain/quran_metadata.dart';
import 'ayah_clip.dart';
import 'recitation_item.dart';
import 'reciter.dart';

/// One recording as it is kept on the phone: [surah] 0 is the reciter's own
/// basmala.
typedef AudioFile = ({String reciterId, int surah, int ayah});

/// The key the recording of [item] (or with [basmala] the basmala that opens
/// it) is kept under: the basmala is Al-Fatiha 1 when the reciter uses that
/// recording, else the reserved basmala key. For a reciter whose recordings are
/// one for each surah it is the surah's whole recording, which every ayah of
/// the surah is played from, so one file holds them all (D-180).
AudioFile audioFileOf(RecitationItem item, {bool basmala = false}) {
  if (item.reciter.isSurahRecording) {
    return (
      reciterId: item.reciterId,
      surah: item.surah,
      ayah: AyahClip.surahRecordingAyah,
    );
  }
  return ayahFileOf(item, basmala: basmala);
}

/// The key of the file of [item]'s own ayah, or with [basmala] of its basmala,
/// for a reciter with a file for each ayah ([Reciter.hasAyahClips]).
AudioFile ayahFileOf(RecitationItem item, {bool basmala = false}) {
  var surah = item.surah;
  var ayah = item.ayah;
  if (basmala && !item.reciter.basmalaInFirstAyah) {
    final shared = item.reciter.basmalaFile == '001001.mp3';
    surah = shared ? 1 : AyahClip.basmalaSurah;
    ayah = shared ? 1 : AyahClip.basmalaAyah;
  }
  return (reciterId: item.reciterId, surah: surah, ayah: ayah);
}

/// Every recording [items] play, each once, in playing order.
List<AudioFile> audioFilesOf(Iterable<RecitationItem> items) => <AudioFile>{
  for (final item in items) ...[
    if (item.hasBasmala) audioFileOf(item, basmala: true),
    audioFileOf(item),
  ],
}.toList();

/// The files [items] play when each ayah is its own file, each once.
List<AudioFile> ayahFilesOf(Iterable<RecitationItem> items) => <AudioFile>{
  for (final item in items) ...[
    if (item.hasBasmala) ayahFileOf(item, basmala: true),
    ayahFileOf(item),
  ],
}.toList();

/// Whether everything [items] play is among [saved] (`(surah, ayah)` keys):
/// their recordings, or for a reciter who also has a file for each ayah, those
/// files (D-258).
bool allSaved(List<RecitationItem> items, Set<(int, int)> saved) {
  bool here(AudioFile f) => saved.contains((f.surah, f.ayah));
  return audioFilesOf(items).every(here) ||
      (items.every((i) => i.reciter.hasAyahClips) &&
          ayahFilesOf(items).every(here));
}

/// A run of ayahs, in Hafs numbering, both ends included.
typedef AyahSpan = ({AyahRef from, AyahRef to});

/// The unbroken runs of [items], in order.
List<AyahSpan> spansOf(
  Iterable<RecitationItem> items,
  HafsAyahCount ayahCount,
) {
  final spans = <AyahSpan>[];
  for (final item in items) {
    final at = item.ayahRef;
    final last = spans.isEmpty ? null : spans.last.to;
    final follows =
        last != null &&
        (at.surah == last.surah
            ? at.ayah == last.ayah + 1
            : at.surah == last.surah + 1 &&
                  at.ayah == 1 &&
                  last.ayah == ayahCount(last.surah));
    if (follows) {
      spans.last = (from: spans.last.from, to: at);
    } else {
      spans.add((from: at, to: at));
    }
  }
  return spans;
}

/// What the person asked to keep: a run of ayahs in one voice.
@immutable
class DownloadEntry {
  /// Creates an entry.
  const DownloadEntry({
    required this.id,
    required this.reciterId,
    required this.from,
    required this.to,
    required this.createdAt,
    this.paused = false,
    this.ayahClips = false,
  });

  /// Stable identity.
  final String id;

  /// Who recites.
  final String reciterId;

  /// First ayah (Hafs numbering).
  final AyahRef from;

  /// Last ayah, never before [from].
  final AyahRef to;

  /// When it was asked for.
  final DateTime createdAt;

  /// Whether the person stopped it, or part of it was deleted: it goes on only
  /// when they ask.
  final bool paused;

  /// Whether it holds the file of each ayah, for a reciter who also has one
  /// recording for each surah: asked before the reciter had them, or because
  /// their host failed (D-258).
  final bool ayahClips;

  /// The same entry, [paused] or not.
  DownloadEntry withPaused(bool paused) =>
      _copy(paused: paused, ayahClips: ayahClips);

  /// The same entry, fetched as a file for each ayah.
  DownloadEntry asAyahClips() => _copy(paused: paused, ayahClips: true);

  DownloadEntry _copy({required bool paused, required bool ayahClips}) =>
      DownloadEntry(
        id: id,
        reciterId: reciterId,
        from: from,
        to: to,
        createdAt: createdAt,
        paused: paused,
        ayahClips: ayahClips,
      );

  /// The recordings it holds, said by [reciter].
  List<AudioFile> files(Reciter reciter, HafsAyahCount ayahCount) {
    final items = RecitationQueue.spanItems(reciter, from, to, ayahCount);
    return ayahClips && reciter.hasAyahClips
        ? ayahFilesOf(items)
        : audioFilesOf(items);
  }

  @override
  bool operator ==(Object other) =>
      other is DownloadEntry &&
      other.id == id &&
      other.reciterId == reciterId &&
      other.from == from &&
      other.to == to &&
      other.createdAt == createdAt &&
      other.paused == paused &&
      other.ayahClips == ayahClips;

  @override
  int get hashCode =>
      Object.hash(id, reciterId, from, to, createdAt, paused, ayahClips);

  @override
  String toString() => 'DownloadEntry($id, $reciterId, $from-$to)';
}

/// Seconds per ayah when the text is not at hand to count letters.
const double _secondsPerAyah = 15;

/// Seconds of recitation per letter, the pace of a murattal.
const double _secondsPerLetter = 0.28;

/// About how many bytes [items] are in their reciters' bit rate.
///
/// A reciter whose recordings are one for each surah saves the whole recording
/// of each surah the items touch, once: [recordingLength] says how long it is
/// (null when not known, then the items' own lengths stand in).
int estimateBytes(
  Iterable<RecitationItem> items, {
  int? Function(AyahRef ayah)? lettersOf,
  Duration? Function(Reciter reciter, int surah)? recordingLength,
}) {
  var bytes = 0.0;
  final recordings = <(String, int)>{};
  for (final item in items) {
    if (item.reciter.isSurahRecording && recordingLength != null) {
      final length = recordingLength(item.reciter, item.surah);
      if (length != null) {
        if (recordings.add((item.reciterId, item.surah))) {
          bytes +=
              length.inMilliseconds /
              1000 *
              item.reciter.kbpsOf(item.surah) *
              125;
        }
        continue;
      }
    }
    final letters = lettersOf?.call(item.ayahRef);
    final seconds = letters == null || letters <= 0
        ? _secondsPerAyah
        : letters * _secondsPerLetter;
    bytes += seconds * item.reciter.kbpsOf(item.surah) * 125;
  }
  return bytes.round();
}
