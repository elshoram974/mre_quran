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
/// recording, else the reserved basmala key.
AudioFile audioFileOf(RecitationItem item, {bool basmala = false}) {
  var surah = item.surah;
  var ayah = item.ayah;
  if (basmala) {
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

  /// The same entry, [paused] or not.
  DownloadEntry withPaused(bool paused) => DownloadEntry(
    id: id,
    reciterId: reciterId,
    from: from,
    to: to,
    createdAt: createdAt,
    paused: paused,
  );

  /// The recordings it holds, said by [reciter].
  List<AudioFile> files(Reciter reciter, HafsAyahCount ayahCount) =>
      audioFilesOf(RecitationQueue.spanItems(reciter, from, to, ayahCount));

  @override
  bool operator ==(Object other) =>
      other is DownloadEntry &&
      other.id == id &&
      other.reciterId == reciterId &&
      other.from == from &&
      other.to == to &&
      other.createdAt == createdAt &&
      other.paused == paused;

  @override
  int get hashCode => Object.hash(id, reciterId, from, to, createdAt, paused);

  @override
  String toString() => 'DownloadEntry($id, $reciterId, $from-$to)';
}

/// Seconds per ayah when the text is not at hand to count letters.
const double _secondsPerAyah = 15;

/// Seconds of recitation per letter, the pace of a murattal.
const double _secondsPerLetter = 0.28;

/// About how many bytes [items] are in their reciters' bit rate.
int estimateBytes(
  Iterable<RecitationItem> items, {
  int? Function(AyahRef ayah)? lettersOf,
}) {
  var bytes = 0.0;
  for (final item in items) {
    final letters = lettersOf?.call(item.ayahRef);
    final seconds = letters == null || letters <= 0
        ? _secondsPerAyah
        : letters * _secondsPerLetter;
    bytes += seconds * item.reciter.kbps * 125;
  }
  return bytes.round();
}
