import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_video_providers.dart';
import '../application/timeline_frames.dart';
import '../application/video_editor.dart';
import '../domain/ayah_video.dart';
import '../domain/own_clip.dart';
import '../domain/video_schedule.dart';
import '../domain/video_text.dart';
import '../domain/video_timeline.dart';
import 'video_filmstrip.dart';
import 'video_own_clips.dart';
import 'video_preview.dart';
import 'video_words.dart';

/// The video laid out in time, as video editors show it: the pictures and
/// films, the written texts and the ayahs, each on its own track under one
/// line that stays in the middle. Dragging the strip moves in time.
class VideoTimelineTab extends ConsumerStatefulWidget {
  /// Creates the tab.
  const VideoTimelineTab({
    super.key,
    required this.start,
    required this.design,
    required this.timeline,
    required this.playhead,
    required this.onText,
  });

  /// The editor.
  final VideoStart start;

  /// The video now.
  final AyahVideoDesign design;

  /// The recitation laid in time; null while it is being got.
  final VideoTimeline? timeline;

  /// Where the preview is.
  final VideoPlayhead playhead;

  /// Opens the writing tab, on a text when one is given.
  final ValueChanged<int?> onText;

  @override
  ConsumerState<VideoTimelineTab> createState() => _VideoTimelineTabState();
}

/// Pixels for each second, from the whole of a long video to a second wide
/// enough to set things finely.
const double _leastPps = 2;
const double _mostPps = 128;

class _VideoTimelineTabState extends ConsumerState<VideoTimelineTab> {
  final ScrollController _scroll = ScrollController();
  double _pps = 16;

  /// Where the fingers on the strip are, and what two of them started from.
  final Map<int, Offset> _fingers = {};
  ({double apart, double pps})? _pinch;

  /// Whether a finger is moving the strip: then it leads and the video
  /// follows, and otherwise the other way round.
  bool _scrubbing = false;

  /// A block's ends while a finger holds them, before they are kept.
  ({int text, int from, int to})? _held;
  ({int clip, int ms})? _stretched;

  VideoEditor get _editor =>
      ref.read(videoEditorProvider(widget.start).notifier);

  @override
  void initState() {
    super.initState();
    widget.playhead.addListener(_follow);
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
  }

  @override
  void dispose() {
    widget.playhead.removeListener(_follow);
    _scroll.dispose();
    super.dispose();
  }

  /// Brings the moment the video is at under the line.
  void _follow() {
    // Not while a finger holds the strip or one of its blocks.
    if (_scrubbing || _held != null || _stretched != null) return;
    _centre();
  }

  void _centre() {
    if (!_scroll.hasClients) return;
    final to = (widget.playhead.value / 1000 * _pps).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    if ((to - _scroll.offset).abs() >= .5) _scroll.jumpTo(to);
  }

  bool _onScroll(ScrollNotification note) {
    // Two fingers change the scale, and move nothing in time.
    if (_pinch != null) return false;
    if (note is ScrollStartNotification && note.dragDetails != null) {
      _scrubbing = true;
      widget.playhead.pause();
    } else if (note is ScrollUpdateNotification && _scrubbing) {
      widget.playhead.seek(note.metrics.pixels / _pps * 1000);
    } else if (note is ScrollEndNotification) {
      _scrubbing = false;
    }
    return false;
  }

  /// The moment under the line stays there as the strip grows or shrinks.
  void _zoom(double pps) {
    final next = pps.clamp(_leastPps, _mostPps);
    if (next == _pps) return;
    setState(() => _pps = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _centre();
    });
  }

  double _apart() {
    final [a, b, ...] = _fingers.values.toList();
    return math.max(1, (a - b).distance);
  }

  void _down(PointerDownEvent event) {
    _fingers[event.pointer] = event.position;
    if (_fingers.length != 2) return;
    widget.playhead.pause();
    setState(() {
      _pinch = (apart: _apart(), pps: _pps);
      // What one finger had begun is given up.
      _scrubbing = false;
      _stretched = null;
      _held = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.offset);
  }

  void _move(PointerMoveEvent event) {
    if (!_fingers.containsKey(event.pointer)) return;
    _fingers[event.pointer] = event.position;
    final pinch = _pinch;
    if (pinch != null && _fingers.length >= 2) {
      _zoom(pinch.pps * _apart() / pinch.apart);
    }
  }

  void _up(PointerEvent event) {
    _fingers.remove(event.pointer);
    // Until both are off, so the one left does not drag the strip away.
    if (_fingers.isEmpty && _pinch != null) {
      setState(() => _pinch = null);
      _centre();
    }
  }

  /// How far a drag of [dx] is in time, the way the strip reads.
  int _ms(double dx) {
    final forward = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    return (dx * forward / _pps * 1000).round();
  }

  List<OwnClip> get _clips => switch (widget.design.scene) {
    OwnScene(:final clips) => clips,
    OfferedScene() => const [],
  };

  void _setClips(List<OwnClip> clips) =>
      _editor.change((d) => d.copyWith(scene: OwnScene(clips)));

  void _reorder(int from, int to) {
    if (from == to) return;
    final clips = [..._clips];
    clips.insert(to, clips.removeAt(from));
    _setClips(clips);
  }

  /// Lengthens or shortens a clip by its end as a finger takes it.
  void _stretch(int index, double dx) {
    if (_pinch != null) return;
    widget.playhead.pause();
    final clip = _clips[index];
    final now = _stretched?.clip == index ? _stretched!.ms : clip.ms;
    final (least, most) = clip.isImage
        ? (OwnClip.pictureRange.$1, math.max(clip.ms, 10 * 60 * 1000))
        : (OwnClip.shortestMs, clip.lengthMs - clip.startMs);
    setState(
      () => _stretched = (
        clip: index,
        ms: (now + _ms(dx)).clamp(least, math.max(least, most)),
      ),
    );
  }

  void _keepStretch() {
    final held = _stretched;
    if (held == null) return;
    setState(() => _stretched = null);
    final clips = [..._clips];
    final clip = clips[held.clip];
    clips[held.clip] = clip.isImage
        ? clip.staying(held.ms)
        : clip.cut(clip.startMs, clip.startMs + held.ms);
    _setClips(clips);
  }

  /// Moves a text ([start] and [end] both 1) or one of its ends.
  void _hold(int index, int total, double dx, {int start = 0, int end = 0}) {
    if (_pinch != null) return;
    widget.playhead.pause();
    final text = widget.design.texts[index];
    final held = _held?.text == index ? _held! : null;
    var from = held?.from ?? text.fromMs ?? 0;
    var to = held?.to ?? text.toMs ?? total;
    final by = _ms(dx);
    if (start == 1 && end == 1) {
      final length = to - from;
      from = (from + by).clamp(0, math.max(0, total - length));
      to = from + length;
    } else if (start == 1) {
      from = (from + by).clamp(0, math.max(0, to - VideoText.shortestMs));
    } else {
      to = (to + by).clamp(math.min(total, from + VideoText.shortestMs), total);
    }
    setState(() => _held = (text: index, from: from, to: to));
  }

  void _kept(int total) {
    final held = _held;
    if (held == null) return;
    setState(() => _held = null);
    _editor.change((d) {
      if (held.text >= d.texts.length) return d;
      final text = d.texts[held.text].during(
        // Its ends at the video's own are left open, so it goes on with it.
        held.from <= 0 ? null : held.from,
        held.to >= total ? null : held.to,
      );
      return d.copyWith(texts: [...d.texts]..[held.text] = text);
    });
  }

  void _transition(int clip) {
    widget.playhead.pause();
    AppSheet.show<void>(
      context: context,
      builder: (_) => _TransitionSheet(start: widget.start, clip: clip),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final timeline = widget.timeline;
    if (timeline == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsetsDirectional.all(AppTokens.spaceLarge),
          child: CircularProgressIndicator.adaptive(),
        ),
      );
    }
    final total = timeline.totalMs;
    final clips = _clips;
    final editor = _editor;
    Widget tool(
      String key,
      IconData icon,
      String name,
      String tooltip,
      VoidCallback? onPressed,
    ) => Expanded(
      child: Tooltip(
        message: tooltip,
        child: TextButton(
          key: ValueKey(key),
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.onSurface,
            padding: EdgeInsetsDirectional.zero,
            minimumSize: const Size.square(AppTokens.minTarget),
          ),
          onPressed: onPressed,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTokens.spaceSmall,
      children: [
        Row(
          children: [
            tool(
              'timelineUndo',
              Icons.undo_rounded,
              l10n.timelineUndo,
              l10n.timelineUndo,
              editor.canUndo ? editor.undo : null,
            ),
            tool(
              'timelineAddMedia',
              Icons.add_photo_alternate_outlined,
              l10n.timelineMediaShort,
              l10n.timelineAddMedia,
              clips.length >= OwnClip.most
                  ? null
                  : () => addOwnClips(context, ref, widget.start),
            ),
            tool(
              'timelineAddText',
              Icons.title_rounded,
              l10n.timelineAddText,
              l10n.timelineAddText,
              () => widget.onText(null),
            ),
            tool(
              'timelineSpread',
              Icons.width_full_outlined,
              l10n.timelineSpreadShort,
              l10n.timelineSpread,
              clips.length > 1 && clips.any((clip) => clip.isImage)
                  ? () => _setClips(spreadClips(clips, total))
                  : null,
            ),
            tool(
              'timelineZoomOut',
              Icons.zoom_out_rounded,
              l10n.timelineZoomOutShort,
              l10n.timelineZoomOut,
              _pps > _leastPps ? () => _zoom(_pps / 2) : null,
            ),
            tool(
              'timelineZoomIn',
              Icons.zoom_in_rounded,
              l10n.timelineZoomInShort,
              l10n.timelineZoomIn,
              _pps < _mostPps ? () => _zoom(_pps * 2) : null,
            ),
          ],
        ),
        Listener(
          onPointerDown: _down,
          onPointerMove: _move,
          onPointerUp: _up,
          onPointerCancel: _up,
          child: _strip(timeline, clips),
        ),
        ValueListenableBuilder(
          valueListenable: widget.playhead,
          builder: (context, now, _) => Text(
            '${videoClock(ref, Duration(milliseconds: now.round()))} / '
            '${videoClock(ref, Duration(milliseconds: total))}',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium,
          ),
        ),
        if (clips.isEmpty)
          AppNotice(
            l10n.timelineOwnHint,
            action: TextButton(
              onPressed: () => addOwnClips(context, ref, widget.start),
              child: Text(l10n.timelineAddMedia),
            ),
          )
        else
          Text(
            widget.design.texts.isEmpty
                ? l10n.timelineHint
                : '${l10n.timelineHint} ${l10n.timelineTextHint}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }

  Widget _strip(VideoTimeline timeline, List<OwnClip> clips) {
    final total = timeline.totalMs;
    double at(num ms) => ms / 1000 * _pps;
    final width = at(total);
    final shown = _stretched == null
        ? clips
        : [
            for (final (i, clip) in clips.indexed)
              if (i != _stretched!.clip)
                clip
              else if (clip.isImage)
                clip.staying(_stretched!.ms)
              else
                clip.cut(clip.startMs, clip.startMs + _stretched!.ms),
          ];
    final slots = clipSlots(shown, total);
    return LayoutBuilder(
      builder: (context, room) => Stack(
        alignment: AlignmentDirectional.topCenter,
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: SingleChildScrollView(
              key: const ValueKey('timelineStrip'),
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              physics: _pinch == null
                  ? const ClampingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              // Room either side, so the line reaches both ends of the video.
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: room.maxWidth / 2,
              ),
              child: SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppTokens.spaceHairline,
                  children: [
                    _ruler(total),
                    _clipTrack(shown, slots, at, room.maxWidth),
                    if (shown.length > 1) _jointTrack(shown, slots, at),
                    for (final (i, text) in widget.design.texts.indexed)
                      _textTrack(i, text, total, at),
                    _ayahTrack(timeline, at),
                  ],
                ),
              ),
            ),
          ),
          // The moment the video is at.
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.primary,
                  child: const SizedBox(
                    width: AppTokens.spaceHairline,
                    height: double.infinity,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ruler(int total) {
    final theme = Theme.of(context);
    // Far enough apart to be read.
    final every = [
      1,
      2,
      5,
      10,
      30,
      60,
      120,
      300,
    ].firstWhere((s) => s * _pps >= 48, orElse: () => 600);
    return SizedBox(
      height: AppTokens.timelineRuler,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemExtent: every * _pps,
        itemCount: total ~/ (every * 1000) + 1,
        itemBuilder: (context, i) => Text(
          videoClock(ref, Duration(seconds: i * every)),
          maxLines: 1,
          overflow: TextOverflow.clip,
          softWrap: false,
          textScaler: TextScaler.noScaling,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _clipTrack(
    List<OwnClip> clips,
    List<ClipSlot> slots,
    double Function(num) at,
    double view,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final digits = ref.watch(displayDigitsFormatterProvider);
    Widget strip(FilmstripSource source, int startMs, int endMs) =>
        VideoFilmstrip(
          source: source,
          start: at(startMs),
          width: at(endMs - startMs),
          pixelsPerSecond: _pps,
          scroll: _scroll,
          view: view,
        );
    FilmstripSource own(OwnClip clip) => (
      asset: null,
      path: clip.path,
      film: !clip.isImage,
      fromMs: clip.startMs,
      loopMs: 0,
    );
    Widget block(Widget child, {Color? color}) => Padding(
      padding: const EdgeInsetsDirectional.only(end: 1),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
        child: ColoredBox(
          color: color ?? scheme.surfaceContainerHighest,
          child: child,
        ),
      ),
    );
    Widget placed(int startMs, int endMs, Widget child) =>
        PositionedDirectional(
          start: at(startMs),
          width: at(endMs - startMs),
          top: 0,
          bottom: 0,
          child: child,
        );
    if (widget.design.scene case OfferedScene(:final id)) {
      // Its film once it is on the phone, and its still until then.
      final film = ref.watch(backgroundFilmProvider(id)).value;
      final length = film == null
          ? null
          : ref.watch(filmLengthProvider(film)).value;
      final total = widget.timeline!.totalMs;
      return SizedBox(
        height: AppTokens.timelineClips,
        child: block(
          strip(
            (
              asset: length == null ? AppAssets.videoStill(id) : null,
              path: length == null ? null : film,
              film: true,
              fromMs: 0,
              loopMs: length ?? 0,
            ),
            0,
            total,
          ),
        ),
      );
    }
    if (clips.isEmpty) {
      return SizedBox(
        height: AppTokens.timelineClips,
        child: block(Icon(Icons.landscape_outlined, color: scheme.primary)),
      );
    }
    final changing = clips.length > 1;
    return SizedBox(
      height: AppTokens.timelineClips,
      child: Stack(
        children: [
          for (final (n, slot) in slots.indexed)
            if (n < clips.length)
              placed(
                slot.startMs,
                slot.endMs,
                DragTarget<int>(
                  onAcceptWithDetails: (from) => _reorder(from.data, slot.clip),
                  builder: (context, over, _) => LongPressDraggable<int>(
                    data: slot.clip,
                    maxSimultaneousDrags: changing ? 1 : 0,
                    onDragStarted: widget.playhead.pause,
                    feedback: SizedBox.square(
                      dimension: AppTokens.timelineClips,
                      child: VideoClipStill(
                        clips[slot.clip],
                        decodeHeight: 160,
                      ),
                    ),
                    childWhenDragging: block(const SizedBox.expand()),
                    child: Semantics(
                      button: true,
                      label: context.clipName(
                        clips[slot.clip],
                        digits('${slot.clip + 1}'),
                      ),
                      child: GestureDetector(
                        key: ValueKey('timelineClip-${slot.clip}'),
                        onTap: () {
                          widget.playhead.pause();
                          showClipSheet(context, widget.start, slot.clip);
                        },
                        child: block(
                          color: over.isEmpty ? null : scheme.primary,
                          Padding(
                            padding: EdgeInsetsDirectional.all(
                              over.isEmpty ? 0 : 2,
                            ),
                            child: SizedBox.expand(
                              child: strip(
                                own(clips[slot.clip]),
                                slot.startMs,
                                slot.endMs,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else
              // Round again: shown, not set.
              placed(
                slot.startMs,
                slot.endMs,
                block(
                  Stack(
                    fit: StackFit.expand,
                    children: [
                      Opacity(
                        opacity: AppTokens.inertOpacity,
                        child: strip(
                          own(clips[slot.clip]),
                          slot.startMs,
                          slot.endMs,
                        ),
                      ),
                      Icon(
                        Icons.repeat_rounded,
                        size: 16,
                        color: scheme.onSurface,
                      ),
                    ],
                  ),
                ),
              ),
          // The end of each, taken to make it longer or shorter.
          if (changing)
            for (final (n, slot) in slots.indexed)
              if (n < clips.length)
                PositionedDirectional(
                  // Kept as itself while the blocks before it change in
                  // number, or the finger holding it is let go of.
                  key: ValueKey(('trim', slot.clip)),
                  start: at(slot.endMs) - AppTokens.timelineHandle,
                  width: AppTokens.timelineHandle,
                  top: 0,
                  bottom: 0,
                  child: GestureDetector(
                    key: ValueKey('timelineTrim-${slot.clip}'),
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (d) =>
                        _stretch(slot.clip, d.delta.dx),
                    onHorizontalDragEnd: (_) => _keepStretch(),
                    onHorizontalDragCancel: _keepStretch,
                    child: const _Grip(),
                  ),
                ),
        ],
      ),
    );
  }

  /// Under the clips, so the marks never cover an end that is to be taken:
  /// how each clip gives way to the next, the round's last to its first.
  Widget _jointTrack(
    List<OwnClip> clips,
    List<ClipSlot> slots,
    double Function(num) at,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: AppTokens.timelineJoint,
      child: Stack(
        children: [
          for (final (n, slot) in slots.indexed)
            if (n > 0 && n <= clips.length)
              PositionedDirectional(
                start: at(slot.startMs) - AppTokens.timelineJoint / 2,
                width: AppTokens.timelineJoint,
                top: 0,
                bottom: 0,
                child: Material(
                  color: scheme.primaryContainer,
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: ValueKey('timelineJoint-${slot.clip}'),
                    customBorder: const CircleBorder(),
                    onTap: () => _transition(slot.clip),
                    child: Icon(
                      clips[slot.clip].enter == VideoTransition.cut
                          ? Icons.add_rounded
                          : Icons.auto_awesome_motion_rounded,
                      size: 16,
                      color: scheme.onPrimaryContainer,
                      semanticLabel:
                          '${l10n.transitionTitle}: ${l10n.videoTransition(clips[slot.clip].enter.name)}',
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _textTrack(
    int index,
    VideoText text,
    int total,
    double Function(num) at,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final held = _held?.text == index ? _held : null;
    final from = (held?.from ?? text.fromMs ?? 0).clamp(0, total);
    final to = (held?.to ?? text.toMs ?? total).clamp(from, total);
    Widget grip({required bool start}) => GestureDetector(
      key: ValueKey('timelineText${start ? 'From' : 'To'}-$index'),
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) => _hold(
        index,
        total,
        d.delta.dx,
        start: start ? 1 : 0,
        end: start ? 0 : 1,
      ),
      onHorizontalDragEnd: (_) => _kept(total),
      onHorizontalDragCancel: () => _kept(total),
      child: const SizedBox(width: AppTokens.timelineHandle, child: _Grip()),
    );
    return SizedBox(
      height: AppTokens.timelineText,
      child: Stack(
        children: [
          PositionedDirectional(
            start: at(from),
            width: math.max(at(to - from), 2 * AppTokens.timelineHandle),
            top: 0,
            bottom: 0,
            child: Material(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
              child: Row(
                children: [
                  grip(start: true),
                  Expanded(
                    child: GestureDetector(
                      key: ValueKey('timelineText-$index'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => widget.onText(index),
                      // Held first, so a drag across it still moves in time.
                      onLongPressStart: (_) => _dragged = 0,
                      onLongPressMoveUpdate: (d) {
                        final dx = d.offsetFromOrigin.dx;
                        _hold(index, total, dx - _dragged, start: 1, end: 1);
                        _dragged = dx;
                      },
                      onLongPressEnd: (_) => _kept(total),
                      child: Text(
                        text.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textScaler: TextScaler.noScaling,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ),
                  grip(start: false),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// How far the held text has been carried.
  double _dragged = 0;

  Widget _ayahTrack(VideoTimeline timeline, double Function(num) at) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final range = widget.design.range;
    final words = timeline.ayahStarts.toList()..sort();
    final starts = [for (final word in words) timeline.starts[word]];
    return SizedBox(
      height: AppTokens.timelineText,
      child: Stack(
        children: [
          for (final (i, from) in starts.indexed)
            PositionedDirectional(
              start: at(from),
              width: at(
                (i + 1 < starts.length ? starts[i + 1] : timeline.totalMs) -
                    from,
              ),
              top: 0,
              bottom: 0,
              child: Container(
                margin: const EdgeInsetsDirectional.only(end: 1),
                alignment: AlignmentDirectional.center,
                decoration: BoxDecoration(
                  color: scheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
                ),
                child: Text(
                  digits(
                    '${range.start.surah == range.end.surah ? range.start.ayah + i : i + 1}',
                  ),
                  maxLines: 1,
                  textScaler: TextScaler.noScaling,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onTertiaryContainer,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The mark of an end that can be taken.
class _Grip extends StatelessWidget {
  const _Grip();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.primary.withValues(alpha: .85),
      child: Icon(
        Icons.drag_indicator_rounded,
        size: 12,
        color: scheme.onPrimary,
      ),
    );
  }
}

/// How one clip comes after the last, for one joint or for all.
class _TransitionSheet extends ConsumerWidget {
  const _TransitionSheet({required this.start, required this.clip});

  final VideoStart start;
  final int clip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scene = ref.watch(videoEditorProvider(start)).value?.scene;
    if (scene is! OwnScene || clip >= scene.clips.length) {
      return const SizedBox.shrink();
    }
    final now = scene.clips[clip].enter;
    void set(List<OwnClip> clips) => ref
        .read(videoEditorProvider(start).notifier)
        .change((d) => d.copyWith(scene: OwnScene(clips)));
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppTokens.gutterCompact,
        vertical: AppTokens.spaceMedium,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTokens.spaceMedium,
        children: [
          AppSheetTitle(
            l10n.transitionTitle,
            icon: Icons.auto_awesome_motion_rounded,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppTokens.spaceSmall,
            runSpacing: AppTokens.spaceSmall,
            children: [
              for (final kind in VideoTransition.values)
                ChoiceChip(
                  key: ValueKey('transition-${kind.name}'),
                  label: Text(l10n.videoTransition(kind.name)),
                  selected: kind == now,
                  onSelected: (_) => set(
                    [...scene.clips]..[clip] = scene.clips[clip].entering(kind),
                  ),
                ),
            ],
          ),
          OutlinedButton(
            key: const ValueKey('transitionAll'),
            onPressed: () {
              set([for (final own in scene.clips) own.entering(now)]);
              Navigator.of(context).pop();
            },
            child: Text(l10n.transitionAll),
          ),
        ],
      ),
    );
  }
}
