import 'video_filter.dart';

/// The proportions of a video, and its size in pixels: even in sixteens, as
/// encoders like them.
enum VideoShape {
  /// Upright, as phones show stories; what a video is unless chosen.
  tall(720, 1280),

  /// A little taller than wide, as posts are.
  post(720, 896),

  /// As wide as it is tall.
  square(720, 720),

  /// As a television.
  wide(1280, 720);

  const VideoShape(this.width, this.height);

  /// The width, in pixels.
  final int width;

  /// The height, in pixels.
  final int height;

  /// Its width over its height.
  double get aspectRatio => width / height;
}

/// What is around the picture or film behind the ayahs.
enum VideoBorder {
  /// Nothing: it fills the video, and what does not fit is cut.
  none,

  /// Nothing cut: the whole of it, over the same picture out of focus.
  whole,

  /// The same picture, out of focus, as behind frosted glass.
  glass,

  /// Black.
  black,

  /// White.
  white,

  /// The paper of the Mushaf.
  paper,

  /// Dark green.
  green,

  /// Dark blue.
  night,

  /// Any colour the person mixes.
  custom;

  /// Whether what is behind is brought into a smaller, rounded frame.
  bool get isFrame => this != none && this != whole;
}

/// How what is behind the ayahs stands in the video: the video's [shape], what
/// is around it, inside a border how much of the room it takes ([inner]) and
/// how round its corners are ([corner]), the
/// ARGB number of a [VideoBorder.custom] border ([colour]), and the [filter]
/// over its colours, with what the person turned of them ([adjust]).
typedef VideoFraming = ({
  VideoShape shape,
  VideoBorder border,
  double inner,
  double corner,
  int colour,
  VideoFilter filter,
  VideoAdjust adjust,
});

/// What [VideoFraming] says of the video's own corners.
extension VideoCorners on VideoFraming {
  /// Whether the corners of the video itself are cut: it has no border, and
  /// the person made them round.
  bool get cut => border == VideoBorder.none && corner > 0;
}

/// The numbers of a border, the same in the preview and the film.
abstract final class VideoFrames {
  /// How much of the room what is inside a border takes unless chosen.
  static const double inner = .88;

  /// The least and the most it may take.
  static const (double, double) inners = (.75, .95);

  /// The colour a border of one's own starts from, as an ARGB number.
  static const int colour = 0xFF7A1F3D;

  /// The roundest corners may be made, of the video's shorter side; 0, square,
  /// is how they are unless chosen.
  static const double roundest = .2;

  /// How far the glass blurs, of the video's shorter side.
  static const double blur = .05;

  /// How far the glass is darkened, from 0 to 1.
  static const double dim = .4;
}
