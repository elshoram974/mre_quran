import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../core/theme/app_palette.dart';
import '../domain/ayah_video.dart';
import '../domain/video_filter.dart';
import '../domain/video_motion.dart';
import '../domain/video_screens.dart';
import '../domain/video_shape.dart';
import '../domain/video_timeline.dart';
import '../domain/video_view.dart';
import 'video_framed.dart';

/// A letter's place in its line, and when it starts to come down.
typedef _Letter = ({Rect rect, double atMs});

/// A line on the screen.
typedef _Line = ({
  TextPainter words,
  double top,
  double endMs,
  List<_Letter> letters,
});

/// The words under the ayahs: which surah and ayahs, who recites, the
/// person's own line, and the app's name. Null or empty is left out.
typedef VideoCaption = ({
  String title,
  String? reciter,
  String? ownText,
  String? app,
});

/// Draws what lies over a video's background: the ayahs, coming together
/// letter by letter as they are heard, at most three lines at a time, and the
/// caption under them. The preview paints it frame by frame; for the film the
/// phone gets its parts as pictures ([lineImages], [stillImage]).
///
/// The geometry is physical: a video has no reading direction of its own, and
/// is the same for everyone.
class VideoArt {
  /// Lays [timeline] out in [fontFamily].
  VideoArt({
    required this.timeline,
    required this.fontFamily,
    required this.caption,
    this.ink = VideoInk.white,
    this.textScale = 1,
    this.shade = 1,
    this.place = 0,
    this.captionFamily,
    this.framing = _filling,
  }) {
    _caption = _layCaption(caption);
    final style = TextStyle(
      fontFamily: fontFamily,
      fontSize: _size * textScale,
      height: 1.9,
      color: AppPalette.videoInks[ink.index],
      shadows: _shadows,
    );
    TextPainter lay(String text) => TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();
    final widths = <double>[];
    for (final word in timeline.words) {
      final painter = lay(word);
      widths.add(painter.width);
      painter.dispose();
    }
    final gap = lay('ا ا'), none = lay('اا');
    final layout = VideoScreens(
      words: timeline.words,
      widths: widths,
      space: gap.width - none.width,
      width: _textWidth,
      // Lower ones have room for fewer over the caption.
      maxLines: framing.shape == VideoShape.tall ? 3 : 2,
      ayahStarts: timeline.ayahStarts,
    ).screens;
    gap.dispose();
    none.dispose();
    for (final (index, screen) in layout.indexed) {
      // The next words push these out just before they are heard.
      final endMs = index + 1 < layout.length
          ? timeline.starts[layout[index + 1].first.from] - 60.0
          : timeline.totalMs.toDouble();
      final painters = [
        for (final line in screen)
          lay(timeline.words.sublist(line.from, line.to).join(' ')),
      ];
      final height = painters.fold(0.0, (sum, p) => sum + p.height);
      var top = framing.shape == VideoShape.tall
          ? (_height - height) / 2 - 24
          : math.max((_room.top + _captionTop - height) / 2, _room.top);
      // Towards the top of the room, or down to what is written under them,
      // short of touching either.
      final moved = place < 0
          ? top + math.min(_room.top + _above - top, 0) * -place
          : top + math.max(_captionTop - _below - height - top, 0) * place;
      _moved += (moved - top) / layout.length;
      top = moved;
      for (final (i, painter) in painters.indexed) {
        _lines.add((
          words: painter,
          top: top,
          endMs: endMs,
          letters: _lettersOf(painter, screen[i], endMs),
        ));
        top += painter.height;
      }
    }
  }

  /// The words and their times.
  final VideoTimeline timeline;

  /// The font of the ayahs.
  final String fontFamily;

  /// What is written under the ayahs.
  final VideoCaption caption;

  /// The colour of the ayahs.
  final VideoInk ink;

  /// Their size, 1 as the app sets it.
  final double textScale;

  /// How far the background is darkened, 1 as the app sets it.
  final double shade;

  /// Where the words stand: 0 as the app sets them, -1 at the top, 1 right
  /// above the caption.
  final double place;

  /// How far [place] moved the words, on the average of the screens.
  double _moved = 0;

  /// The font of the caption; null for the phone's own.
  final String? captionFamily;

  /// The shape of the video, and how its background stands in it.
  final VideoFraming framing;

  /// Pixels of the video for each unit things are drawn in here.
  static const double _scale = 2;
  double get _width => framing.shape.width / _scale;
  double get _height => framing.shape.height / _scale;

  static const VideoFraming _filling = (
    shape: VideoShape.tall,
    border: VideoBorder.none,
    inner: VideoFrames.inner,
    colour: VideoFrames.colour,
    filter: VideoFilter.none,
  );

  static const double _size = 31;

  /// Where the words may be: all of the video, or inside its border.
  late final RRect _room = framedRoom(Size(_width, _height), framing);

  /// The width of a line: 26 is left at each side, less inside a border, and
  /// more in a wide video, where a longer line is hard to follow.
  double get _textWidth =>
      math.min(_room.width - (framing.border.isFrame ? 24 : 52), 500);

  /// What is left free over words moved to the top, and under words moved to
  /// the bottom.
  static const double _above = 28, _below = 14;

  /// Room around a line for what its letters reach past it.
  static const double _bleed = 16;

  static const List<Shadow> _shadows = [
    Shadow(blurRadius: 9, color: AppPalette.videoShadow),
    Shadow(blurRadius: 2, color: AppPalette.videoShadow),
  ];

  final List<_Line> _lines = [];
  late final List<({TextPainter words, double top})> _caption;

  /// Where the caption starts.
  double _captionTop = 0;

  List<_Letter> _lettersOf(TextPainter painter, WordSpan span, double endMs) {
    final letters = <_Letter>[];
    var at = 0;
    for (var w = span.from; w < span.to; w++) {
      final word = timeline.words[w];
      final rects = <Rect>[];
      var offset = at;
      for (final letter in word.characters) {
        final boxes = painter.getBoxesForSelection(
          TextSelection(
            baseOffset: offset,
            extentOffset: offset + letter.length,
          ),
        );
        offset += letter.length;
        if (boxes.isEmpty) continue;
        final rect = boxes.first.toRect();
        if (rect.width > .5) rects.add(rect);
      }
      at += word.length + 1;
      final start = timeline.starts[w].toDouble();
      final next = w + 1 < timeline.starts.length
          ? timeline.starts[w + 1].toDouble()
          : endMs;
      // A word drawn out is written at the pace of speech, not of the madd.
      final span = math.min(next - start, 900) * .75;
      for (final (i, rect) in rects.indexed) {
        letters.add((
          rect: rect,
          atMs: math.max(start - 80 + span * i / rects.length, 0),
        ));
      }
    }
    return letters;
  }

  List<({TextPainter words, double top})> _layCaption(VideoCaption caption) {
    final lines = <({TextPainter words, double top})>[];
    var top = 0.0;
    void add(String? text, double size, double opacity, {double before = 0}) {
      if (text == null || text.trim().isEmpty) return;
      final painter = TextPainter(
        text: TextSpan(
          text: text.trim(),
          style: TextStyle(
            fontFamily: captionFamily,
            fontSize: size,
            height: 1.4,
            color: AppPalette.videoInk.withValues(alpha: opacity),
            shadows: _shadows,
          ),
        ),
        // Only which way a mixed line runs; each is centred whole.
        textDirection: TextDirection.rtl,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: _textWidth);
      top += before;
      lines.add((words: painter, top: top));
      top += painter.height;
    }

    add(caption.title, 15, .95);
    add(caption.reciter, 12.5, .85);
    add(caption.ownText, 13.5, .95, before: 8);
    add(caption.app, 12, .8, before: 8);
    // Tall, at one place whatever is written; else as low as it goes.
    final lowest = _room.bottom - (framing.border.isFrame ? 14 : 20) - top;
    _captionTop = framing.shape == VideoShape.tall
        ? math.min(_height - 132, lowest)
        : lowest;
    return [
      for (final line in lines)
        (words: line.words, top: line.top + _captionTop),
    ];
  }

  /// Where the shade changes: its dark band goes with the words.
  List<double> _shadeStops() {
    final stops = framing.shape == VideoShape.tall
        ? [0.0, .38, .56, .72, .87, 1.0]
        : [0.0, .2, .5, .62, .8, 1.0];
    final by = _moved / _height;
    stops[1] = (stops[1] + by).clamp(.02, stops[3] - .04);
    stops[2] = (stops[2] + by).clamp(stops[1], stops[3] - .02);
    return stops;
  }

  /// Paints the shade and the caption.
  void _paintStill(Canvas canvas) {
    // A border keeps its colour.
    canvas.drawRRect(
      _room,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, _height), [
          for (final opacity in [.12, .42, .42, .22, .5, .12])
            AppPalette.videoShade.withValues(
              alpha: (opacity * shade).clamp(0, .9),
            ),
        ], _shadeStops()),
    );
    if (framing.border == VideoBorder.glass) {
      // The light on the edge of the glass.
      canvas.drawRRect(
        _room,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = AppPalette.videoInk.withValues(alpha: .45),
      );
    }
    for (final line in _caption) {
      line.words.paint(
        canvas,
        Offset((_width - line.words.width) / 2, line.top),
      );
    }
  }

  /// Paints the video but its background as it is [nowMs] in, on a canvas of
  /// [size].
  void paint(Canvas canvas, Size size, double nowMs) {
    canvas
      ..save()
      ..scale(size.width / _width);
    _paintStill(canvas);
    for (final line in _lines) {
      final shown = VideoMotion.shown(nowMs, line.endMs);
      if (shown <= 0 || line.letters.isEmpty) continue;
      if (nowMs < line.letters.first.atMs) continue;
      _paintLine(canvas, line, nowMs, shown);
    }
    final dark = VideoMotion.dark(nowMs, timeline.totalMs.toDouble());
    if (dark > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, _width, _height),
        Paint()..color = AppPalette.videoShade.withValues(alpha: dark),
      );
    }
    canvas.restore();
  }

  void _paintLine(Canvas canvas, _Line line, double nowMs, double shown) {
    final origin = Offset((_width - line.words.width) / 2, line.top);
    // Letters in their place are painted as one, so their joins are whole.
    final landed = Path();
    var waiting = false;
    for (final letter in line.letters) {
      final settled = VideoMotion.settled(nowMs, letter.atMs);
      final cell = letter.rect.shift(origin);
      final clip = Rect.fromLTRB(
        cell.left - .3,
        cell.top - _bleed,
        cell.right + .3,
        cell.bottom + _bleed,
      );
      if (settled >= 1) {
        landed.addRect(clip);
        continue;
      }
      waiting = true;
      if (settled <= 0) continue;
      canvas
        ..save()
        ..translate(0, -VideoMotion.drop / _scale * (1 - settled))
        ..clipRect(clip)
        ..saveLayer(null, _faded(settled * shown));
      line.words.paint(canvas, origin);
      canvas
        ..restore()
        ..restore();
    }
    canvas.save();
    if (waiting) canvas.clipPath(landed);
    if (shown < 1) canvas.saveLayer(null, _faded(shown));
    line.words.paint(canvas, origin);
    if (shown < 1) canvas.restore();
    canvas.restore();
  }

  static Paint _faded(double opacity) =>
      Paint()..color = AppPalette.videoShade.withValues(alpha: opacity);

  static Future<Uint8List> _png(
    Size size,
    void Function(Canvas canvas) paint,
  ) async {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder)..scale(_scale));
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (size.width * _scale).ceil(),
      (size.height * _scale).ceil(),
    );
    picture.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  /// What stays over the background for the whole video, as a PNG.
  Future<Uint8List> stillImage() => _png(Size(_width, _height), _paintStill);

  /// Each line as a PNG, one after another, with its letters' places in it.
  Stream<
    ({Uint8List png, double left, double top, double endMs, Float64List cells})
  >
  lineImages() async* {
    for (final line in _lines) {
      if (line.letters.isEmpty) continue;
      final width = line.words.width + 2 * _bleed;
      final png = await _png(
        Size(width, line.words.height + 2 * _bleed),
        (canvas) => line.words.paint(canvas, const Offset(_bleed, _bleed)),
      );
      final cells = Float64List(line.letters.length * 5);
      for (final (i, letter) in line.letters.indexed) {
        final rect = letter.rect;
        cells.setAll(i * 5, [
          // Rounded alike, so a letter begins where the one before ends.
          ((rect.left + _bleed) * _scale).roundToDouble(),
          (rect.top * _scale).floorToDouble(),
          ((rect.right + _bleed) * _scale).roundToDouble(),
          ((rect.bottom + 2 * _bleed) * _scale).ceilToDouble(),
          letter.atMs,
        ]);
      }
      yield (
        png: png,
        left: (_width - width) / 2 * _scale,
        top: (line.top - _bleed) * _scale,
        endMs: line.endMs,
        cells: cells,
      );
    }
  }

  /// A moment to stand still at: the first words are all in their place.
  double get restMs {
    if (_lines.isEmpty) return 0;
    final screenEnd = _lines.first.endMs;
    final letters = [
      for (final line in _lines)
        if (line.endMs == screenEnd) ...line.letters,
    ];
    final last = letters.fold(0.0, (at, letter) => math.max(at, letter.atMs));
    return math.min(
      math.max(last + VideoMotion.settleMs, VideoMotion.fadeMs),
      screenEnd - VideoMotion.outMs,
    );
  }

  /// The video at [restMs] over [behind], half as large, as a PNG.
  Future<Uint8List> coverImage(
    ui.Image? behind, [
    VideoView view = const VideoView(),
  ]) => _png(Size(_width / 2, _height / 2), (canvas) {
    final frame = Rect.fromLTWH(0, 0, _width / 2, _height / 2);
    canvas.drawRect(frame, Paint()..color = AppPalette.videoShade);
    if (behind != null) {
      paintFramed(canvas, frame.size, behind, framing, view);
    }
    paint(canvas, frame.size, restMs);
  });

  /// The same drawing laid out apart, for work that goes on when this one is
  /// let go of.
  VideoArt copy() => VideoArt(
    timeline: timeline,
    fontFamily: fontFamily,
    caption: caption,
    ink: ink,
    textScale: textScale,
    shade: shade,
    place: place,
    captionFamily: captionFamily,
    framing: framing,
  );

  /// Lets go of what was laid out.
  void dispose() {
    for (final line in _lines) {
      line.words.dispose();
    }
    for (final line in _caption) {
      line.words.dispose();
    }
  }
}
