import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../domain/video_filter.dart';
import '../domain/video_shape.dart';
import '../domain/video_view.dart';

/// The colour of a border; null when it has none of its own. [own] is the
/// ARGB number of a border of one's own colour.
Color? borderColour(VideoBorder border, int own) => switch (border) {
  VideoBorder.custom => Color(own),
  VideoBorder.none || VideoBorder.whole || VideoBorder.glass => null,
  VideoBorder.black => AppPalette.videoShade,
  VideoBorder.white => AppPalette.videoInk,
  VideoBorder.paper => AppPalette.videoPaper,
  VideoBorder.green => AppPalette.videoGreen,
  VideoBorder.night => AppPalette.videoNight,
};

/// Where the ayahs and what is behind them stand in a video [size] large.
RRect framedRoom(Size size, VideoFraming framing) {
  final room = Offset.zero & size;
  if (framing.cut) {
    return RRect.fromRectAndRadius(
      room,
      Radius.circular(size.shortestSide * framing.corner),
    );
  }
  if (!framing.border.isFrame) return RRect.fromRectAndRadius(room, .zero);
  final inner = size * framing.inner;
  return RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: room.center,
      width: inner.width,
      height: inner.height,
    ),
    Radius.circular(size.shortestSide * framing.corner),
  );
}

ui.ImageFilter _glass(Size size) {
  final blur = size.shortestSide * VideoFrames.blur / 2;
  return ui.ImageFilter.blur(
    sigmaX: blur,
    sigmaY: blur,
    tileMode: TileMode.clamp,
  );
}

final Color _dim = AppPalette.videoShade.withValues(alpha: VideoFrames.dim);

/// The colours of [framing] as Flutter takes them; null for as they are.
ColorFilter? videoColours(VideoFraming framing) {
  final m = videoColourMatrix(framing.filter, framing.adjust);
  if (m == null) return null;
  return ColorFilter.matrix([
    for (var row = 0; row < 12; row += 4) ...[
      m[row],
      m[row + 1],
      m[row + 2],
      0,
      m[row + 3] * 255,
    ],
    0,
    0,
    0,
    1,
    0,
  ]);
}

/// Which way [view] leans, as the picture's own sides.
Alignment _towards(VideoView view) => Alignment(view.x, view.y);

/// Shows [child], which is laid out at its own size, in a video of [framing]
/// as the phone's own code will lay it, [view] of it seen.
class VideoFramed extends StatelessWidget {
  /// Frames [child].
  const VideoFramed({
    super.key,
    required this.framing,
    required this.child,
    this.view = const VideoView(),
    this.measure,
  });

  /// How it stands in the video.
  final VideoFraming framing;

  /// Which part of it is seen.
  final VideoView view;

  /// Put on [child] where it is seen sharp, so its own size can be read.
  final GlobalKey? measure;

  /// A picture or a film.
  final Widget child;

  /// [child] filling what it is given, or all of it seen with [BoxFit.contain],
  /// as much larger as [view] says and leaning its way.
  Widget _placed(BoxFit fit, Widget child) => ClipRect(
    child: LayoutBuilder(
      builder: (context, room) {
        final size = room.biggest * view.zoom;
        return OverflowBox(
          alignment: _towards(view),
          minWidth: size.width,
          maxWidth: size.width,
          minHeight: size.height,
          maxHeight: size.height,
          child: FittedBox(
            fit: fit,
            alignment: _towards(view),
            clipBehavior: Clip.hardEdge,
            child: child,
          ),
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colours = videoColours(framing);
    final child = colours == null
        ? this.child
        : ColorFiltered(colorFilter: colours, child: this.child);
    final seen = measure == null
        ? child
        : KeyedSubtree(key: measure, child: child);
    if (framing.cut) {
      // As the file will be: black where the corners are cut off.
      return ColoredBox(
        color: AppPalette.videoShade,
        child: ClipRRect(
          clipper: _Room(framing),
          child: _placed(BoxFit.cover, seen),
        ),
      );
    }
    if (framing.border == VideoBorder.none) return _placed(BoxFit.cover, seen);
    final colour = borderColour(framing.border, framing.colour);
    return LayoutBuilder(
      builder: (context, room) => Stack(
        fit: StackFit.expand,
        children: [
          if (colour != null)
            ColoredBox(color: colour)
          else ...[
            // Behind the glass, all of it whatever is seen in front.
            ClipRect(
              child: ImageFiltered(
                imageFilter: _glass(room.biggest),
                child: FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: child,
                ),
              ),
            ),
            ColoredBox(color: _dim),
          ],
          if (framing.border.isFrame)
            ClipRRect(
              clipper: _Room(framing),
              child: Center(
                child: SizedBox.fromSize(
                  size: room.biggest * framing.inner,
                  child: _placed(BoxFit.cover, seen),
                ),
              ),
            )
          else
            _placed(BoxFit.contain, seen),
        ],
      ),
    );
  }
}

class _Room extends CustomClipper<RRect> {
  const _Room(this.framing);

  final VideoFraming framing;

  @override
  RRect getClip(Size size) => framedRoom(size, framing);

  @override
  bool shouldReclip(_Room old) => old.framing != framing;
}

/// Where a picture [source] large stands in [room], as [VideoFramed] places it.
Rect placedIn(Rect room, Size source, BoxFit fit, VideoView view) {
  final across = room.width / source.width, down = room.height / source.height;
  final scale =
      (fit == BoxFit.contain
          ? math.min(across, down)
          : math.max(across, down)) *
      view.zoom;
  final size = source * scale;
  return Offset(
        room.left + (room.width - size.width) * (1 + view.x) / 2,
        room.top + (room.height - size.height) * (1 + view.y) / 2,
      ) &
      size;
}

/// Paints [image] on [canvas], [size] large, as [VideoFramed] shows it.
void paintFramed(
  Canvas canvas,
  Size size,
  ui.Image image,
  VideoFraming framing, [
  VideoView view = const VideoView(),
]) {
  final room = Offset.zero & size;
  final source = Size(image.width.toDouble(), image.height.toDouble());
  final colour = borderColour(framing.border, framing.colour);
  void draw(Rect room, BoxFit fit, VideoView view) => canvas.drawImageRect(
    image,
    Offset.zero & source,
    placedIn(room, source, fit, view),
    Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = videoColours(framing),
  );
  canvas
    ..save()
    ..clipRect(room);
  if (framing.cut) {
    canvas.drawColor(AppPalette.videoShade, BlendMode.srcOver);
  } else if (colour != null) {
    canvas.drawColor(colour, BlendMode.srcOver);
  } else if (framing.border != VideoBorder.none) {
    canvas.saveLayer(room, Paint()..imageFilter = _glass(size));
    draw(room, BoxFit.cover, const VideoView());
    canvas
      ..restore()
      ..drawColor(_dim, BlendMode.srcOver);
  }
  final inner = framedRoom(size, framing);
  canvas.clipRRect(inner);
  draw(
    inner.outerRect,
    framing.border == VideoBorder.whole ? BoxFit.contain : BoxFit.cover,
    view,
  );
  canvas.restore();
}
