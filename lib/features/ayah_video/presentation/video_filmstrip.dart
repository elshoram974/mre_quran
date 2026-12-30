import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../application/timeline_frames.dart';

/// What a stretch of the timeline is filled with.
typedef FilmstripSource = ({
  /// A still, for one of the app's backgrounds whose film is not here.
  ImageProvider? asset,

  /// The picture or the film on the phone.
  String? path,

  /// Whether [path] is a film.
  bool film,

  /// Where the stretch starts in the film.
  int fromMs,

  /// How long the film is when it goes round; 0 when it does not.
  int loopMs,

  /// How fast the film goes.
  double speed,
});

/// A block of the timeline filled with the video's own pictures, one tile
/// after another: a picture again and again, a film as it is at each tile.
/// Only the tiles near what is on the screen are built.
class VideoFilmstrip extends ConsumerWidget {
  /// Creates the strip of a block [width] wide that starts [start] pixels
  /// along the timeline.
  const VideoFilmstrip({
    super.key,
    required this.source,
    required this.start,
    required this.width,
    required this.pixelsPerSecond,
    required this.scroll,
    required this.view,
  });

  /// What it shows.
  final FilmstripSource source;

  /// Where the block starts, from the start of the video.
  final double start;

  /// How wide it is.
  final double width;

  /// How much of the strip is a second.
  final double pixelsPerSecond;

  /// The timeline's scrolling.
  final ScrollController scroll;

  /// How wide what is seen is.
  final double view;

  static const double _tile = AppTokens.timelineClips;

  /// The moments are on a grid, so a little zooming asks for no new frames.
  static int _step(double tileMs) {
    var step = 250;
    while (step * 2 <= tileMs) {
      step *= 2;
    }
    return step;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frames = ref.watch(timelineFramesProvider);
    final path = source.path;
    final count = math.max(1, (width / _tile).ceil());
    final step = _step(_tile / pixelsPerSecond * 1000);
    Widget tile(int i) {
      if (source.asset case final asset?) {
        return Image(
          image: ResizeImage(asset, height: TimelineFrames.side),
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: _plain,
        );
      }
      if (path == null) return _plain(context, '', null);
      if (!source.film) {
        return Image.file(
          File(path),
          fit: BoxFit.cover,
          cacheHeight: TimelineFrames.side,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: _plain,
        );
      }
      var ms =
          source.fromMs +
          (i * _tile / pixelsPerSecond * 1000 * source.speed).round();
      if (source.loopMs > 0) ms %= source.loopMs;
      final frame = frames.frame((path: path, ms: ms - ms % step));
      if (frame == null) return _plain(context, '', null);
      return Image.memory(
        frame,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: _plain,
      );
    }

    return ListenableBuilder(
      listenable: Listenable.merge([scroll, frames]),
      builder: (context, _) {
        // Positions are counted from the start, whichever side that is.
        final offset = scroll.hasClients ? scroll.offset : 0;
        final first = offset - AppTokens.timelineLead - start;
        final from = (first / _tile).floor() - 1;
        final to = ((first + view) / _tile).ceil() + 1;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (var i = math.max(0, from); i < math.min(count, to + 1); i++)
              PositionedDirectional(
                key: ValueKey(i),
                start: i * _tile,
                width: _tile,
                top: 0,
                bottom: 0,
                child: tile(i),
              ),
          ],
        );
      },
    );
  }
}

Widget _plain(BuildContext context, Object _, StackTrace? _) =>
    ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHighest);
