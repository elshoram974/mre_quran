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

/// What the person turns of the background's colours, each from -1 to 1 and 0
/// as it is.
typedef VideoAdjust = ({double brightness, double contrast, double saturation});

/// The colours as they are.
const VideoAdjust noAdjust = (brightness: 0, contrast: 0, saturation: 0);

/// [filter] and then [adjust] as one matrix, laid out as
/// [VideoFilter.matrix] is; null when the colours are left as they are. The
/// preview, the stills and the phone's code all take this one.
List<double>? videoColourMatrix(VideoFilter filter, VideoAdjust adjust) {
  if (adjust == noAdjust) {
    return filter == VideoFilter.none ? null : filter.matrix;
  }
  // Towards grey or away from it, by how light each colour looks.
  final saturation = 1 + adjust.saturation;
  const light = [.2126, .7152, .0722];
  // Around middle grey, then lifted or lowered.
  final contrast = 1 + adjust.contrast * .5;
  final added = .5 * (1 - contrast) + adjust.brightness * .25;
  final from = filter.matrix;
  return [
    for (var row = 0; row < 3; row++)
      for (var column = 0; column < 4; column++)
        () {
          var sum = 0.0;
          for (var k = 0; k < 3; k++) {
            final turned =
                light[k] * (1 - saturation) + (k == row ? saturation : 0);
            sum += turned * from[k * 4 + column];
          }
          return sum * contrast + (column == 3 ? added : 0);
        }(),
  ];
}
