import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';

/// Maps an edition's ayahs to the Hafs ayahs whose clips voice them, and back.
///
/// An empty map is the identity (Hafs itself).
class ClipMap {
  /// Builds a map from edition ayah to its Hafs ayahs.
  ClipMap(Map<AyahRef, List<AyahRef>> map)
    : _forward = map,
      _reverse = _invert(map);

  /// The identity map.
  static final ClipMap identity = ClipMap(const <AyahRef, List<AyahRef>>{});

  final Map<AyahRef, List<AyahRef>> _forward;
  final Map<AyahRef, AyahRef> _reverse;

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

  /// The edition ayah that contains [hafsAyah], or null when the edition
  /// counts none there: the Basmala of Al-Fatiha is Hafs's first ayah, and
  /// Warsh's reading does not number it.
  AyahRef? editionOf(AyahRef hafsAyah) {
    final found = _reverse[hafsAyah];
    if (found != null) return found;
    // An unlisted number means the same ayah, unless the edition uses that
    // number for a different Hafs ayah.
    return _forward.containsKey(hafsAyah) ? null : hafsAyah;
  }
}
