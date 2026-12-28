import 'package:meta/meta.dart';

/// Which part of a picture or film is seen: how many times larger than it
/// would be, and towards which side of what does not fit, from -1 (its left
/// or top) through 0 (its middle) to 1. The sides are the picture's own, the
/// same in every language.
@immutable
class VideoView {
  /// Creates the view.
  const VideoView({this.zoom = 1, this.x = 0, this.y = 0});

  /// Reads what [toJson] wrote; all of it, from the middle, when it is not
  /// that.
  factory VideoView.fromJson(Object? json) => switch (json) {
    [final num zoom, final num x, final num y] => VideoView(
      zoom: zoom.toDouble(),
      x: x.toDouble(),
      y: y.toDouble(),
    ).kept,
    _ => const VideoView(),
  };

  /// The most it may be enlarged.
  static const double most = 4;

  /// How many times larger than it would be.
  final double zoom;

  /// Towards which side, across.
  final double x;

  /// Towards which side, down.
  final double y;

  /// Whether it is as the app shows a picture.
  bool get isSet => zoom == 1 && x == 0 && y == 0;

  /// This view within its bounds.
  VideoView get kept => VideoView(
    zoom: zoom.clamp(1, most).toDouble(),
    x: x.clamp(-1, 1).toDouble(),
    y: y.clamp(-1, 1).toDouble(),
  );

  /// What [VideoView.fromJson] reads.
  List<double> toJson() => [zoom, x, y];

  @override
  bool operator ==(Object other) =>
      other is VideoView && other.zoom == zoom && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(zoom, x, y);
}
