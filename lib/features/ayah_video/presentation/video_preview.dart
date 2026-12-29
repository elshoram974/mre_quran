import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/clock_text.dart';
import '../../../core/widgets/app_late.dart';
import '../../recitation/application/recitation_controller.dart';
import '../../recitation/application/recitation_providers.dart';
import '../../recitation/domain/recitation_prefs.dart';
import '../../recitation/presentation/player_controls.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_video_providers.dart';
import '../data/preview_sound.dart';
import '../data/video_exporter.dart';
import '../domain/ayah_video.dart';
import '../domain/own_clip.dart';
import '../domain/video_schedule.dart';
import '../domain/video_shape.dart';
import '../domain/video_sound.dart';
import '../domain/video_text.dart';
import '../domain/video_view.dart';
import 'video_art.dart';
import 'video_film.dart';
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
    this.filmGain = 0,
    required this.waiting,
    required this.more,
    required this.loaded,
    required this.making,
    required this.framing,
    required this.onView,
    required this.onText,
    required this.onTextTap,
    required this.full,
    required this.onFull,
    required this.playhead,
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

  /// What the sound of the person's own film is multiplied by; 0 for none.
  final double filmGain;

  /// Whether something is still being got.
  final bool waiting;

  /// Whether ayahs are still to come after those of [art].
  final bool more;

  /// How much of what is waited for has come, 0 to 1; null when not known.
  final double? loaded;

  /// Whether the video is being made: the phone's decoder is needed there.
  final bool making;

  /// The shape of the video, and how its background stands in it.
  final VideoFraming framing;

  /// Keeps the part seen of what is behind, moved or enlarged by hand, of
  /// the person's own clip it is (0 for one of the app's backgrounds).
  final void Function(int clip, VideoView view) onView;

  /// Keeps a written text where a finger left it, or as large.
  final void Function(int index, VideoText text) onText;

  /// Opens a written text that was tapped.
  final ValueChanged<int> onTextTap;

  /// Whether it has the whole screen, and what gives or takes it.
  final bool full;

  /// See [full].
  final VoidCallback onFull;

  /// Where the video is, for the timeline, which also moves it.
  final VideoPlayhead playhead;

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

  /// The part seen while fingers are on the video, and as they came down.
  VideoView? _moved;
  double _zoomFrom = 1;

  /// The written text under the fingers, and as they took it.
  int? _held;
  VideoText? _heldText;
  double _sizeFrom = 1;
  double _angleFrom = 0;

  /// Where the first finger came down: by the time a drag is told from a tap
  /// it has moved well off a small text.
  Offset _down = Offset.zero;
  int _fingers = 0;

  /// The picture or film behind, as it is laid out sharp.
  final GlobalKey _seen = GlobalKey();

  /// Whether a film is being opened.
  bool _opening = false;

  /// What [_open] last opened. Kept: by the time the widget changes, the clip
  /// shown may be another of the new scene's.
  (String?, int, int, double)? _opened;

  VideoView get _view => _moved ?? widget.scene.viewOf(_clip);

  /// What is opened for [scene] now: its file and the part of it played.
  (String?, int, int, double) _source(VideoScene scene, String? film) {
    if (scene case OwnScene(:final clips)) {
      final own = clips[math.min(_clip, clips.length - 1)];
      return own.isImage
          ? (null, 0, 0, 1)
          : (
              own.path,
              own.isCut ? own.startMs : 0,
              own.isCut ? own.endMs : 0,
              own.speed,
            );
    }
    return (film, 0, 0, 1);
  }

  bool _playing = false;

  /// Whether it was ever played or moved: until then it stands at a moment
  /// that shows its words.
  bool _begun = false;

  @override
  void initState() {
    super.initState();
    // Listened to, not only read: a provider nobody listens to is let go after
    // a moment, and its player with it, and play would do nothing.
    _voice = ref.listenManual(previewSoundProvider, (_, _) {}).read();
    _now.addListener(_tell);
    widget.playhead
      .._seek = (ms) {
        if (widget.art != null) _seek(ms);
      }
      .._pause = () {
        if (_playing) unawaited(_voice.pause());
      };
    _exporter = ref.read(videoExporterProvider);
    _changes = _voice.playingChanges.listen((playing) {
      if (!mounted || playing == _playing) return;
      setState(() => _playing = playing);
      playing ? _ticker.start() : _ticker.stop();
      // Heard to its end it rests on its words again, not on the dark it
      // ends in.
      final total = widget.art?.timeline.totalMs;
      if (!playing && total != null && !widget.more) {
        if (_voice.positionMs >= total - 100) {
          _begun = false;
          _rest();
          _follow();
        }
      }
      _film();
    });
    _open();
    _load();
    _under();
  }

  /// The person's clip shown now; null over one of the app's backgrounds.
  OwnClip? get _own => switch (widget.scene) {
    OwnScene(:final clips) => clips[math.min(_clip, clips.length - 1)],
    OfferedScene() || MushafScene() => null,
  };

  /// Shows the clip that is behind the words at this moment.
  void _follow() {
    final scene = widget.scene;
    final clip = scene is OwnScene && _begun ? scene.indexAt(_now.value) : 0;
    if (clip == _clip) return;
    _clip = clip;
    _moved = null;
    _open();
    _under();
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
    // Not for what only moves it: the decoder would be closed and opened at
    // every step.
    final arrived =
        _loop != null &&
        old.scene == widget.scene &&
        widget.film != null &&
        (_opened?.$1?.startsWith('https:') ?? false);
    if (!arrived && _source(widget.scene, widget.film) != _opened ||
        old.making != widget.making) {
      _open();
    }
    final was = old.art?.timeline.parts;
    final parts = widget.art?.timeline.parts;
    if (old.art?.timeline != widget.art?.timeline || old.more != widget.more) {
      // More of the same: it plays on. Anything else starts again.
      if (was != null &&
          parts != null &&
          parts.length >= was.length &&
          listEquals(was, parts.sublist(0, was.length))) {
        unawaited(_voice.extend(parts, more: widget.more));
        if (!_begun) _rest();
      } else {
        _load();
      }
    } else if (old.art != widget.art) {
      if (!_begun) _rest();
    }
    if (!listEquals(old.sounds, widget.sounds) ||
        old.filmGain != widget.filmGain ||
        old.scene != widget.scene) {
      _under();
    }
    if (widget.making && !old.making) unawaited(_voice.pause());
  }

  @override
  void dispose() {
    _asked++;
    widget.playhead
      .._seek = null
      .._pause = null;
    unawaited(_changes?.cancel());
    _ticker.dispose();
    _now.dispose();
    final loop = _loop;
    if (loop != null) _exporter.closeLoop(loop.texture).ignore();
    super.dispose();
  }

  /// Tells the timeline, after the frame where one is being built.
  void _tell() {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.playhead.value = _now.value;
      });
    } else {
      widget.playhead.value = _now.value;
    }
  }

  void _tick(Duration _) {
    _now.value = _voice.positionMs.toDouble();
    _follow();
  }

  void _rest() => _now.value = widget.art?.restMs ?? 0;

  /// The film behind goes and stops with the voice. Before the first play it
  /// goes by itself, so a background is seen moving as it is chosen.
  void _film() {
    if (_loop != null) _exporter.playVideo(!_begun || _playing).ignore();
  }

  void _under() {
    final (path, startMs, endMs, speed) = _source(widget.scene, null);
    _voice
        .under(
          widget.sounds,
          film: path == null
              ? null
              : (
                  path: path,
                  startMs: startMs,
                  endMs: endMs,
                  gain: widget.filmGain,
                  speed: speed,
                ),
        )
        .ignore();
  }

  Future<void> _load() async {
    _begun = false;
    _rest();
    _follow();
    _film();
    unawaited(_voice.pause());
    final timeline = widget.art?.timeline;
    if (timeline == null) return;
    try {
      await _voice.load(timeline.parts, more: widget.more);
    } on Object catch (error, stack) {
      AppLogger.recovered(error, stack, 'A video could not be heard');
    }
  }

  Future<void> _open() async {
    final asked = ++_asked;
    final source = _opened = _source(widget.scene, widget.film);
    final (film, startMs, endMs, speed) = source;
    // The last texture is closed as the next opens.
    final last = _loop;
    setState(() {
      _loop = null;
      _opening = film != null && !widget.making && !_covered;
    });
    if (film == null || widget.making || _covered) {
      if (last != null) _exporter.closeLoop(last.texture).ignore();
      return;
    }
    VideoLoop? loop;
    try {
      loop = await _exporter.openLoop(
        film,
        startMs: startMs,
        endMs: endMs,
        speed: speed,
      );
    } on VideoExportException {
      // The still stays where the film would move.
    }
    if (mounted && asked == _asked) {
      setState(() {
        _loop = loop;
        _opening = false;
      });
      _film();
    } else if (loop != null) {
      _exporter.closeLoop(loop.texture).ignore();
    }
  }

  void _grab(ScaleStartDetails details, Size canvas) {
    _zoomFrom = _view.zoom;
    final art = widget.art;
    final held = _held = art?.textAt(_down, canvas);
    if (held == null) return;
    _heldText = art!.written.value[held];
    _sizeFrom = _heldText!.size;
    _angleFrom = _heldText!.angle;
  }

  /// Writes the held text where the fingers have it.
  void _carry(ScaleUpdateDetails details, Size canvas, int held) {
    final art = widget.art;
    final text = _heldText;
    if (art == null || text == null || held >= art.written.value.length) return;
    // Turned by two fingers as they turn, and level again when nearly so.
    // One finger only drags, and leaves a tilt as it was set.
    final turned = _angleFrom + details.rotation * 180 / math.pi;
    final angle = details.pointerCount < 2
        ? text.angle
        : (turned.abs() < 4 ? 0.0 : turned);
    final next = art.moved(
      held,
      text.copyWith(size: _sizeFrom * details.scale, angle: angle),
      details.focalPointDelta,
      canvas,
    );
    _heldText = next;
    art.write([...art.written.value]..[held] = next);
  }

  /// Moves what is behind with the fingers, and enlarges it between them.
  void _drag(ScaleUpdateDetails details, Size canvas) {
    final held = _held;
    if (held != null) return _carry(details, canvas, held);
    final was = _view;
    final zoom = (_zoomFrom * details.scale).clamp(1.0, VideoView.most);
    final loop = _loop;
    final box = _seen.currentContext?.findRenderObject();
    final source = loop != null
        ? Size(loop.width, loop.height)
        : (box is RenderBox && box.hasSize ? box.size : Size.zero);
    if (source.isEmpty) return;
    final framing = widget.framing;
    final room = framing.border == VideoBorder.whole
        ? Offset.zero & canvas
        : framedRoom(canvas, framing).outerRect;
    final shown = placedIn(
      room,
      source,
      framing.border == VideoBorder.whole ? BoxFit.contain : BoxFit.cover,
      VideoView(zoom: zoom),
    ).size;
    // How far what does not fit, or what is left free, lets it go.
    double lean(double at, double by, double spare) =>
        spare.abs() < 1 ? at : at + 2 * by / spare;
    setState(
      () => _moved = VideoView(
        zoom: zoom,
        x: lean(was.x, details.focalPointDelta.dx, room.width - shown.width),
        y: lean(was.y, details.focalPointDelta.dy, room.height - shown.height),
      ).kept,
    );
  }

  void _drop(ScaleEndDetails _) {
    final held = _held;
    if (held != null) {
      final text = _heldText;
      _held = _heldText = null;
      if (text != null) widget.onText(held, text);
      return;
    }
    final view = _moved;
    if (view == null) return;
    widget.onView(_clip, view);
    setState(() => _moved = null);
  }

  Future<void> _toggle() async {
    if (_playing) return _voice.pause();
    // Neither is waited for: nothing may keep the video from playing.
    unawaited(ref.read(recitationControllerProvider.notifier).pause());
    if (!_begun) {
      _begun = true;
      unawaited(_voice.seek(0));
    }
    _voice.play();
  }

  void _skip(int ms) {
    final total = widget.art!.timeline.totalMs.toDouble();
    _seek(math.min(math.max((_begun ? _now.value : 0.0) + ms, 0), total));
  }

  void _seek(double ms) {
    _begun = true;
    _now.value = ms;
    _follow();
    unawaited(_voice.seek(ms.round()));
  }

  @override
  Widget build(BuildContext context) {
    final raised = (widget.art?.place ?? 0) < 0;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final art = widget.art;
    final loop = _loop;
    final ready = art != null && !widget.making;
    final seconds = ref.watch(
      recitationPrefsProvider.select(
        (p) => p.value?.skipSeconds ?? RecitationPrefs.defaultSkipSeconds,
      ),
    );
    final digits = ref.watch(displayDigitsFormatterProvider);
    Widget skip({required bool forward}) => IconButton(
      key: ValueKey(forward ? 'videoForward' : 'videoBack'),
      tooltip: forward
          ? l10n.playerSkipForward(seconds, digits('$seconds'))
          : l10n.playerSkipBack(seconds, digits('$seconds')),
      onPressed: ready
          ? () => _skip((forward ? seconds : -seconds) * 1000)
          : null,
      icon: PlayerSkipIcon(forward: forward, label: digits('$seconds')),
    );
    return Column(
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: widget.framing.shape.aspectRatio,
              // Square corners, as the video is made.
              child: ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ExcludeSemantics(
                      child: VideoFramed(
                        framing: widget.framing,
                        view: _view,
                        measure: _seen,
                        child: switch (_own) {
                          final OwnClip clip => VideoClipStill(clip),
                          null => VideoSceneStill(widget.scene),
                        },
                      ),
                    ),
                    if (loop != null)
                      VideoFramed(
                        framing: widget.framing,
                        view: _view,
                        child: VideoFilm(loop),
                      ),
                    // The last of the clip before, as the next comes.
                    if (art != null && _begun)
                      if (widget.scene case OwnScene(:final clips))
                        IgnorePointer(
                          child: ExcludeSemantics(
                            child: _Changes(
                              clips: clips,
                              totalMs: art.timeline.totalMs,
                              framing: widget.framing,
                              now: _now,
                            ),
                          ),
                        ),
                    if (art != null)
                      Semantics(
                        image: true,
                        label: art.timeline.words.join(' '),
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _ArtPainter(
                              art,
                              _now,
                              all: !_begun,
                              playing: _playing,
                            ),
                          ),
                        ),
                      ),
                    // A finger moves what is behind and two enlarge it; with
                    // the whole screen, a tap also plays and pauses.
                    LayoutBuilder(
                      builder: (context, canvas) => Listener(
                        onPointerDown: (event) {
                          if (_fingers++ == 0) _down = event.localPosition;
                        },
                        onPointerUp: (_) => _fingers--,
                        onPointerCancel: (_) => _fingers--,
                        child: GestureDetector(
                          key: const ValueKey('videoMove'),
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTapUp: (details) {
                            final text = widget.art?.textAt(
                              details.localPosition,
                              canvas.biggest,
                            );
                            if (text != null && !widget.making) {
                              widget.onTextTap(text);
                            } else if (widget.full && ready) {
                              _toggle();
                            }
                          },
                          onScaleStart: widget.making
                              ? null
                              : (details) => _grab(details, canvas.biggest),
                          onScaleUpdate: widget.making
                              ? null
                              : (details) => _drag(details, canvas.biggest),
                          onScaleEnd: widget.making ? null : _drop,
                        ),
                      ),
                    ),
                    // Over the video itself, and no finger is held off.
                    ValueListenableBuilder(
                      valueListenable: _now,
                      builder: (context, now, _) {
                        // Heard to the end of what has come.
                        final starved =
                            widget.more &&
                            _playing &&
                            now >= (art?.timeline.totalMs ?? 0) - 150;
                        if (!(art == null && widget.waiting ||
                            starved ||
                            // The person's own clip shows its picture
                            // while its film opens.
                            _opening && widget.scene is! OwnScene)) {
                          return const SizedBox.shrink();
                        }
                        return IgnorePointer(
                          child: AppLate(
                            child: VideoLoading(
                              art == null || starved ? widget.loaded : null,
                            ),
                          ),
                        );
                      },
                    ),
                    // The Mushaf's paper is the screen's own colour: its
                    // edge says where the video ends.
                    if (widget.scene is MushafScene)
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                        ),
                      ),
                    // Out of the way of words moved to the top.
                    PositionedDirectional(
                      start: raised ? AppTokens.spaceSmall : null,
                      end: raised ? null : AppTokens.spaceSmall,
                      top: raised ? null : AppTokens.spaceSmall,
                      bottom: raised ? AppTokens.spaceSmall : null,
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
        Row(
          children: [
            skip(forward: false),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: _now,
                builder: (context, now, _) {
                  final total = art?.timeline.totalMs.toDouble() ?? 1;
                  final at = (_begun ? now : 0).clamp(0, total).toDouble();
                  final length = Duration(
                    milliseconds: art?.timeline.totalMs ?? 0,
                  );
                  // As wide as the longest it will read, so the slider does
                  // not move under a finger.
                  Widget time(Key key, Duration value) => Text(
                    key: key,
                    ref.watch(displayDigitsFormatterProvider)(
                      clockText(value, widest: length),
                    ),
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  );
                  return Row(
                    children: [
                      if (art != null)
                        time(
                          const ValueKey('videoAt'),
                          Duration(milliseconds: at.toInt()),
                        ),
                      Expanded(
                        child: Semantics(
                          label: l10n.videoPlay,
                          child: SliderTheme(
                            data: theme.sliderTheme.copyWith(
                              trackHeight: AppTokens.barProgressHeight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.spaceMedium,
                              ),
                            ),
                            child: Slider(
                              value: at,
                              max: total,
                              onChanged: ready ? _seek : null,
                            ),
                          ),
                        ),
                      ),
                      if (art != null)
                        time(const ValueKey('videoLength'), length),
                    ],
                  );
                },
              ),
            ),
            skip(forward: true),
          ],
        ),
      ],
    );
  }
}

/// A video on its way: a shade over it, a turning ring, and how far it has
/// come when that is known.
class VideoLoading extends ConsumerWidget {
  /// Creates the sign of [done], 0 to 1.
  const VideoLoading(this.done, {super.key});

  /// How far; null when not known.
  final double? done;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final digits = ref.watch(displayDigitsFormatterProvider);
    final percent = done == null || done! <= 0 || done! >= 1
        ? null
        : (done! * 100).round();
    return ColoredBox(
      key: const ValueKey('videoLoading'),
      color: AppPalette.videoShade.withValues(alpha: AppTokens.inertOpacity),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppTokens.spaceSmall,
          children: [
            const CircularProgressIndicator(color: AppPalette.videoInk),
            Text(
              percent == null
                  ? context.l10n.videoLoading
                  : context.l10n.videoLoadingPercent(digits('$percent')),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: AppPalette.videoInk),
            ),
          ],
        ),
      ),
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
    MushafScene(:final paper) => ColoredBox(color: Color(paper)),
  };
}

/// One of the person's own: a picture, or a frame of a film.
class VideoClipStill extends ConsumerWidget {
  /// Creates the still of [clip], a film's as it is [atMs] in; its start
  /// when null.
  const VideoClipStill(
    this.clip, {
    super.key,
    this.atMs,
    this.decodeHeight = 1280,
  });

  /// The most pixels down a picture is decoded to: a photograph is far larger
  /// than it is ever shown, and many of them would fill the memory.
  final int decodeHeight;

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
        cacheHeight: decodeHeight,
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

/// Where the preview's video is, in milliseconds, and the way to move it.
class VideoPlayhead extends ValueNotifier<double> {
  /// A playhead at the start.
  VideoPlayhead() : super(0);

  void Function(double ms)? _seek;

  VoidCallback? _pause;

  /// Moves the video to [ms].
  void seek(double ms) => _seek?.call(ms);

  /// Stops it where it is: nothing moves under a finger that is editing.
  void pause() => _pause?.call();
}

/// The changes between the person's clips as they are seen at [now].
class _Changes extends StatefulWidget {
  const _Changes({
    required this.clips,
    required this.totalMs,
    required this.framing,
    required this.now,
  });

  final List<OwnClip> clips;
  final int totalMs;
  final VideoFraming framing;
  final ValueNotifier<double> now;

  @override
  State<_Changes> createState() => _ChangesState();
}

class _ChangesState extends State<_Changes> {
  late List<ClipChange> _changes = _all();

  List<ClipChange> _all() =>
      clipChanges(widget.clips, clipSlots(widget.clips, widget.totalMs));

  @override
  void didUpdateWidget(_Changes old) {
    super.didUpdateWidget(old);
    if (old.totalMs != widget.totalMs || !listEquals(old.clips, widget.clips)) {
      _changes = _all();
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.now,
    builder: (context, now, _) {
      for (final change in _changes) {
        final look = change.time.lookAt(now);
        if (look == null) continue;
        final from = widget.clips[change.from];
        final layer = switch (change.kind) {
          VideoTransition.black => const ColoredBox(
            color: AppPalette.videoShade,
          ),
          VideoTransition.white => const ColoredBox(color: AppPalette.videoInk),
          _ => VideoFramed(
            framing: widget.framing,
            view: from.view,
            child: VideoClipStill(
              from,
              atMs: math.max(from.startMs, from.endMs - 100),
            ),
          ),
        };
        return ClipRect(
          child: FractionalTranslation(
            translation: Offset(look.slide, 0),
            child: Transform.scale(
              scale: look.scale,
              child: Opacity(opacity: look.alpha, child: layer),
            ),
          ),
        );
      }
      return const SizedBox.shrink();
    },
  );
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.art, this.now, {required this.all, required this.playing})
    : super(repaint: Listenable.merge([now, art.written]));

  /// Whether every text is seen, whenever it is written for: before playing.
  final bool all;

  /// Standing still, the dark of its start and end is not drawn.
  final bool playing;

  final VideoArt art;
  final ValueNotifier<double> now;

  @override
  void paint(Canvas canvas, Size size) =>
      art.paint(canvas, size, now.value, allTexts: all, dimmed: playing);

  @override
  bool shouldRepaint(_ArtPainter old) =>
      old.art != art || old.all != all || old.playing != playing;
}
