import '../domain/recitation_item.dart';
import 'late_cuts.dart';
import 'opening_basmalas.dart';

/// Which part of a reciter's file is played, where it is not all of it
/// (D-175). The files are not changed.
///
/// EveryAyah cuts each file out of a recording of the whole surah, numbered as
/// Hafs counts. Two things make the same words come twice:
///
/// - a cut made late, so a file ends with the very sound the next one starts
///   with ([_ends]: the file is played only up to there);
/// - a reading that counts one Hafs ayah as two, each of which would play the
///   whole file ([_splits]: where the second one begins in it).
abstract final class ClipCuts {
  /// The part of [item]'s file it plays. A null start or end is the file's
  /// own. A half of an ayah with no measured split is the whole file.
  static ({Duration? start, Duration? end}) of(RecitationItem item) {
    final key = _key(item);
    final late = LateCuts.of(item.reciterId, item.surah, item.ayah);
    final end = _ends[key] ?? late?.cut;
    final split = item.half == null ? null : _splits[key];
    if (split == null) {
      final skip =
          _basmalaEnd(item) ?? _lateBefore(item)?.skip ?? Duration.zero;
      return (start: skip == Duration.zero ? null : skip, end: end);
    }
    return item.half == AyahHalf.first
        ? (start: null, end: split)
        : (start: split, end: end);
  }

  /// The part of [item]'s file that is its basmala: all of a file of its own,
  /// or the opening of a first ayah's file that says both.
  static ({Duration? start, Duration? end}) ofBasmala(RecitationItem item) =>
      (start: null, end: _basmalaEnd(item));

  /// Where the basmala ends in [item]'s own file, when the item says it as a
  /// step of its own.
  static Duration? _basmalaEnd(RecitationItem item) =>
      item.hasBasmala && item.reciter.basmalaInFirstAyah
      ? OpeningBasmalas.end(item.reciterId, item.surah)
      : null;

  /// The end of the file before [item]'s that is played just before it: the
  /// first sound of its words, which the host cut late (D-251). Null when its
  /// file begins with them.
  static ({int ayah, Duration start, Duration length})? lead(
    RecitationItem item,
  ) {
    if (item.half == AyahHalf.second) return null;
    final late = _lateBefore(item);
    if (late == null) return null;
    return (ayah: item.ayah - 1, start: late.cut, length: late.length);
  }

  static LateCut? _lateBefore(RecitationItem item) => item.ayah <= 1
      ? null
      : LateCuts.of(item.reciterId, item.surah, item.ayah - 1);

  /// Whether where to cut [item]'s file in two has been measured.
  static bool splits(RecitationItem item) => _splits.containsKey(_key(item));

  static String _key(RecitationItem item) =>
      '${item.reciterId}/${item.surah}/${item.ayah}';

  /// Where a file runs into the next one's words: the second of the file at
  /// which the next file's recording begins, found by comparing the end of
  /// every file with the start of the next one (D-175).
  static const Map<String, Duration> _ends = <String, Duration>{
    'husary-muallim/2/145': Duration(milliseconds: 66940),
    'minshawi-teacher/2/18': Duration(milliseconds: 15550),
    'minshawi-teacher/41/3': Duration(milliseconds: 19398),
    'muaiqly/2/258': Duration(milliseconds: 35180),
    'muaiqly/7/199': Duration(milliseconds: 4860),
    'muaiqly/8/41': Duration(milliseconds: 35690),
    'muaiqly/22/46': Duration(milliseconds: 25800),
    'muaiqly/23/107': Duration(milliseconds: 6820),
    'muaiqly/25/51': Duration(milliseconds: 4840),
    'muaiqly/34/2': Duration(milliseconds: 15610),
    'muaiqly/34/24': Duration(milliseconds: 12920),
    'muaiqly/35/4': Duration(milliseconds: 8245),
    'muaiqly/35/18': Duration(milliseconds: 39020),
    'muaiqly/44/50': Duration(milliseconds: 5400),
    'muaiqly/56/80': Duration(milliseconds: 4023),
    'warsh-jazaery/4/140': Duration(milliseconds: 38650),
    'warsh-jazaery/18/23': Duration(milliseconds: 8660),
    'warsh-jazaery/21/69': Duration(milliseconds: 10850),
    'warsh-jazaery/30/4': Duration(milliseconds: 10970),
    'warsh-jazaery/37/105': Duration(milliseconds: 7990),
    'warsh-jazaery/37/126': Duration(milliseconds: 8410),
    'warsh-jazaery/37/141': Duration(milliseconds: 3740),
    'warsh-jazaery/42/32': Duration(milliseconds: 5610),
    'warsh-jazaery/47/20': Duration(milliseconds: 34760),
    'warsh-jazaery/48/18': Duration(milliseconds: 22870),
    'warsh-jazaery/79/23': Duration(milliseconds: 1100),
  };

  /// Where the second ayah begins in a file Warsh and Qalun count as two.
  static const Map<String, Duration> _splits = <String, Duration>{
    'warsh-dosary/2/255': Duration(milliseconds: 11610),
    'warsh-dosary/5/15': Duration(milliseconds: 28820),
    'warsh-dosary/6/161': Duration(milliseconds: 12240),
    'warsh-dosary/7/38': Duration(milliseconds: 64580),
    'warsh-dosary/13/16': Duration(milliseconds: 43950),
    'warsh-dosary/14/5': Duration(milliseconds: 17760),
    'warsh-dosary/14/9': Duration(milliseconds: 15190),
    'warsh-dosary/20/86': Duration(milliseconds: 20130),
    'warsh-dosary/20/89': Duration(milliseconds: 7890),
    'warsh-dosary/20/123': Duration(milliseconds: 20540),
    'warsh-dosary/20/131': Duration(milliseconds: 19250),
    'warsh-dosary/27/44': Duration(milliseconds: 27630),
    'warsh-dosary/30/4': Duration(milliseconds: 4290),
    'warsh-dosary/55/35': Duration(milliseconds: 9380),
    'warsh-dosary/56/9': Duration(milliseconds: 4260),
    'warsh-dosary/56/18': Duration(milliseconds: 6240),
    'warsh-dosary/56/41': Duration(milliseconds: 5070),
    'warsh-dosary/71/25': Duration(milliseconds: 14330),
    'warsh-dosary/89/16': Duration(milliseconds: 10020),
    'warsh-dosary/89/23': Duration(milliseconds: 7920),
    'warsh-jazaery/2/255': Duration(milliseconds: 8750),
    'warsh-jazaery/5/15': Duration(milliseconds: 28530),
    'warsh-jazaery/6/161': Duration(milliseconds: 8110),
    'warsh-jazaery/7/38': Duration(milliseconds: 49760),
    'warsh-jazaery/13/16': Duration(milliseconds: 34060),
    'warsh-jazaery/14/5': Duration(milliseconds: 11370),
    'warsh-jazaery/14/9': Duration(milliseconds: 8410),
    'warsh-jazaery/20/86': Duration(milliseconds: 16370),
    'warsh-jazaery/20/89': Duration(milliseconds: 4720),
    'warsh-jazaery/20/123': Duration(milliseconds: 13840),
    'warsh-jazaery/20/131': Duration(milliseconds: 14530),
    'warsh-jazaery/27/44': Duration(milliseconds: 18850),
    'warsh-jazaery/30/4': Duration(milliseconds: 2120),
    'warsh-jazaery/55/35': Duration(milliseconds: 5050),
    'warsh-jazaery/56/9': Duration(milliseconds: 2620),
    'warsh-jazaery/56/18': Duration(milliseconds: 2980),
    'warsh-jazaery/56/41': Duration(milliseconds: 2080),
    'warsh-jazaery/71/25': Duration(milliseconds: 12770),
    'warsh-jazaery/89/16': Duration(milliseconds: 9910),
    'warsh-jazaery/89/23': Duration(milliseconds: 6870),
  };
}
