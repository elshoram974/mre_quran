import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_palette.dart';
import '../../mushaf/domain/svg_page.dart';
import '../../mushaf/presentation/mushaf_paint.dart';
import '../../mushaf/presentation/mushaf_ornaments.dart';

import 'package:vector_graphics/vector_graphics.dart' show PictureInfo;

import '../../settings/domain/app_settings.dart';
import '../domain/ayah_video.dart';
import '../domain/mushaf_video.dart';
import '../domain/video_filter.dart';
import '../domain/video_motion.dart';
import '../domain/video_schedule.dart';
import '../domain/video_screens.dart';
import '../domain/video_shape.dart';
import '../domain/video_text.dart';
import '../domain/video_timeline.dart';
import '../domain/video_view.dart';
import 'video_framed.dart';
import 'video_mushaf.dart';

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

/// A written text laid out, where it stands, and whether it has a plate.
typedef _Written = ({
  int index,
  TextPainter? words,
  ui.Image? picture,
  Rect rect,
  bool plate,
  double turn,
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
    List<VideoText> texts = const [],
    Map<String, ui.Image> pictures = const {},
    this.mushaf,
  }) {
    _caption = _layCaption(caption);
    write(texts, pictures);
    // The Mushaf's own page stands in place of ayahs laid out here.
    if (mushaf != null) return;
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

  /// The pages shown in place of the ayahs, over a plain paper; null over a
  /// background.
  final VideoMushaf? mushaf;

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

  /// What the person wrote on the video, repainted as it changes: a finger
  /// moving it leaves the ayahs laid out as they are.
  final ValueNotifier<List<VideoText>> written = ValueNotifier(const []);

  List<_Written> _texts = const [];

  /// The pictures of the person's own that were read, by their files; this
  /// drawing's own copies of them.
  final Map<String, ui.Image> _pictures = {};

  /// Writes [texts] on the video in place of the last. A picture among them is
  /// drawn once it is in [pictures].
  void write(
    List<VideoText> texts, [
    Map<String, ui.Image> pictures = const {},
  ]) {
    var came = false;
    for (final MapEntry(key: path, value: picture) in pictures.entries) {
      if (_pictures.containsKey(path)) continue;
      _pictures[path] = picture.clone();
      came = true;
    }
    if (!came && listEquals(texts, written.value)) return;
    for (final text in _texts) {
      text.words?.dispose();
    }
    _texts = [
      for (final (index, text) in texts.indexed)
        if (text.picture case final path?)
          ?_put(index, text, _pictures[path])
        else if (!text.isEmpty)
          _lay(index, text),
    ];
    written.value = List.unmodifiable(texts);
  }

  /// A picture where it was put; null until it is read.
  _Written? _put(int index, VideoText text, ui.Image? picture) {
    if (picture == null) return null;
    final room = _pictureRoom;
    var width = room.width * _pictureWidth * text.size;
    var height = width * picture.height / picture.width;
    // Whole inside the room, whatever its shape and size.
    final over = math.max(width / room.width, height / room.height);
    if (over > 1) {
      width /= over;
      height /= over;
    }
    return (
      index: index,
      words: null,
      picture: picture,
      rect: _held(room, text, Size(width, height)),
      plate: false,
      turn: text.angle * math.pi / 180,
    );
  }

  /// Where something of [size] stands with its middle where [text] was put,
  /// held whole inside [room].
  static Rect _held(Rect room, VideoText text, Size size) {
    double at(double put, double start, double length, double of) =>
        of >= length
        ? start + (length - of) / 2
        : (start + length * put - of / 2).clamp(start, start + length - of);
    return Rect.fromLTWH(
      at(text.x, room.left, room.width, size.width),
      at(text.y, room.top, room.height, size.height),
      size.width,
      size.height,
    );
  }

  _Written _lay(int index, VideoText text) {
    final room = _textRoom;
    var fontSize = _textSize * text.size;
    final colour = Color(text.colour);
    // Dark letters are lifted by a light shadow.
    final shade = colour.computeLuminance() < .2
        ? AppPalette.videoInk
        : AppPalette.videoShadow;
    TextPainter lay() => TextPainter(
      text: TextSpan(
        text: text.text.trim(),
        style: TextStyle(
          fontFamily: text.font.family ?? captionFamily,
          fontWeight: text.bold ? FontWeight.w700 : FontWeight.w400,
          fontSize: fontSize,
          height: 1.5,
          color: colour,
          shadows: switch (text.shadow) {
            VideoTextShadow.soft => [
              Shadow(blurRadius: 9, color: shade),
              Shadow(blurRadius: 2, color: shade),
            ],
            VideoTextShadow.strong => [
              Shadow(offset: const Offset(2, 2.5), color: shade),
              Shadow(blurRadius: 6, color: shade),
            ],
            VideoTextShadow.none || VideoTextShadow.box => null,
          },
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: _directionOf(text.text),
      maxLines: 6,
      ellipsis: '…',
    )..layout(maxWidth: _textWidth);
    var words = lay();
    // Never taller than the room: a long text asked large is written smaller.
    while (words.height > room.height && fontSize > _textSize * .5) {
      words.dispose();
      fontSize *= .9;
      words = lay();
    }
    return (
      index: index,
      words: words,
      picture: null,
      rect: _held(room, text, words.size),
      plate: text.shadow == VideoTextShadow.box,
      turn: text.angle * math.pi / 180,
    );
  }

  /// The way a text runs, by its first letter that has one.
  static TextDirection _directionOf(String text) {
    final first = RegExp(r'[A-Za-z\u0591-\u08FF\uFB1D-\uFEFC]')
        .stringMatch(text);
    return first != null && first.codeUnitAt(0) < 128
        ? TextDirection.ltr
        : TextDirection.rtl;
  }

  /// Which of [written] is under [point] of a canvas of [size], the last
  /// painted first; null for none.
  int? textAt(Offset point, Size size) {
    final at = point * (_width / size.width);
    for (final text in _texts.reversed) {
      // The point as it stands against the text before it was tilted.
      final from = at - text.rect.center;
      final (sin, cos) = (math.sin(-text.turn), math.cos(-text.turn));
      final level =
          text.rect.center +
          Offset(from.dx * cos - from.dy * sin, from.dx * sin + from.dy * cos);
      if (text.rect.inflate(_reach).contains(level)) return text.index;
    }
    return null;
  }

  /// Where the text [index] stands on a canvas of [size]; null when nothing
  /// of it is written.
  Rect? textRect(int index, Size size) {
    final by = size.width / _width;
    for (final text in _texts) {
      if (text.index != index) continue;
      final rect = text.rect;
      return Rect.fromLTRB(
        rect.left * by,
        rect.top * by,
        rect.right * by,
        rect.bottom * by,
      );
    }
    return null;
  }

  /// [text] with its middle moved [by] on a canvas of [size], from where it
  /// stands.
  VideoText moved(int index, VideoText text, Offset by, Size size) {
    final rect = textRect(index, size);
    if (rect == null) return text;
    final scale = size.width / _width;
    final room = text.picture == null ? _textRoom : _pictureRoom;
    final to = (rect.center + by) / scale;
    return text.copyWith(
      x: (to.dx - room.left) / room.width,
      y: (to.dy - room.top) / room.height,
    );
  }

  /// Where written texts are held: the room, short of its edges.
  Rect get _textRoom =>
      _room.outerRect.deflate(framing.border.isFrame ? 6 : 10);

  /// Where pictures are held: as texts, and above the caption, so what the
  /// video is of and the app's name are never covered.
  Rect get _pictureRoom {
    final room = _textRoom;
    return Rect.fromLTRB(
      room.left,
      room.top,
      room.right,
      math.min(room.bottom, _captionTop - _below),
    );
  }

  /// How wide a picture is as it is first put, of its room.
  static const double _pictureWidth = .4;

  static const double _textSize = 18;

  /// How far off a text a finger still takes it.
  static const double _reach = 14;

  /// Pixels of the video for each unit things are drawn in here.
  static const double _scale = 2;
  double get _width => framing.shape.width / _scale;
  double get _height => framing.shape.height / _scale;

  static const VideoFraming _filling = (
    shape: VideoShape.tall,
    border: VideoBorder.none,
    inner: VideoFrames.inner,
    corner: 0,
    colour: VideoFrames.colour,
    filter: VideoFilter.none,
    adjust: noAdjust,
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
            color: (mushaf == null ? AppPalette.videoInk : _scriptColour)
                .withValues(alpha: opacity),
            shadows: mushaf == null ? _shadows : null,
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
    // A page of the Mushaf takes all the room over it that it can.
    _captionTop = framing.shape == VideoShape.tall && mushaf == null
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

  /// Darkens the background where words stand on it.
  void _paintShade(Canvas canvas) {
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
  }

  /// Paints the shade and the caption.
  void _paintStill(Canvas canvas) {
    // A page of the Mushaf is read as it is.
    if (mushaf == null) {
      _paintShade(canvas);
    }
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
    for (final text in _texts) {
      // Pictures, and texts written for a while, are laid over, not part of
      // what stays.
      if (!_over(text)) _paintText(canvas, text);
    }
  }

  void _paintText(Canvas canvas, _Written text) {
    canvas.save();
    if (text.turn != 0) {
      // About its own middle.
      final middle = text.rect.center;
      canvas
        ..translate(middle.dx, middle.dy)
        ..rotate(text.turn)
        ..translate(-middle.dx, -middle.dy);
    }
    if (text.plate) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            text.rect.left - 10,
            text.rect.top - 4,
            text.rect.right + 10,
            text.rect.bottom + 4,
          ),
          const Radius.circular(8),
        ),
        Paint()..color = AppPalette.videoShade.withValues(alpha: .55),
      );
    }
    final picture = text.picture;
    if (picture != null) {
      canvas.drawImageRect(
        picture,
        Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
        text.rect,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    text.words?.paint(canvas, text.rect.topLeft);
    canvas.restore();
  }

  /// Whether [text] is laid over the ayahs.
  bool _over(_Written text) {
    final put = written.value[text.index];
    return put.timed || put.picture != null;
  }

  /// When [text], which is timed, is seen.
  LayerTime timeOf(VideoText text) {
    final total = timeline.totalMs;
    final from = (text.fromMs ?? 0).clamp(0, total);
    final to = (text.toMs ?? total).clamp(from, total);
    final fade = math.min(VideoText.fadeMs, (to - from) ~/ 2);
    return LayerTime(
      startMs: from,
      endMs: to,
      inMs: from == 0 ? 0 : fade,
      outMs: to == total ? 0 : fade,
    );
  }

  /// The [index]th of [written] alone on a clear picture as large as the
  /// video; null when nothing of it is drawn.
  Future<Uint8List?> textImage(int index) async {
    final text = _texts.where((text) => text.index == index).firstOrNull;
    if (text == null) return null;
    return _png(Size(_width, _height), (canvas) => _paintText(canvas, text));
  }

  /// [image] as it stands behind the words, [view] of it seen, as large as
  /// the video.
  Future<Uint8List> behindImage(ui.Image image, VideoView view) async {
    final size = Size(
      framing.shape.width.toDouble(),
      framing.shape.height.toDouble(),
    );
    final recorder = ui.PictureRecorder();
    paintFramed(Canvas(recorder), size, image, framing, view);
    final picture = recorder.endRecording();
    final drawn = await picture.toImage(
      framing.shape.width,
      framing.shape.height,
    );
    picture.dispose();
    final data = await drawn.toByteData(format: ui.ImageByteFormat.png);
    drawn.dispose();
    return data!.buffer.asUint8List();
  }

  /// Paints the video but its background as it is [nowMs] in, on a canvas of
  /// [size]. Without [dimmed] the dark it comes in and goes out with is left
  /// off, so what is stood on to be edited is seen.
  void paint(
    Canvas canvas,
    Size size,
    double nowMs, {
    bool allTexts = false,
    bool dimmed = true,
  }) {
    canvas
      ..save()
      ..scale(size.width / _width);
    _paintMushaf(canvas, nowMs);
    _paintStill(canvas);
    for (final line in _lines) {
      final shown = VideoMotion.shown(nowMs, line.endMs);
      if (shown <= 0 || line.letters.isEmpty) continue;
      if (nowMs < line.letters.first.atMs) continue;
      _paintLine(canvas, line, nowMs, shown);
    }
    for (final text in _texts) {
      if (!_over(text)) continue;
      final alpha = allTexts
          ? 1.0
          : timeOf(written.value[text.index]).lookAt(nowMs)?.alpha;
      if (alpha == null || alpha <= 0) continue;
      if (alpha < 1) canvas.saveLayer(null, _faded(alpha));
      _paintText(canvas, text);
      if (alpha < 1) canvas.restore();
    }
    final dark = dimmed
        ? VideoMotion.dark(nowMs, timeline.totalMs.toDouble())
        : 0.0;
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

  Color get _scriptColour => Color(mushaf!.scene.ink);

  /// Room over the page for its surah and juz, and under it for its number.
  static const double _head = 34, _foot = 24;

  /// Where the page [page] stands: whole, between the top and the caption.
  Rect _sheetRect(SvgPagePicture page) {
    final content = page.layout.content;
    final (width, height) = (pageBoxWidth(content), pageBoxHeight(content));
    final top = _room.top + _head;
    final room = _captionTop - _foot - top;
    final scale = math.min((_room.width - 16) / width, room / height);
    return Rect.fromLTWH(
      _room.center.dx - width * scale / 2,
      top + (room - height * scale) / 2,
      width * scale,
      height * scale,
    );
  }

  final Map<int, ui.Picture> _sheets = {};

  /// Page [number] as printed: its surah frames, script and ayah marks, and
  /// what its margins say. Recorded once.
  ui.Picture _sheet(int number) => _sheets[number] ??= () {
    final look = mushaf!;
    final sheet = look.sheets[number]!;
    final rect = _sheetRect(sheet.page);
    final content = sheet.page.layout.content;
    final scale = rect.width / pageBoxWidth(content);
    final accent = Color(look.scene.accent);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (final title in sheet.page.titles) {
      final (:box, :nameWidth) = surahTitleFrame(title, sheet.page.layout);
      canvas
        ..save()
        ..translate(
          rect.left + (box.left - content.left) * scale,
          rect.top + (box.top - content.top) * scale,
        );
      SurahFramePainter(
        style:
            SurahFrameStyle.values.asNameMap()[look.scene.frame] ??
            SurahFrameStyle.cartouche,
        nameWidth: nameWidth * scale,
        paper: Color(look.scene.paper),
        band: accent.withValues(alpha: 0.12),
        stroke: accent.withValues(alpha: 0.85),
      ).paint(
        canvas,
        Size(pageBoxWidth(box) * scale, pageBoxHeight(box) * scale),
      );
      canvas.restore();
    }
    void layer(PictureInfo drawn, Color colour) {
      canvas
        ..saveLayer(
          rect,
          Paint()..colorFilter = ColorFilter.mode(colour, BlendMode.srcIn),
        )
        ..translate(rect.left, rect.top)
        ..scale(rect.width / drawn.size.width, rect.height / drawn.size.height)
        ..drawPicture(drawn.picture)
        ..restore();
    }

    layer(sheet.ink, _scriptColour);
    layer(sheet.marks, accent);
    final margin = look.margins[number]!;
    // As the printed page: the surah at the right, the juz at the left and
    // the number in the middle below, whatever the app's language.
    void write(String text, double Function(double width) at, double top) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: captionFamily,
            fontSize: 12,
            color: accent,
          ),
        ),
        textDirection: TextDirection.rtl,
        maxLines: 1,
      )..layout();
      painter
        ..paint(canvas, Offset(at(painter.width), top))
        ..dispose();
    }

    write(margin.surah, (width) => rect.right - width, rect.top - 22);
    write(margin.juz, (_) => rect.left, rect.top - 22);
    write(
      margin.number,
      (width) => rect.center.dx - width / 2,
      rect.bottom + 4,
    );
    return recorder.endRecording();
  }();

  /// The wash over the ayah of [at] on its page; null when the page does not
  /// show where it is.
  (Path, Paint)? _wash(({AyahSpan span, int page}) at) {
    final sheet = mushaf!.sheets[at.page];
    final region = sheet?.page.layout.regionOf(at.span.ref);
    if (sheet == null || region == null) return null;
    final rect = _sheetRect(sheet.page);
    final content = sheet.page.layout.content;
    return (
      regionPath(
        region,
        scale: rect.width / pageBoxWidth(content),
        origin: (x: content.left, y: content.top),
      ).shift(rect.topLeft),
      Paint()..color = Color(mushaf!.scene.highlight),
    );
  }

  /// The page last drawn, as a picture: its thousand outlines are not drawn
  /// again for every frame.
  (int, ui.Image)? _shown;

  /// Paints the paper, the ayah heard at [nowMs] and the page it is on.
  void _paintMushaf(Canvas canvas, double nowMs) {
    final look = mushaf;
    if (look == null) return;
    final frame = Rect.fromLTWH(0, 0, _width, _height);
    canvas.drawRect(frame, Paint()..color = Color(look.scene.paper));
    if (look.spans.isEmpty) return;
    var at = look.spans.first;
    for (final next in look.spans) {
      if (next.span.startMs <= nowMs) {
        at = next;
      }
    }
    if (!look.sheets.containsKey(at.page)) return;
    if (_wash(at) case (final path, final paint)) canvas.drawPath(path, paint);
    var shown = _shown;
    if (shown == null || shown.$1 != at.page) {
      shown?.$2.dispose();
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..scale(_scale)
        ..drawPicture(_sheet(at.page));
      final picture = recorder.endRecording();
      shown = _shown = (
        at.page,
        picture.toImageSync(framing.shape.width, framing.shape.height),
      );
      picture.dispose();
    }
    canvas.drawImageRect(
      shown.$2,
      Offset.zero & Size(shown.$2.width.toDouble(), shown.$2.height.toDouble()),
      frame,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// The pages as pictures for the film, each as large as the video: first the
  /// wash of each ayah while it is heard, then each page over them while its
  /// ayahs are.
  Stream<({Uint8List png, LayerTime time})> mushafLayers() async* {
    final look = mushaf;
    if (look == null) return;
    final size = Size(_width, _height);
    for (final at in look.spans) {
      if (at.span.endMs <= at.span.startMs) continue;
      final wash = _wash(at);
      if (wash == null) continue;
      yield (
        png: await _png(size, (canvas) => canvas.drawPath(wash.$1, wash.$2)),
        time: LayerTime(startMs: at.span.startMs, endMs: at.span.endMs),
      );
    }
    final pages = <int, (int, int)>{};
    for (final (:span, :page) in look.spans) {
      pages[page] = (pages[page]?.$1 ?? span.startMs, span.endMs);
    }
    for (final MapEntry(key: page, value: (from, to)) in pages.entries) {
      if (to <= from || !look.sheets.containsKey(page)) continue;
      yield (
        png: await _png(size, (canvas) => canvas.drawPicture(_sheet(page))),
        time: LayerTime(startMs: from, endMs: to),
      );
    }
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
    if (mushaf != null) {
      return math.min(VideoMotion.fadeMs, timeline.totalMs).toDouble();
    }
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
    canvas.drawRect(
      frame,
      Paint()
        ..color = mushaf == null
            ? AppPalette.videoShade
            : Color(mushaf!.scene.paper),
    );
    if (behind != null) {
      paintFramed(canvas, frame.size, behind, framing, view);
    }
    paint(canvas, frame.size, restMs, allTexts: true);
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
    texts: written.value,
    pictures: _pictures,
    mushaf: mushaf,
  );

  /// Lets go of what was laid out.
  void dispose() {
    for (final line in _lines) {
      line.words.dispose();
    }
    for (final line in _caption) {
      line.words.dispose();
    }
    for (final text in _texts) {
      text.words?.dispose();
    }
    for (final picture in _pictures.values) {
      picture.dispose();
    }
    for (final sheet in _sheets.values) {
      sheet.dispose();
    }
    _shown?.$2.dispose();
    written.dispose();
  }
}
