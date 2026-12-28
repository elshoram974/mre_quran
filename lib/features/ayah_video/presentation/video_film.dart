import 'package:material_ui/material_ui.dart';

import '../data/video_exporter.dart';

/// [film] as it plays, upright and in its own size.
class VideoFilm extends StatelessWidget {
  /// Creates the film.
  const VideoFilm(this.film, {super.key});

  /// What the phone's player opened.
  final VideoLoop film;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: film.width,
    height: film.height,
    child: RotatedBox(
      quarterTurns: film.turns,
      child: Texture(textureId: film.texture),
    ),
  );
}
