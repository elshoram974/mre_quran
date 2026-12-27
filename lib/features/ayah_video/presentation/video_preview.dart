import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/video_sound.dart';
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
import '../domain/own_clip.dart';
import '../domain/video_shape.dart';
import 'video_art.dart';
import 'video_framed.dart';

/// The video as it will be: the background moving, the ayahs coming together
/// over it, and the recitation when it is played.
class VideoPreview extends ConsumerStatefulWidget {
  /// Creates the preview.
  const VideoPreview({
    super.key,
    required this.scene,
    required this.film,
    required this.art,
    required this.sounds,
    required this.waiting,
    required this.making,
    required this.framing,
    required this.full,
    required this.onFull,
  });

  /// What is behind.
  final VideoScene scene;

  /// The film of [scene]; null while it is not on the phone, or when it is a
  /// picture.
  final String? film;

  /// What lies over it; null while the recitation is being got.
  final VideoArt? art;

  /// The sounds of nature under the recitation.
  final List<NatureSound> sounds;

  /// Whether something is still being got.
  final bool waiting;

  /// Whether the video is being made: the phone's decoder is needed there.
  final bool making;

  /// The shape of the video, and how its background stands in it.
  final VideoFraming framing;

  /// Whether it has the whole screen, and what gives or takes it.
  final bool full;

  /// See [full].
  final VoidCallback onFull;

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

  /// Whether another page is over this one: the phone may have one decoder
  /// only, and that page may need it.
  bool _covered = false;

  /// Which of the person's own clips is shown.
  int _clip = 0;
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

  /// The person's clip shown now; null over one of the app's backgrounds.
  OwnClip? get _own => switch (widget.scene) {
    OwnScene(:final clips) => clips[math.min(_clip, clips.length - 1)],
    OfferedScene() => null,
  };

  /// Shows the clip that is behind the words at this moment.
  void _follow() {
    final scene = widget.scene;
    final clip = scene is OwnScene && _begun ? scene.indexAt(_now.value) : 0;
    if (clip == _clip) return;
    _clip = clip;
    _open();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Off under a page, and on under a sheet.
    final covered = !TickerMode.valuesOf(context).enabled;
    if (covered == _covered) return;
    _covered = covered;
    if (covered) unawaited(_voice.pause());
    _open();
  }

  @override
  void didUpdateWidget(VideoPreview old) {
    super.didUpdateWidget(old);
    if (old.scene != widget.scene) {
      final scene = widget.scene;
      _clip = scene is OwnScene && _begun ? scene.indexAt(_now.value) : 0;
    }
    if (old.scene != widget.scene ||
        old.film != widget.film ||
        old.making != widget.making) {
      _open();
    }
    if (old.art?.timeline != widget.art?.timeline) {
      _load();
    } else if (old.art != widget.art) {
      if (!_begun) _rest();
    }
    if (!listEquals(old.sounds, widget.sounds)) _under();
    if (widget.making && !old.making) unawaited(_voice.pause());
  }

  @override
  void dispose() {
    _asked++;
    unawaited(_changes?.cancel());
    _ticker.dispose();
    _now.dispose();
    final loop = _loop;
    if (loop != null) _exporter.closeLoop(loop.texture).ignore();
    super.dispose();
  }

  void _tick(Duration _) {
    _now.value = _voice.positionMs.toDouble();
    _follow();
  }

  void _rest() => _now.value = widget.art?.restMs ?? 0;

  void _under() => _voice.under(widget.sounds).ignore();

  Future<void> _load() async {
    _begun = false;
    _rest();
    _follow();
    unawaited(_voice.pause());
    final timeline = widget.art?.timeline;
    if (timeline != null) await _voice.load(timeline.parts);
  }

  Future<void> _open() async {
    final asked = ++_asked;
    final own = _own;
    final film = own == null ? widget.film : (own.isImage ? null : own.path);
    // The last texture is closed as the next opens.
    final last = _loop;
    setState(() => _loop = null);
    if (film == null || widget.making || _covered) {
      if (last != null) _exporter.closeLoop(last.texture).ignore();
      return;
    }
    VideoLoop? loop;
    try {
      loop = await _exporter.openLoop(
        film,
        startMs: own != null && own.isCut ? own.startMs : 0,
        endMs: own != null && own.isCut ? own.endMs : 0,
      );
    } on VideoExportException {
      // The still stays where the film would move.
    }
    if (mounted && asked == _asked) {
      setState(() => _loop = loop);
    } else if (loop != null) {
      _exporter.closeLoop(loop.texture).ignore();
    }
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
    _follow();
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
              aspectRatio: widget.framing.shape.aspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusCard),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ExcludeSemantics(
                      child: VideoFramed(
                        framing: widget.framing,
                        child: switch (_own) {
                          final OwnClip clip => VideoClipStill(clip),
                          null => VideoSceneStill(widget.scene),
                        },
                      ),
                    ),
                    if (loop != null)
                      VideoFramed(
                        framing: widget.framing,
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
                    // With the whole screen, anywhere on it plays and pauses.
                    if (widget.full && ready)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        excludeFromSemantics: true,
                        onTap: _toggle,
                      ),
                    if (widget.waiting)
                      const AppLate(
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    PositionedDirectional(
                      end: AppTokens.spaceSmall,
                      top: AppTokens.spaceSmall,
                      child: VideoFullButton(
                        full: widget.full,
                        onPressed: widget.onFull,
                      ),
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

/// Gives a video the whole screen, or takes it back.
class VideoFullButton extends StatelessWidget {
  /// Creates the button.
  const VideoFullButton({
    super.key,
    required this.full,
    required this.onPressed,
  });

  /// Whether the video has the whole screen now.
  final bool full;

  /// Changes it.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('videoFull'),
    style: IconButton.styleFrom(
      backgroundColor: AppPalette.videoShade.withValues(
        alpha: AppTokens.inertOpacity,
      ),
      foregroundColor: AppPalette.videoInk,
    ),
    tooltip: full ? context.l10n.videoFullClose : context.l10n.videoFull,
    onPressed: onPressed,
    icon: Icon(full ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded),
  );
}

/// The still of [scene]: the app's own of a background, or the person's
/// first clip.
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
      errorBuilder: _noStill,
    ),
    OwnScene(:final clips) => VideoClipStill(clips.first),
  };
}

/// One of the person's own: a picture, or a frame of a film.
class VideoClipStill extends ConsumerWidget {
  /// Creates the still of [clip], a film's as it is [atMs] in; its start
  /// when null.
  const VideoClipStill(this.clip, {super.key, this.atMs});

  /// What it shows.
  final OwnClip clip;

  /// The moment of a film.
  final int? atMs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (clip.isImage) {
      return Image.file(
        File(clip.path),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: _noStill,
      );
    }
    final frame = ref
        .watch(filmFrameProvider((path: clip.path, ms: atMs ?? clip.startMs)))
        .value;
    if (frame == null) return _noStill(context, '', null);
    return Image.memory(
      frame,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: _noStill,
    );
  }
}

Widget _noStill(BuildContext context, Object _, StackTrace? _) =>
    const ColoredBox(color: AppPalette.videoShade);

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.art, this.now) : super(repaint: now);

  final VideoArt art;
  final ValueNotifier<double> now;

  @override
  void paint(Canvas canvas, Size size) => art.paint(canvas, size, now.value);

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art;
}
