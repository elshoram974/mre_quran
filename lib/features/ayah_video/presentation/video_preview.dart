import 'dart:async';
import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_late.dart';
import '../../recitation/application/recitation_controller.dart';
import '../application/ayah_video_providers.dart';
import '../data/preview_sound.dart';
import '../data/video_exporter.dart';
import '../domain/ayah_video.dart';
import 'video_art.dart';

/// The video as it will be: the background moving, the ayahs coming together
/// over it, and the recitation when it is played.
class VideoPreview extends ConsumerStatefulWidget {
  /// Creates the preview.
  const VideoPreview({
    super.key,
    required this.scene,
    required this.film,
    required this.art,
    required this.sound,
    required this.gain,
    required this.waiting,
    required this.making,
  });

  /// What is behind.
  final VideoScene scene;

  /// The film of [scene]; null while it is not on the phone, or when it is a
  /// picture.
  final String? film;

  /// What lies over it; null while the recitation is being got.
  final VideoArt? art;

  /// The file of the sound of nature, or null.
  final String? sound;

  /// How loud [sound] is.
  final double gain;

  /// Whether something is still being got.
  final bool waiting;

  /// Whether the video is being made: the phone's decoder is needed there.
  final bool making;

  @override
  ConsumerState<VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends ConsumerState<VideoPreview>
    with SingleTickerProviderStateMixin {
  // Taken as it opens: they are needed as it closes, when `ref` is gone.
  late final PreviewSound _voice;
  late final VideoExporter _exporter;
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<double> _now = ValueNotifier(0);
  StreamSubscription<bool>? _changes;
  VideoLoop? _loop;
  int _asked = 0;
  bool _playing = false;

  /// Whether it was ever played or moved: until then it stands at a moment
  /// that shows its words.
  bool _begun = false;

  @override
  void initState() {
    super.initState();
    _voice = ref.read(previewSoundProvider);
    _exporter = ref.read(videoExporterProvider);
    _changes = _voice.playingChanges.listen((playing) {
      if (!mounted || playing == _playing) return;
      setState(() => _playing = playing);
      playing ? _ticker.start() : _ticker.stop();
    });
    _open();
    _load();
    _under();
  }

  @override
  void didUpdateWidget(VideoPreview old) {
    super.didUpdateWidget(old);
    if (old.film != widget.film || old.making != widget.making) _open();
    if (old.art?.timeline != widget.art?.timeline) {
      _load();
    } else if (old.art != widget.art) {
      if (!_begun) _rest();
    }
    if (old.sound != widget.sound || old.gain != widget.gain) _under();
    if (widget.making && !old.making) unawaited(_voice.pause());
  }

  @override
  void dispose() {
    _asked++;
    unawaited(_changes?.cancel());
    _ticker.dispose();
    _now.dispose();
    _exporter.closeLoop().ignore();
    super.dispose();
  }

  void _tick(Duration _) => _now.value = _voice.positionMs.toDouble();

  void _rest() => _now.value = widget.art?.restMs ?? 0;

  void _under() => _voice.under(widget.sound, widget.gain).ignore();

  Future<void> _load() async {
    _begun = false;
    _rest();
    unawaited(_voice.pause());
    final timeline = widget.art?.timeline;
    if (timeline != null) await _voice.load(timeline.parts);
  }

  Future<void> _open() async {
    final asked = ++_asked;
    final film = widget.film;
    if (film == null || widget.making) {
      setState(() => _loop = null);
      return;
    }
    VideoLoop? loop;
    try {
      loop = await _exporter.openLoop(film);
    } on VideoExportException {
      // The still stays where the film would move.
    }
    if (mounted && asked == _asked) setState(() => _loop = loop);
  }

  Future<void> _toggle() async {
    if (_playing) return _voice.pause();
    await ref.read(recitationControllerProvider.notifier).pause();
    if (!mounted) return;
    if (!_begun) {
      _begun = true;
      await _voice.seek(0);
    }
    _voice.play();
  }

  void _seek(double ms) {
    _begun = true;
    _now.value = ms;
    unawaited(_voice.seek(ms.round()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final art = widget.art;
    final loop = _loop;
    final ready = art != null && !widget.making;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: VideoArt.aspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusCard),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ExcludeSemantics(child: VideoSceneStill(widget.scene)),
                    if (loop != null)
                      FittedBox(
                        fit: BoxFit.cover,
                        clipBehavior: Clip.hardEdge,
                        child: SizedBox(
                          width: loop.width,
                          height: loop.height,
                          child: Texture(textureId: loop.texture),
                        ),
                      ),
                    if (art != null)
                      Semantics(
                        image: true,
                        label: art.timeline.words.join(' '),
                        child: RepaintBoundary(
                          child: CustomPaint(painter: _ArtPainter(art, _now)),
                        ),
                      ),
                    if (widget.waiting)
                      const AppLate(
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (ready)
                      PositionedDirectional(
                        end: AppTokens.spaceSmall,
                        bottom: AppTokens.spaceSmall,
                        child: IconButton(
                          key: const ValueKey('videoPlay'),
                          style: IconButton.styleFrom(
                            backgroundColor: AppPalette.videoShade.withValues(
                              alpha: AppTokens.inertOpacity,
                            ),
                            foregroundColor: AppPalette.videoInk,
                          ),
                          tooltip: _playing ? l10n.videoPause : l10n.videoPlay,
                          onPressed: _toggle,
                          icon: Icon(
                            _playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: _now,
          builder: (context, now, _) {
            final total = art?.timeline.totalMs.toDouble() ?? 1;
            return Semantics(
              label: l10n.videoPlay,
              child: SliderTheme(
                data: theme.sliderTheme.copyWith(
                  trackHeight: AppTokens.barProgressHeight,
                ),
                child: Slider(
                  value: (_begun ? now : 0).clamp(0, total).toDouble(),
                  max: total,
                  onChanged: ready ? _seek : null,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// The still of [scene]: the app's own of a background, or the person's
/// picture. A film of theirs has none.
class VideoSceneStill extends StatelessWidget {
  /// Creates the still.
  const VideoSceneStill(this.scene, {super.key});

  /// What it shows.
  final VideoScene scene;

  @override
  Widget build(BuildContext context) => switch (scene) {
    OfferedScene(:final id) => Image.asset(
      AppAssets.videoStill(id),
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: _none,
    ),
    OwnScene(:final path, isImage: true) => Image.file(
      File(path),
      fit: BoxFit.cover,
      errorBuilder: _none,
    ),
    OwnScene() => _none(context, '', null),
  };

  static Widget _none(BuildContext context, Object _, StackTrace? _) =>
      const ColoredBox(color: AppPalette.videoShade);
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.art, this.now) : super(repaint: now);

  final VideoArt art;
  final ValueNotifier<double> now;

  @override
  void paint(Canvas canvas, Size size) => art.paint(canvas, size, now.value);

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art;
}
