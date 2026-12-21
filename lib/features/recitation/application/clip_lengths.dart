import '../../quran_index/domain/quran_metadata.dart';
import '../data/clip_cuts.dart';
import '../domain/recitation_item.dart';

/// How long the recordings are: ones the player measured (exact), ones worked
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
  final Map<String, Duration> _sized = <String, Duration>{};
  final Map<String, Map<AyahRef, Duration>> _ayahsByReciter =
      <String, Map<AyahRef, Duration>>{};
  final Map<String, double> _rate = <String, double>{};

  static String _key(RecitationItem item, bool basmala) => basmala
      ? '${item.reciterId}|basmala'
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
    final bytesPerSecond = item.reciter.kbps * 1000 / 8;
    var length = Duration(microseconds: (bytes / bytesPerSecond * 1e6).round());
    if (!basmala) {
      final (:start, :end) = ClipCuts.of(item);
      if (end != null && end < length) length = end;
      if (start != null) length -= start;
    }
    if (length <= Duration.zero) return;
    _sized[key] = length;
    _sample(item, basmala, length);
  }

  /// The length worked out from a saved file's size, or null.
  Duration? sized(RecitationItem item, {bool basmala = false}) =>
      _sized[_key(item, basmala)];

  /// The length the player measured for the recording, or null.
  Duration? exact(RecitationItem item, {bool basmala = false}) =>
      _exact[_key(item, basmala)];

  /// Whether any recording of any item is known.
  bool get anyKnown => _exact.isNotEmpty || _sized.isNotEmpty;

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
  ({Duration length, bool estimated})? lengthOf(RecitationItem item) {
    final ayah = _ayahLength(item);
    if (ayah == null) return null;
    var length = ayah.length;
    var estimated = ayah.estimated;
    if (item.hasBasmala) {
      final known = exact(item, basmala: true);
      final sized = known == null ? this.sized(item, basmala: true) : null;
      if (known != null) {
        length += known;
      } else if (sized != null) {
        estimated = true;
        length += sized;
      } else {
        estimated = true;
        length += _seconds(basmalaLetters * secondsPerLetter(item.reciterId));
      }
    }
    return (length: length, estimated: estimated);
  }

  ({Duration length, bool estimated})? _ayahLength(RecitationItem item) {
    final known = exact(item);
    if (known != null) return (length: known, estimated: false);
    final sized = this.sized(item);
    if (sized != null) return (length: sized, estimated: true);
    final letters = lettersOf?.call(item.ayahRef);
    if (letters != null && letters > 0) {
      return (
        length: _seconds(letters * secondsPerLetter(item.reciterId)),
        estimated: true,
      );
    }
    final seen = _ayahsByReciter[item.reciterId];
    if (seen == null || seen.isEmpty) return null;
    final sum = seen.values.fold(Duration.zero, (a, b) => a + b);
    return (length: sum ~/ seen.length, estimated: true);
  }

  static Duration _seconds(double seconds) =>
      Duration(microseconds: (seconds * 1e6).round());
}
