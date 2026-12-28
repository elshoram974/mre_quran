import '../../quran_index/domain/quran_metadata.dart';
import '../data/clip_cuts.dart';
import '../data/duration_table.dart';
import '../domain/audio_download.dart';
import '../domain/queue_timeline.dart';
import '../domain/recitation_item.dart';

/// How long the recordings are: ones that ship with the app ([addTable] and
/// [planned], D-229) or that the player measured (exact), ones worked
/// out from a saved file's size (an estimate until the player confirms it:
/// the size over the bit rate is right only for constant-bit-rate files with
/// no tags), and estimates for the rest.
///
/// An estimate is the ayah's letters times the reciter's seconds per letter.
/// That rate starts at the default and moves toward what the recordings of
/// that reciter already known say, a sample at a time, weighed by its letters
/// against [priorLetters] of the default, so one clip does not rescale the
/// whole queue and the estimates tighten as more are heard.
class ClipLengths {
  /// Seconds per letter before anything is known.
  static const double defaultSecondsPerLetter = 0.28;

  /// How many letters of the default rate weigh against the known ones.
  static const int priorLetters = 400;

  /// Letters of the basmala, for estimating its recording.
  static const int basmalaLetters = 19;

  /// The number of letters of an ayah (Hafs numbering), or null while the
  /// text is not loaded. Set when the Quran text is ready.
  int? Function(AyahRef ayah)? lettersOf;

  final Map<String, Duration> _exact = <String, Duration>{};
  final Map<String, Duration> _planned = <String, Duration>{};
  final Map<String, DurationTable> _tables = <String, DurationTable>{};
  final Map<String, Duration> _sized = <String, Duration>{};
  final Map<String, Map<AyahRef, Duration>> _ayahsByReciter =
      <String, Map<AyahRef, Duration>>{};
  final Map<String, double> _rate = <String, double>{};

  // What opens a surah's recording is its own; other basmalas are one file.
  static String _key(RecitationItem item, bool basmala) => basmala
      ? item.reciter.isSurahRecording
            ? '${item.reciterId}|${item.surah}|basmala'
            : '${item.reciterId}|basmala'
      : '${item.reciterId}|${item.surah}|${item.ayah}|${item.half?.index}';

  /// Remembers that the recording (the basmala's when [basmala]) of [item]
  /// is [length] long, as the player measured it.
  void measured(
    RecitationItem item, {
    required bool basmala,
    required Duration length,
  }) {
    if (length <= Duration.zero) return;
    _exact[_key(item, basmala)] = length;
    _sized.remove(_key(item, basmala));
    _sample(item, basmala, length);
  }

  /// Remembers that the ayah of [item], or with [basmala] what opens it, is
  /// [length] long as the app's own data says, known before it is heard.
  void planned(RecitationItem item, Duration length, {bool basmala = false}) {
    if (length <= Duration.zero) return;
    _planned[_key(item, basmala)] = length;
    _sample(item, basmala, length);
  }

  /// The bundled lengths of [reciterId]'s recordings.
  void addTable(String reciterId, DurationTable table) =>
      _tables[reciterId] = table;

  /// The bundled lengths of [reciterId]'s recordings, if added.
  DurationTable? tableOf(String reciterId) => _tables[reciterId];

  /// The length the app's own data gives [item]'s recording, or null.
  Duration? known(RecitationItem item, {bool basmala = false}) {
    final given = _planned[_key(item, basmala)];
    if (given != null || item.reciter.isSurahRecording) return given;
    final file = audioFileOf(item, basmala: basmala);
    var length = _tables[item.reciterId]?.ayah(file.surah, file.ayah);
    if (length == null) return null;
    if (basmala) return ClipCuts.ofBasmala(item).end ?? length;
    final (:start, :end) = ClipCuts.of(item);
    if (end != null && end < length) length = end;
    if (start != null) length -= start;
    length += ClipCuts.lead(item)?.length ?? Duration.zero;
    return length > Duration.zero ? length : null;
  }

  void _sample(RecitationItem item, bool basmala, Duration length) {
    // Half an ayah says nothing about how long its letters take.
    if (!basmala && item.half == null) {
      (_ayahsByReciter[item.reciterId] ??=
              <AyahRef, Duration>{})[item.ayahRef] =
          length;
    }
    _rate.remove(item.reciterId);
  }

  /// Remembers the length of a saved recording from its size over the
  /// reciter's bit rate. It is an estimate, and is replaced by [measured]
  /// when the player has the recording.
  void fromBytes(
    RecitationItem item, {
    required bool basmala,
    required int bytes,
  }) {
    final key = _key(item, basmala);
    if (_exact.containsKey(key)) return;
    final bytesPerSecond = item.reciter.kbpsOf(item.surah) * 1000 / 8;
    var length = Duration(microseconds: (bytes / bytesPerSecond * 1e6).round());
    if (basmala) {
      length = ClipCuts.ofBasmala(item).end ?? length;
    } else {
      final (:start, :end) = ClipCuts.of(item);
      if (end != null && end < length) length = end;
      if (start != null) length -= start;
      length += ClipCuts.lead(item)?.length ?? Duration.zero;
    }
    if (length <= Duration.zero) return;
    _sized[key] = length;
    _sample(item, basmala, length);
  }

  /// The length worked out from a saved file's size, or null.
  Duration? sized(RecitationItem item, {bool basmala = false}) =>
      _sized[_key(item, basmala)];

  /// The exact length of the recording: the app's own, else the one the
  /// player measured; null when neither is known.
  Duration? exact(RecitationItem item, {bool basmala = false}) =>
      known(item, basmala: basmala) ?? _exact[_key(item, basmala)];

  /// Whether any recording of any item is known.
  bool get anyKnown =>
      _exact.isNotEmpty || _planned.isNotEmpty || _sized.isNotEmpty;

  /// Seconds per letter for [reciterId]: from their known recordings, else
  /// [defaultSecondsPerLetter].
  double secondsPerLetter(String reciterId) {
    final cached = _rate[reciterId];
    if (cached != null) return cached;
    var seconds = 0.0;
    var letters = 0;
    final lettersOf = this.lettersOf;
    final known = _ayahsByReciter[reciterId];
    if (lettersOf != null && known != null) {
      for (final entry in known.entries) {
        final count = lettersOf(entry.key);
        if (count == null || count <= 0) continue;
        seconds += entry.value.inMicroseconds / 1e6;
        letters += count;
      }
    }
    return _rate[reciterId] =
        (seconds + defaultSecondsPerLetter * priorLetters) /
        (letters + priorLetters);
  }

  /// To be called when [lettersOf] was set, so the rates are worked out again.
  void textReady() => _rate.clear();

  /// The length of [item] (its basmala included) and whether it is an
  /// estimate. Null when nothing allows an estimate: the text is not loaded
  /// and the reciter has no known recording to go by.
  ItemLength? lengthOf(RecitationItem item) {
    final ayah = _ayahLength(item);
    if (ayah == null) return null;
    var head = Duration.zero;
    var estimated = ayah.estimated;
    var rank = ayah.rank;
    if (item.hasBasmala) {
      final heard = exact(item, basmala: true);
      final sized = heard == null ? this.sized(item, basmala: true) : null;
      if (heard != null) {
        head = heard;
        if (known(item, basmala: true) != null) rank += 2;
      } else if (sized != null) {
        estimated = true;
        head = sized;
        rank += 1;
      } else {
        estimated = true;
        head = _seconds(basmalaLetters * secondsPerLetter(item.reciterId));
      }
    }
    return (
      head: head,
      length: head + ayah.length,
      estimated: estimated,
      rank: rank,
    );
  }

  ({Duration length, bool estimated, int rank})? _ayahLength(
    RecitationItem item,
  ) {
    final given = known(item);
    if (given != null) return (length: given, estimated: false, rank: 2);
    final heard = _exact[_key(item, false)];
    if (heard != null) return (length: heard, estimated: false, rank: 0);
    final sized = this.sized(item);
    if (sized != null) return (length: sized, estimated: true, rank: 1);
    final letters = lettersOf?.call(item.ayahRef);
    if (letters != null && letters > 0) {
      return (
        length: _seconds(letters * secondsPerLetter(item.reciterId)),
        estimated: true,
        rank: 0,
      );
    }
    final seen = _ayahsByReciter[item.reciterId];
    if (seen == null || seen.isEmpty) return null;
    final sum = seen.values.fold(Duration.zero, (a, b) => a + b);
    return (length: sum ~/ seen.length, estimated: true, rank: 0);
  }

  static Duration _seconds(double seconds) =>
      Duration(microseconds: (seconds * 1e6).round());
}
