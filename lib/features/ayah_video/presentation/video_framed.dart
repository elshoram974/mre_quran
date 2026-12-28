import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../domain/video_shape.dart';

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
  if (!framing.border.isFrame) return RRect.fromRectAndRadius(room, .zero);
  final inner = size * framing.inner;
  return RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: room.center,
      width: inner.width,
      height: inner.height,
    ),
    Radius.circular(size.shortestSide * VideoFrames.corner),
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

/// Shows [child], which is laid out at its own size, in a video of [framing]
/// as the phone's own code will lay it.
class VideoFramed extends StatelessWidget {
  /// Frames [child].
  const VideoFramed({super.key, required this.framing, required this.child});

  /// How it stands in the video.
  final VideoFraming framing;

  /// A picture or a film.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final filling = FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: child,
    );
    if (framing.border == VideoBorder.none) return filling;
    final colour = borderColour(framing.border, framing.colour);
    return LayoutBuilder(
      builder: (context, room) => Stack(
        fit: StackFit.expand,
        children: [
          if (colour != null)
            ColoredBox(color: colour)
          else ...[
            ClipRect(
              child: ImageFiltered(
                imageFilter: _glass(room.biggest),
                child: filling,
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
                  child: filling,
                ),
              ),
            )
          else
            FittedBox(child: child),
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

/// Paints [image] on [canvas], [size] large, as [VideoFramed] shows it.
void paintFramed(
  Canvas canvas,
  Size size,
  ui.Image image,
  VideoFraming framing,
) {
  final room = Offset.zero & size;
  final colour = borderColour(framing.border, framing.colour);
  void draw(Rect rect, BoxFit fit) =>
      paintImage(canvas: canvas, rect: rect, image: image, fit: fit);
  canvas
    ..save()
    ..clipRect(room);
  if (colour != null) {
    canvas.drawColor(colour, BlendMode.srcOver);
  } else if (framing.border != VideoBorder.none) {
    canvas.saveLayer(room, Paint()..imageFilter = _glass(size));
    draw(room, BoxFit.cover);
    canvas
      ..restore()
      ..drawColor(_dim, BlendMode.srcOver);
  }
  final inner = framedRoom(size, framing);
  canvas.clipRRect(inner);
  draw(
    inner.outerRect,
    framing.border == VideoBorder.whole ? BoxFit.contain : BoxFit.cover,
  );
  canvas.restore();
}
