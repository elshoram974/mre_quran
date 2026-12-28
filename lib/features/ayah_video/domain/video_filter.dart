/// How the colours of the picture or film behind the ayahs are changed; the
/// words and a border's own colour are left as they are.
enum VideoFilter {
  /// As it is.
  none([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0]),

  /// Towards evening light.
  warm([1.08, 0, 0, .02, 0, 1, 0, 0, 0, 0, .84, 0]),

  /// Towards morning shade.
  cool([.86, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1.12, .02]),

  /// Stronger colours.
  vivid([
    1.276, -.25, -.026, 0, //
    -.074, 1.1, -.026, 0, //
    -.074, -.25, 1.324, 0,
  ]),

  /// Paler and gentler.
  soft([
    .745, .09, .009, .09, //
    .027, .808, .009, .09, //
    .027, .09, .727, .09,
  ]),

  /// Without colour.
  mono([
    .2126, .7152, .0722, 0, //
    .2126, .7152, .0722, 0, //
    .2126, .7152, .0722, 0,
  ]);

  const VideoFilter(this.matrix);

  /// Three rows, for red, green and blue: how much of each of the three goes
  /// into it, and what is added, all from 0 to 1. Worked on the colours as
  /// they are stored, not on light.
  final List<double> matrix;
}
