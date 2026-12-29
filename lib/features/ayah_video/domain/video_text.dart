import 'package:meta/meta.dart';

/// A font a person may write with on a video.
enum VideoFont {
  /// The phone's own.
  phone(null),

  /// A plain modern one.
  cairo('VideoCairo'),

  /// Naskh.
  amiri('VideoAmiri'),

  /// Kufi.
  kufi('VideoReemKufi'),

  /// Ruqaa.
  ruqaa('VideoArefRuqaa'),

  /// The Mushaf's naskh, which the app has always had.
  mushaf('AmiriQuran'),

  /// A heavy display face.
  lalezar('VideoLalezar', added: true),

  /// A playful one.
  marhey('VideoMarhey', added: true),

  /// A soft modern one.
  messiri('VideoElMessiri', added: true),

  /// A broad brush.
  rakkas('VideoRakkas', added: true),

  /// A long flowing naskh.
  lateef('VideoLateef', added: true);

  const VideoFont(this.family, {this.added = false});

  /// Whether an app installed before it was added does not have it, and a
  /// patch cannot bring it.
  final bool added;

  /// Its name in `pubspec.yaml`; null for the phone's own.
  final String? family;
}

/// What lies behind the letters of a written text.
enum VideoTextShadow {
  /// Nothing.
  none,

  /// A soft shade around them.
  soft,

  /// A firm shadow cast below them.
  strong,

  /// A dark plate under the whole text.
  box,
}

/// Words of the person's own, or a picture of theirs ([picture]), put anywhere
/// on a video.
@immutable
class VideoText {
  /// Creates a text.
  const VideoText({
    this.text = '',
    this.x = .5,
    this.y = .16,
    this.size = 1,
    this.font = VideoFont.phone,
    this.bold = false,
    this.shadow = VideoTextShadow.soft,
    this.colour = 0xFFFFFFFF,
    this.fromMs,
    this.toMs,
    this.angle = 0,
    this.picture,
  });

  /// Reads what [toJson] wrote; null when it is not that.
  static VideoText? fromJson(Object? json) {
    if (json case {
      'text': final String text,
      'x': final num x,
      'y': final num y,
      'size': final num size,
      'bold': final bool bold,
      'colour': final int colour,
    }) {
      return VideoText(
        text: text,
        x: x.toDouble(),
        y: y.toDouble(),
        size: size.toDouble(),
        bold: bold,
        colour: colour,
        fromMs: json['from'] as int?,
        toMs: json['to'] as int?,
        angle: (json['angle'] as num?)?.toDouble() ?? 0,
        picture: json['picture'] as String?,
        font: VideoFont.values.asNameMap()[json['font']] ?? VideoFont.phone,
        shadow:
            VideoTextShadow.values.asNameMap()[json['shadow']] ??
            VideoTextShadow.soft,
      );
    }
    return null;
  }

  /// The most texts and pictures on a video, and the most letters in a text.
  static const int most = 8, limit = 120;

  /// The least and most a text is enlarged.
  static const (double, double) sizes = (.6, 3);

  /// The least and most a picture is: it may be brought down further.
  static const (double, double) pictureSizes = (.3, 2.5);

  /// The least and most this one is enlarged.
  (double, double) get sizeRange => picture == null ? sizes : pictureSizes;

  /// The picture shown in place of words: its file, and for a saved video its
  /// name in the video's own folder. Null for words.
  final String? picture;

  /// Whether there is anything of it to show.
  bool get isEmpty => picture == null && text.trim().isEmpty;

  /// What is written.
  final String text;

  /// Where its middle is, each from 0 to 1 across and down the room for the
  /// words.
  final double x, y;

  /// Its size, 1 as it is first written.
  final double size;

  /// Its font.
  final VideoFont font;

  /// Whether it is written heavy.
  final bool bold;

  /// What lies behind its letters.
  final VideoTextShadow shadow;

  /// How far it is tilted, in degrees, clockwise.
  final double angle;

  /// The most it is tilted, either way.
  static const double tilt = 45;

  /// Its colour.
  final int colour;

  /// When it comes and goes; null for from the start and to the end.
  final int? fromMs, toMs;

  /// Whether it is written only for a while.
  bool get timed => fromMs != null || toMs != null;

  /// How long a timed text takes to come and to go, and the least it stays.
  static const int fadeMs = 300, shortestMs = 1000;

  /// The same text shown from [from] to [to].
  VideoText during(int? from, int? to) => VideoText(
    text: text,
    x: x,
    y: y,
    size: size,
    font: font,
    bold: bold,
    shadow: shadow,
    colour: colour,
    fromMs: from,
    toMs: to,
    angle: angle,
    picture: picture,
  );

  /// The same picture in the file at [path].
  VideoText at(String path) => VideoText(
    x: x,
    y: y,
    size: size,
    fromMs: fromMs,
    toMs: toMs,
    angle: angle,
    picture: path,
  );

  /// The same with some of it changed.
  VideoText copyWith({
    String? text,
    double? x,
    double? y,
    double? size,
    VideoFont? font,
    bool? bold,
    VideoTextShadow? shadow,
    int? colour,
    double? angle,
  }) => VideoText(
    text: text ?? this.text,
    x: (x ?? this.x).clamp(0, 1).toDouble(),
    y: (y ?? this.y).clamp(0, 1).toDouble(),
    size: (size ?? this.size).clamp(sizeRange.$1, sizeRange.$2).toDouble(),
    font: font ?? this.font,
    bold: bold ?? this.bold,
    shadow: shadow ?? this.shadow,
    colour: colour ?? this.colour,
    fromMs: fromMs,
    toMs: toMs,
    angle: (angle ?? this.angle).clamp(-tilt, tilt).toDouble(),
    picture: picture,
  );

  /// What is kept with a saved video.
  Map<String, Object?> toJson() => {
    'text': text,
    'x': x,
    'y': y,
    'size': size,
    'font': font.name,
    'bold': bold,
    'shadow': shadow.name,
    'colour': colour,
    'from': ?fromMs,
    'to': ?toMs,
    if (angle != 0) 'angle': angle,
    'picture': ?picture,
  };

  @override
  bool operator ==(Object other) =>
      other is VideoText &&
      other.text == text &&
      other.x == x &&
      other.y == y &&
      other.size == size &&
      other.font == font &&
      other.bold == bold &&
      other.shadow == shadow &&
      other.colour == colour &&
      other.fromMs == fromMs &&
      other.toMs == toMs &&
      other.angle == angle &&
      other.picture == picture;

  @override
  int get hashCode => Object.hash(
    text,
    x,
    y,
    size,
    font,
    bold,
    shadow,
    colour,
    fromMs,
    toMs,
    angle,
    picture,
  );
}
