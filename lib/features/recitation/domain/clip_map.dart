import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

/// Maps an edition's ayahs to the Hafs ayahs whose clips voice them, and back.
///
/// An empty map is the identity (Hafs itself).
class ClipMap {
  /// Builds a map from edition ayah to its Hafs ayahs.
  ClipMap(Map<AyahRef, List<AyahRef>> map)
    : _forward = map,
      _reverse = _invert(map),
      _split = _twice(map);

  /// The identity map.
  static final ClipMap identity = ClipMap(const <AyahRef, List<AyahRef>>{});

  final Map<AyahRef, List<AyahRef>> _forward;
  final Map<AyahRef, AyahRef> _reverse;

  /// The Hafs ayahs the edition counts as more than one, with its ayahs.
  final Map<AyahRef, List<AyahRef>> _split;

  static Map<AyahRef, List<AyahRef>> _twice(Map<AyahRef, List<AyahRef>> map) {
    final voiced = <AyahRef, List<AyahRef>>{};
    for (final AyahRef key in map.keys.toList()..sort()) {
      for (final AyahRef hafs in map[key]!) {
        (voiced[hafs] ??= <AyahRef>[]).add(key);
      }
    }
    return voiced..removeWhere((_, ayahs) => ayahs.length < 2);
  }

  static Map<AyahRef, AyahRef> _invert(Map<AyahRef, List<AyahRef>> map) {
    final List<AyahRef> keys = map.keys.toList()..sort();
    final Map<AyahRef, AyahRef> out = <AyahRef, AyahRef>{};
    for (final AyahRef key in keys) {
      for (final AyahRef hafs in map[key]!) {
        out.putIfAbsent(hafs, () => key);
      }
    }
    return out;
  }

  /// The Hafs ayahs that voice [editionAyah].
  List<AyahRef> hafsOf(AyahRef editionAyah) =>
      _forward[editionAyah] ?? <AyahRef>[editionAyah];

  /// Which part of [hafsAyah] the edition's [editionAyah] is, when the edition
  /// counts that ayah as two; null when [editionAyah] has all of it.
  AyahHalf? halfOf(AyahRef editionAyah, AyahRef hafsAyah) {
    final voiced = _split[hafsAyah];
    if (voiced == null) return null;
    if (editionAyah == voiced.first) return AyahHalf.first;
    return editionAyah == voiced.last ? AyahHalf.second : null;
  }

  /// The edition ayah that contains [hafsAyah], or its [half] of it, or null
  /// when the edition counts none there: the Basmala of Al-Fatiha is Hafs's
  /// first ayah, and Warsh's reading does not number it.
  AyahRef? editionOf(AyahRef hafsAyah, {AyahHalf? half}) {
    if (half == AyahHalf.second) {
      final voiced = _split[hafsAyah];
      if (voiced != null) return voiced.last;
    }
    final found = _reverse[hafsAyah];
    if (found != null) return found;
    // An unlisted number means the same ayah, unless the edition uses that
    // number for a different Hafs ayah.
    return _forward.containsKey(hafsAyah) ? null : hafsAyah;
  }
}
