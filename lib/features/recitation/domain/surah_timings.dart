import 'package:meta/meta.dart';

/// Where each ayah begins in a surah's recording, for one reciter whose
/// recordings are one for each surah (D-180).
///
/// The ayahs are numbered as the reciter's own reading counts them. An ayah
/// ends where the next begins; the last plays to the end of the recording.
@immutable
class SurahTimings {
  const SurahTimings._(this._starts);

  /// Reads `surah|ayah|startMs` lines: each surah's ayahs from 1 with no gap,
  /// every start later than the one before. Throws a [FormatException]
  /// otherwise, so a damaged file is never played from.
  factory SurahTimings.parse(String source) {
    final starts = <int, List<int>>{};
    var lineNumber = 0;
    for (final line in source.split('\n')) {
      lineNumber++;
      if (line.trim().isEmpty) continue;
      final parts = line.trim().split('|');
      if (parts.length != 3) {
        throw FormatException('Timings line $lineNumber is not surah|ayah|ms');
      }
      final surah = int.tryParse(parts[0]);
      final ayah = int.tryParse(parts[1]);
      final ms = int.tryParse(parts[2]);
      if (surah == null || ayah == null || ms == null || surah < 1 || ms < 0) {
        throw FormatException('Timings line $lineNumber has a bad number');
      }
      final list = starts[surah] ??= <int>[];
      if (ayah != list.length + 1) {
        throw FormatException(
          'Timings line $lineNumber: ayah $ayah after ${list.length}',
        );
      }
      if (list.isNotEmpty && ms <= list.last) {
        throw FormatException('Timings line $lineNumber does not go forward');
      }
      list.add(ms);
    }
    return SurahTimings._(starts);
  }

  /// These timings with the starts in [fixes] (milliseconds by surah then
  /// ayah) in place of their own. One that names no timed ayah, or would not
  /// lie between its neighbours, is left out.
  SurahTimings corrected(Map<int, Map<int, int>> fixes) {
    if (fixes.isEmpty) return this;
    final starts = <int, List<int>>{..._starts};
    for (final MapEntry(key: surah, value: ayahs) in fixes.entries) {
      if (!starts.containsKey(surah)) continue;
      final list = <int>[...starts[surah]!];
      for (final MapEntry(key: ayah, value: ms) in ayahs.entries) {
        final i = ayah - 1;
        if (i < 0 || i >= list.length) continue;
        if (i > 0 && ms <= list[i - 1]) continue;
        if (i + 1 < list.length && ms >= list[i + 1]) continue;
        list[i] = ms;
      }
      starts[surah] = list;
    }
    return SurahTimings._(starts);
  }

  /// A last ayah is never taken to be shorter than this when a recording's
  /// size is estimated.
  static const int _minimumLastMs = 5000;

  final Map<int, List<int>> _starts;

  /// The surahs that have timings, in order.
  List<int> get surahs => _starts.keys.toList()..sort();

  /// How many ayahs the reciter's reading has in [surah]; 0 when none.
  int ayahCount(int surah) => _starts[surah]?.length ?? 0;

  /// Whether [ayah] of [surah] is timed.
  bool has(int surah, int ayah) => ayah >= 1 && ayah <= ayahCount(surah);

  /// Where [ayah] of [surah] begins in the recording.
  Duration start(int surah, int ayah) =>
      Duration(milliseconds: _starts[surah]![ayah - 1]);

  /// Where [ayah] of [surah] ends: where the next begins, or null for the last
  /// ayah, which plays to the end of the recording.
  Duration? end(int surah, int ayah) {
    final list = _starts[surah]!;
    return ayah < list.length ? Duration(milliseconds: list[ayah]) : null;
  }

  /// About how long the recording of [surah] is: up to the last ayah's start,
  /// and for that ayah the surah's average. Null when [surah] has no timings.
  Duration? estimatedLength(int surah) {
    final list = _starts[surah];
    if (list == null || list.isEmpty) return null;
    final average = list.length > 1
        ? (list.last - list.first) ~/ (list.length - 1)
        : _minimumLastMs;
    return Duration(
      milliseconds:
          list.last + (average < _minimumLastMs ? _minimumLastMs : average),
    );
  }
}
