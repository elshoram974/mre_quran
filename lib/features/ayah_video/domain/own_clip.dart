import 'package:meta/meta.dart';

/// A picture or a stretch of a film of the person's own.
@immutable
class OwnClip {
  /// Creates the clip of a film that is [lengthMs] long, all of it unless cut.
  const OwnClip.film(
    this.path, {
    required this.lengthMs,
    this.startMs = 0,
    int? endMs,
  }) : isImage = false,
       endMs = endMs ?? lengthMs;

  /// Creates a picture shown for [ms].
  const OwnClip.picture(this.path, {int ms = pictureMs})
    : isImage = true,
      lengthMs = 0,
      startMs = 0,
      endMs = ms;

  /// Reads what [toJson] wrote; null when it is not that.
  static OwnClip? fromJson(Object? json) => switch (json) {
    {'picture': final String path, 'ms': final int ms} => OwnClip.picture(
      path,
      ms: ms,
    ),
    {
      'film': final String path,
      'length': final int length,
      'start': final int start,
      'end': final int end,
    } =>
      OwnClip.film(path, lengthMs: length, startMs: start, endMs: end),
    _ => null,
  };

  /// How many a video may have.
  static const int most = 10;

  /// How long a picture among others stays unless chosen.
  static const int pictureMs = 5000;

  /// The least and the most a picture may be set to stay.
  static const (int, int) pictureRange = (2000, 15000);

  /// The shortest a film may be cut to.
  static const int shortestMs = 1000;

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

  /// How long it is shown.
  int get ms => endMs - startMs;

  /// Whether some of the film is left out.
  bool get isCut => !isImage && (startMs > 0 || endMs < lengthMs);

  /// The same clip in the file at [path].
  OwnClip at(String path) => isImage
      ? OwnClip.picture(path, ms: endMs)
      : OwnClip.film(path, lengthMs: lengthMs, startMs: startMs, endMs: endMs);

  /// The film cut to [startMs] and [endMs].
  OwnClip cut(int startMs, int endMs) =>
      OwnClip.film(path, lengthMs: lengthMs, startMs: startMs, endMs: endMs);

  /// What [fromJson] reads.
  Map<String, Object?> toJson() => isImage
      ? {'picture': path, 'ms': endMs}
      : {'film': path, 'length': lengthMs, 'start': startMs, 'end': endMs};

  @override
  bool operator ==(Object other) =>
      other is OwnClip &&
      other.path == path &&
      other.isImage == isImage &&
      other.lengthMs == lengthMs &&
      other.startMs == startMs &&
      other.endMs == endMs;

  @override
  int get hashCode => Object.hash(path, isImage, lengthMs, startMs, endMs);
}
