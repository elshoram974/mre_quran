import 'package:meta/meta.dart';

import 'video_schedule.dart';
import 'video_view.dart';

/// A picture or a stretch of a film of the person's own.
@immutable
class OwnClip {
  /// Creates the clip of a film that is [lengthMs] long, all of it unless cut.
  const OwnClip.film(
    this.path, {
    required this.lengthMs,
    this.startMs = 0,
    int? endMs,
    this.view = const VideoView(),
    this.enter = VideoTransition.fade,
    this.speed = 1,
  }) : isImage = false,
       endMs = endMs ?? lengthMs;

  /// Creates a picture shown for [ms].
  const OwnClip.picture(
    this.path, {
    int ms = pictureMs,
    this.view = const VideoView(),
    this.enter = VideoTransition.fade,
  }) : isImage = true,
       speed = 1,
       lengthMs = 0,
       startMs = 0,
       endMs = ms;

  /// Reads what [toJson] wrote; null when it is not that.
  static OwnClip? fromJson(Object? json) {
    // What was kept before there were changes between clips cuts, as it did.
    final enter =
        VideoTransition.values.asNameMap()[json is Map
            ? json['enter']
            : null] ??
        VideoTransition.cut;
    return switch (json) {
      {'picture': final String path, 'ms': final int ms} => OwnClip.picture(
        path,
        ms: ms,
        view: VideoView.fromJson(json['view']),
        enter: enter,
      ),
      {
        'film': final String path,
        'length': final int length,
        'start': final int start,
        'end': final int end,
      } =>
        OwnClip.film(
          path,
          lengthMs: length,
          startMs: start,
          endMs: end,
          view: VideoView.fromJson(json['view']),
          enter: enter,
          // Only the speeds offered: anything else plays as it was filmed.
          speed: speeds.contains(json['speed'])
              ? (json['speed']! as num).toDouble()
              : 1,
        ),
      _ => null,
    };
  }

  /// How many a video may have.
  static const int most = 30;

  /// How long a picture among others stays unless chosen.
  static const int pictureMs = 5000;

  /// The least and the most a picture may be set to stay.
  static const (int, int) pictureRange = (2000, 15000);

  /// The shortest a film may be cut to.
  static const int shortestMs = 1000;

  /// The speeds a film may be shown at.
  static const List<double> speeds = [0.5, 0.75, 1, 1.5, 2];

  /// How fast a film goes, its own sound with it; 1 for a picture.
  final double speed;

  /// The file. For a saved video, its name in the video's own folder.
  final String path;

  /// Whether it is a picture, which stands still.
  final bool isImage;

  /// How long the whole film is; 0 for a picture.
  final int lengthMs;

  /// Where in the film it starts.
  final int startMs;

  /// Where in the film it ends; for a picture, how long it stays.
  final int endMs;

  /// How long it is shown: a film gone faster is over sooner.
  int get ms => ((endMs - startMs) / speed).round();

  /// Whether some of the film is left out.
  bool get isCut => !isImage && (startMs > 0 || endMs < lengthMs);

  /// Which part of it is seen.
  final VideoView view;

  /// How the clip before it gives way to it.
  final VideoTransition enter;

  OwnClip _with({
    String? path,
    int? startMs,
    int? endMs,
    VideoView? view,
    VideoTransition? enter,
    double? speed,
  }) => isImage
      ? OwnClip.picture(
          path ?? this.path,
          ms: endMs ?? this.endMs,
          view: view ?? this.view,
          enter: enter ?? this.enter,
        )
      : OwnClip.film(
          path ?? this.path,
          lengthMs: lengthMs,
          startMs: startMs ?? this.startMs,
          endMs: endMs ?? this.endMs,
          view: view ?? this.view,
          enter: enter ?? this.enter,
          speed: speed ?? this.speed,
        );

  /// The same clip in the file at [path].
  OwnClip at(String path) => _with(path: path);

  /// The film cut to [startMs] and [endMs].
  OwnClip cut(int startMs, int endMs) => _with(startMs: startMs, endMs: endMs);

  /// The picture shown for [ms].
  OwnClip staying(int ms) => _with(endMs: ms);

  /// The same clip with [view] of it seen.
  OwnClip viewed(VideoView view) => _with(view: view);

  /// The same clip come to by [enter].
  OwnClip entering(VideoTransition enter) => _with(enter: enter);

  /// The film gone at [speed]; a picture stands still whatever is asked.
  OwnClip sped(double speed) => _with(speed: speed);

  /// What [fromJson] reads.
  Map<String, Object?> toJson() => {
    if (isImage) ...{
      'picture': path,
      'ms': endMs,
    } else ...{
      'film': path,
      'length': lengthMs,
      'start': startMs,
      'end': endMs,
      if (speed != 1) 'speed': speed,
    },
    if (!view.isSet) 'view': view.toJson(),
    'enter': enter.name,
  };

  @override
  bool operator ==(Object other) =>
      other is OwnClip &&
      other.path == path &&
      other.isImage == isImage &&
      other.lengthMs == lengthMs &&
      other.startMs == startMs &&
      other.endMs == endMs &&
      other.view == view &&
      other.enter == enter &&
      other.speed == speed;

  @override
  int get hashCode =>
      Object.hash(path, isImage, lengthMs, startMs, endMs, view, enter, speed);
}
