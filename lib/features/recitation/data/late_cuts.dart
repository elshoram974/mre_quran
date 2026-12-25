/// A file cut late by its host.
typedef LateCut = ({Duration cut, Duration length, Duration skip});

/// Placeholder while the table is generated.
abstract final class LateCuts {
  /// The late cut of the file of [reciterId] for [surah]:[ayah].
  static LateCut? of(String reciterId, int surah, int ayah) => null;
}
