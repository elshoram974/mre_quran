import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_split_icon.dart';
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
import 'video_pictures.dart';
import 'video_preview.dart';
import 'video_words.dart';

/// The video laid out in time, as video editors show it: the pictures and
/// films, the written texts and the ayahs, each on its own track under one
/// line that says where the video is. A tap moves the line, and dragging the
/// strip moves in time. The line goes with the video as far as the middle,
/// and from there the strip goes under it until its end.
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

  /// A tile for each second to begin with.
  double _pps = AppTokens.timelineClips;

  /// Where the fingers on the strip are, and what two of them started from.
  final Map<int, Offset> _fingers = {};
  ({double apart, double pps})? _pinch;

  /// Whether a finger is moving the strip: then it leads and the video
  /// follows, and otherwise the other way round.
  bool _scrubbing = false;
  bool _scrubbed = false;
  double _scrubMs = 0;

  /// The one finger that may yet prove to be a tap.
  ({int pointer, Offset at, Duration since})? _tap;

  /// How wide what is seen of the strip is.
  double _view = 0;

  /// A block's ends while a finger holds them, before they are kept.
  ({int text, int from, int to})? _held;
  ({int clip, int ms, bool fromStart})? _stretched;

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

  /// Where [ms] is along the strip, from its start.
  double _along(double ms) => AppTokens.timelineLead + ms / 1000 * _pps;

  void _scrollTo(double offset) {
    final to = offset.clamp(0.0, _scroll.position.maxScrollExtent);
    if ((to - _scroll.offset).abs() >= .5) _scroll.jumpTo(to);
  }

  /// Keeps the line on the screen: it goes on by itself as far as the middle,
  /// and past that the strip goes under it.
  void _follow() {
    // Not while a finger holds the strip or one of its blocks.
    if (_scrubbing || _held != null || _stretched != null) return;
    if (!_scroll.hasClients) return;
    final middle = _scroll.position.viewportDimension / 2;
    final along = _along(widget.playhead.value);
    final line = along - _scroll.offset;
    if (line > middle || line < 0) _scrollTo(along - middle);
  }

  bool _onScroll(ScrollNotification note) {
    // Two fingers change the scale, and move nothing in time.
    if (_pinch != null) return false;
    if (note is ScrollStartNotification && note.dragDetails != null) {
      // A finger on the strip with nothing else under it is a drag from the
      // moment it lands, before it is known whether it will move.
      _scrubbing = true;
      _scrubbed = false;
    } else if (note is ScrollEndNotification) {
      _scrubbing = false;
    } else if (_scrubbing) {
      // As far as the finger went: the strip goes under the line, and once it
      // can go no further the line itself goes on to the end.
      final moved = switch (note) {
        ScrollUpdateNotification(:final scrollDelta) => scrollDelta ?? 0,
        OverscrollNotification(:final overscroll) => overscroll,
        _ => 0.0,
      };
      if (moved != 0) {
        if (!_scrubbed) {
          _scrubbed = true;
          _scrubMs = widget.playhead.value;
          widget.playhead.pause();
        }
        _scrubMs = (_scrubMs + moved / _pps * 1000).clamp(
          0,
          widget.timeline!.totalMs.toDouble(),
        );
        widget.playhead.seek(_scrubMs);
      }
    }
    return false;
  }

  /// The line stays where it is on the screen as the strip grows or shrinks.
  void _zoom(double pps) {
    final next = pps.clamp(_leastPps, _mostPps);
    if (next == _pps) return;
    final line = _scroll.hasClients
        ? _along(widget.playhead.value) - _scroll.offset
        : 0.0;
    setState(() => _pps = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scrollTo(_along(widget.playhead.value) - line);
      _follow();
    });
  }

  /// Takes the line to where the strip was tapped, playing or not.
  void _seekTo(double x) {
    final total = widget.timeline?.totalMs;
    if (total == null || !_scroll.hasClients) return;
    final fromStart = Directionality.of(context) == TextDirection.rtl
        ? _view - x
        : x;
    final along = fromStart + _scroll.offset - AppTokens.timelineLead;
    // It was a tap, so no finger is carrying the strip.
    _scrubbing = false;
    widget.playhead.seek((along / _pps * 1000).clamp(0, total.toDouble()));
    _follow();
  }

  double _apart() {
    final [a, b, ...] = _fingers.values.toList();
    return math.max(1, (a - b).distance);
  }

  void _down(PointerDownEvent event) {
    _fingers[event.pointer] = event.position;
    _tap = _fingers.length == 1
        ? (pointer: event.pointer, at: event.position, since: event.timeStamp)
        : null;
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
    if (_tap case final tap?
        when (event.position - tap.at).distance > kTouchSlop) {
      _tap = null;
    }
    final pinch = _pinch;
    if (pinch != null && _fingers.length >= 2) {
      _zoom(pinch.pps * _apart() / pinch.apart);
    }
  }

  void _up(PointerEvent event) {
    // Lifted where it came down, before it could be a hold: a tap.
    if (_tap case final tap?
        when event is PointerUpEvent &&
            tap.pointer == event.pointer &&
            event.timeStamp - tap.since < kLongPressTimeout) {
      _seekTo(event.localPosition.dx);
    }
    _tap = null;
    _fingers.remove(event.pointer);
    // Until both are off, so the one left does not drag the strip away.
    if (_fingers.isEmpty && _pinch != null) {
      setState(() => _pinch = null);
      _follow();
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
    setState(() => _selected = null);
    final clips = [..._clips];
    clips.insert(to, clips.removeAt(from));
    _setClips(clips);
  }

  /// The clip with its handles out, or the text chosen, as in video editors:
  /// a tap chooses one and the tools are then about it; another opens it.
  int? _selected;
  int? _selectedText;

  void _select({int? clip, int? text}) {
    HapticFeedback.selectionClick();
    setState(() {
      _selected = clip;
      _selectedText = text;
    });
  }

  void _tapClip(int clip) {
    if (_selected == clip) {
      _openClip(clip);
    } else {
      _select(clip: clip);
    }
  }

  void _openClip(int clip) {
    widget.playhead.pause();
    showClipSheet(context, widget.start, clip);
  }

  void _removeClip(int index) {
    final clips = [..._clips]..removeAt(index);
    setState(() => _selected = null);
    // With none of their own left, one of the app's is behind again.
    clips.isEmpty ? _editor.useOffered() : _setClips(clips);
  }

  void _copyClip(int index) {
    final clips = [..._clips];
    clips.insert(index + 1, clips[index]);
    _setClips(clips);
    _select(clip: index + 1);
  }

  void _setTexts(List<VideoText> texts) =>
      _editor.change((d) => d.copyWith(texts: texts));

  void _removeText(int index) {
    setState(() => _selectedText = null);
    _setTexts([...widget.design.texts]..removeAt(index));
  }

  void _copyText(int index) {
    final texts = [...widget.design.texts];
    final text = texts[index];
    // A little lower, so the copy is not hidden under what it came from.
    texts.insert(index + 1, text.copyWith(y: text.y + .12));
    _setTexts(texts);
    _select(text: index + 1);
  }

  /// Cuts the chosen text in two at the line.
  void _splitText(int index, int totalMs) {
    widget.playhead.pause();
    final texts = widget.design.texts;
    final text = texts[index];
    final at = widget.playhead.value.round();
    if (texts.length >= VideoText.most ||
        at - (text.fromMs ?? 0) < VideoText.shortestMs ||
        (text.toMs ?? totalMs) - at < VideoText.shortestMs) {
      _cannotCut();
      return;
    }
    HapticFeedback.mediumImpact();
    _setTexts(
      [...texts]..replaceRange(index, index + 1, [
        text.during(text.fromMs, at),
        text.during(at, text.toMs),
      ]),
    );
  }

  void _cannotCut() =>
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(AppSnackBar(context.l10n.timelineSplitNowhere));

  /// Cuts the clip under the line in two there.
  void _split(int totalMs) {
    widget.playhead.pause();
    final cut = splitClipAt(_clips, widget.playhead.value.round(), totalMs);
    if (cut == null) {
      _cannotCut();
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _selected = null);
    _setClips(cut);
  }

  /// [clip] shown for [ms], cut at the end that was taken.
  static OwnClip _lasting(OwnClip clip, int ms, {required bool fromStart}) {
    if (clip.isImage) return clip.staying(ms);
    final taken = (ms * clip.speed).round();
    return fromStart
        ? clip.cut(math.max(0, clip.endMs - taken), clip.endMs)
        : clip.cut(clip.startMs, math.min(clip.lengthMs, clip.startMs + taken));
  }

  /// Lengthens or shortens a clip by one of its ends as a finger takes it.
  void _stretch(int index, double dx, {required bool fromStart}) {
    if (_pinch != null) return;
    widget.playhead.pause();
    final clip = _clips[index];
    final now = _stretched?.clip == index ? _stretched!.ms : clip.ms;
    final (least, most) = clip.isImage
        ? (OwnClip.pictureRange.$1, math.max(clip.ms, 10 * 60 * 1000))
        : (
            OwnClip.shortestMs,
            ((fromStart ? clip.endMs : clip.lengthMs - clip.startMs) /
                    clip.speed)
                .round(),
          );
    final by = fromStart ? -_ms(dx) : _ms(dx);
    final ms = (now + by).clamp(least, math.max(least, most)).toInt();
    if (ms == now) return;
    setState(() => _stretched = (clip: index, ms: ms, fromStart: fromStart));
    // What is before a clip stays where it is, so as its start is pulled the
    // strip goes with it and the handle stays under the finger.
    if (fromStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        _scroll.jumpTo(
          (_scroll.offset + (ms - now) / 1000 * _pps).clamp(
            0.0,
            _scroll.position.maxScrollExtent,
          ),
        );
      });
    }
  }

  void _keepStretch() {
    final held = _stretched;
    if (held == null) return;
    setState(() => _stretched = null);
    final clips = [..._clips];
    clips[held.clip] = _lasting(
      clips[held.clip],
      held.ms,
      fromStart: held.fromStart,
    );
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
    Widget tool(
      String key,
      Widget icon,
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
              icon,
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
        Row(children: _tools(total, tool)),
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

  /// The tools: for the whole video, or for what is chosen.
  List<Widget> _tools(
    int total,
    Widget Function(String, Widget, String, String, VoidCallback?) tool,
  ) {
    final l10n = context.l10n;
    final clips = _clips;
    final editor = _editor;
    final undo = tool(
      'timelineUndo',
      const Icon(Icons.undo_rounded),
      l10n.timelineUndo,
      l10n.timelineUndo,
      editor.canUndo ? editor.undo : null,
    );
    final clip = _selected;
    final text = _selectedText;
    final onClip = clip != null && clip < clips.length;
    final onText = text != null && text < widget.design.texts.length;
    if (onClip || onText) {
      return [
        undo,
        tool(
          'timelineEdit',
          const Icon(Icons.tune_rounded),
          l10n.timelineEdit,
          l10n.timelineEdit,
          () => onClip ? _openClip(clip) : widget.onText(text),
        ),
        tool(
          'timelineSplit',
          const AppSplitIcon(),
          l10n.timelineSplitShort,
          l10n.timelineSplit,
          onClip
              ? (clips.length < OwnClip.most ? () => _split(total) : null)
              : () => _splitText(text!, total),
        ),
        tool(
          'timelineCopy',
          const Icon(Icons.copy_outlined),
          l10n.timelineCopy,
          l10n.timelineCopy,
          onClip
              ? (clips.length < OwnClip.most ? () => _copyClip(clip) : null)
              : (widget.design.texts.length < VideoText.most
                    ? () => _copyText(text!)
                    : null),
        ),
        tool(
          'timelineDelete',
          const Icon(Icons.delete_outline_rounded),
          l10n.timelineDelete,
          l10n.timelineDelete,
          () => onClip ? _removeClip(clip) : _removeText(text!),
        ),
        tool(
          'timelineDone',
          const Icon(Icons.check_rounded),
          l10n.timelineDone,
          l10n.timelineDone,
          _select,
        ),
      ];
    }
    return [
      undo,
      tool(
        'timelineAddMedia',
        const Icon(Icons.add_photo_alternate_outlined),
        l10n.timelineMediaShort,
        l10n.timelineAddMedia,
        clips.length >= OwnClip.most
            ? null
            : () => addOwnClips(context, ref, widget.start),
      ),
      tool(
        'timelineSplit',
        const AppSplitIcon(),
        l10n.timelineSplitShort,
        l10n.timelineSplit,
        clips.isNotEmpty && clips.length < OwnClip.most
            ? () => _split(total)
            : null,
      ),
      tool(
        'timelineAddText',
        const Icon(Icons.title_rounded),
        l10n.timelineAddText,
        l10n.timelineAddText,
        () => widget.onText(null),
      ),
      tool(
        'timelineAddPicture',
        const Icon(Icons.image_outlined),
        l10n.timelineStickerShort,
        l10n.videoAddPicture,
        widget.design.texts.length >= VideoText.most
            ? null
            : () async {
                final at = await addVideoPicture(context, ref, widget.start);
                if (at != null && mounted) _select(text: at);
              },
      ),
      tool(
        'timelineSpread',
        const Icon(Icons.width_full_outlined),
        l10n.timelineSpreadShort,
        l10n.timelineSpread,
        clips.length > 1 && clips.any((clip) => clip.isImage)
            ? () => _setClips(spreadClips(clips, total))
            : null,
      ),
      tool(
        'timelineZoomOut',
        const Icon(Icons.zoom_out_rounded),
        l10n.timelineZoomOutShort,
        l10n.timelineZoomOut,
        _pps > _leastPps ? () => _zoom(_pps / 2) : null,
      ),
      tool(
        'timelineZoomIn',
        const Icon(Icons.zoom_in_rounded),
        l10n.timelineZoomInShort,
        l10n.timelineZoomIn,
        _pps < _mostPps ? () => _zoom(_pps * 2) : null,
      ),
    ];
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
              else
                _lasting(
                  clip,
                  _stretched!.ms,
                  fromStart: _stretched!.fromStart,
                ),
          ];
    final slots = clipSlots(shown, total);
    return LayoutBuilder(
      builder: (context, room) {
        _view = room.maxWidth;
        return Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context)
                    .copyWith(overscroll: false),
                child: SingleChildScrollView(
                  key: const ValueKey('timelineStrip'),
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  // Dragged even when it all fits, to move the line.
                  physics: _pinch == null
                      ? const AlwaysScrollableScrollPhysics(
                          parent: ClampingScrollPhysics(),
                        )
                      : const NeverScrollableScrollPhysics(),
                  // Room either side, so the ends are not at the screen's edge.
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppTokens.timelineLead,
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
            ),
            // The moment the video is at.
            ListenableBuilder(
              listenable: Listenable.merge([widget.playhead, _scroll]),
              builder: (context, _) => PositionedDirectional(
                key: const ValueKey('timelineLine'),
                start:
                    _along(widget.playhead.value) -
                    (_scroll.hasClients ? _scroll.offset : 0) -
                    AppTokens.spaceHairline / 2,
                width: AppTokens.spaceHairline,
                top: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: ColoredBox(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _ruler(int total) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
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
    // The shorter marks between two times: whole seconds, or whole parts.
    final parts = switch (every) {
      1 || 2 => 4,
      5 => 5,
      10 => 5,
      30 => 6,
      _ => every ~/ 60 > 1 ? every ~/ 60 : 6,
    };
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return SizedBox(
      height: AppTokens.timelineRuler,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemExtent: every * _pps,
        itemCount: total ~/ (every * 1000) + 1,
        itemBuilder: (context, i) => CustomPaint(
          painter: _Ticks(
            parts: parts,
            apart: every * _pps / parts,
            // None past the end of the video.
            until: (total / 1000 - i * every) * _pps,
            rtl: rtl,
            major: scheme.onSurfaceVariant,
            minor: scheme.outlineVariant,
          ),
          child: Text(
            videoClock(ref, Duration(seconds: i * every)),
            maxLines: 1,
            overflow: TextOverflow.clip,
            softWrap: false,
            textAlign: TextAlign.start,
            textScaler: TextScaler.noScaling,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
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
      speed: clip.speed,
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
              speed: 1,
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
    final chosen = _selected;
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
                      selected: chosen == slot.clip,
                      label: context.clipName(
                        clips[slot.clip],
                        digits('${slot.clip + 1}'),
                      ),
                      child: GestureDetector(
                        key: ValueKey('timelineClip-${slot.clip}'),
                        onTap: () => _tapClip(slot.clip),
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
          // The chosen one, framed, with a handle at each end. The only
          // picture stays all along, so it has none.
          if (chosen != null && chosen < clips.length && chosen < slots.length)
            ..._handles(
              slots[chosen],
              at,
              resizable: changing || !clips[chosen].isImage,
              length: videoClock(ref, Duration(milliseconds: clips[chosen].ms)),
              onTap: () => _tapClip(chosen),
            ),
        ],
      ),
    );
  }

  List<Widget> _handles(
    ClipSlot slot,
    double Function(num) at, {
    required bool resizable,
    required String length,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final from = at(slot.startMs);
    final width = at(slot.endMs) - from;
    // As easy to take as anything that is tapped, and never over each other.
    final touch = (width / 2).clamp(
      AppTokens.timelineHandle,
      AppTokens.minTarget,
    );
    Widget handle({required bool start}) => PositionedDirectional(
      // Kept as itself while the clip changes under it, or the finger holding
      // it is let go of.
      key: ValueKey((start, slot.clip)),
      start: start ? from : from + width - touch,
      width: touch,
      top: 0,
      bottom: 0,
      child: GestureDetector(
        key: ValueKey('timeline${start ? 'Start' : 'Trim'}-${slot.clip}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onHorizontalDragStart: (_) => HapticFeedback.selectionClick(),
        onHorizontalDragUpdate: (d) =>
            _stretch(slot.clip, d.delta.dx, fromStart: start),
        onHorizontalDragEnd: (_) => _keepStretch(),
        onHorizontalDragCancel: _keepStretch,
        child: Align(
          alignment: start
              ? AlignmentDirectional.centerStart
              : AlignmentDirectional.centerEnd,
          child: const SizedBox(
            width: AppTokens.timelineHandle,
            height: double.infinity,
            child: _Grip(),
          ),
        ),
      ),
    );
    return [
      PositionedDirectional(
        start: from,
        width: width,
        top: 0,
        bottom: 0,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: scheme.primary, width: 3),
              borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
            ),
            child: Align(
              alignment: AlignmentDirectional.topCenter,
              child: DecoratedBox(
                decoration: BoxDecoration(color: scheme.primary),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppTokens.spaceHairline,
                  ),
                  child: Text(
                    length,
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      if (resizable) ...[handle(start: true), handle(start: false)],
    ];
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
    final chosen = _selectedText == index;
    void carry(double dx) => _hold(index, total, dx, start: 1, end: 1);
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
                side: chosen
                    ? BorderSide(color: scheme.primary, width: 3)
                    : BorderSide.none,
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: [
                  grip(start: true),
                  Expanded(
                    child: GestureDetector(
                      key: ValueKey('timelineText-$index'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () =>
                          chosen ? widget.onText(index) : _select(text: index),
                      // Once chosen it is carried at once; until then a drag
                      // across it moves in time, and a hold carries it.
                      onHorizontalDragUpdate: chosen
                          ? (d) => carry(d.delta.dx)
                          : null,
                      onHorizontalDragEnd: chosen ? (_) => _kept(total) : null,
                      onHorizontalDragCancel: chosen
                          ? () => _kept(total)
                          : null,
                      // Held first, so a drag across it still moves in time.
                      onLongPressStart: (_) => _dragged = 0,
                      onLongPressMoveUpdate: (d) {
                        final dx = d.offsetFromOrigin.dx;
                        _hold(index, total, dx - _dragged, start: 1, end: 1);
                        _dragged = dx;
                      },
                      onLongPressEnd: (_) => _kept(total),
                      child: switch (text.picture) {
                        // Again and again along it, as a film's frames are, so
                        // it is told apart wherever the strip stands.
                        final String path => Image.file(
                          File(path),
                          height: AppTokens.timelineText,
                          width: double.infinity,
                          fit: BoxFit.fitHeight,
                          alignment: AlignmentDirectional.centerStart,
                          repeat: ImageRepeat.repeatX,
                          matchTextDirection: false,
                          cacheHeight: AppTokens.timelineText.toInt() * 3,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.broken_image_outlined),
                        ),
                        null => Text(
                          text.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textScaler: TextScaler.noScaling,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                      },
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
      color: scheme.primary,
      child: Icon(
        Icons.drag_indicator_rounded,
        size: 16,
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

/// The marks of a stretch of the ruler, from its start: a tall one at the time
/// written over it, shorter ones between it and the next.
class _Ticks extends CustomPainter {
  const _Ticks({
    required this.parts,
    required this.apart,
    required this.until,
    required this.rtl,
    required this.major,
    required this.minor,
  });

  final int parts;
  final double apart;
  final double until;
  final bool rtl;
  final Color major;
  final Color minor;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < parts; i++) {
      final from = i * apart;
      if (from > until + .5) break;
      // Time runs the way the language reads, as the strip does.
      final x = rtl ? size.width - from : from;
      final tall = i == 0 ? AppTokens.timelineTick : AppTokens.timelineTick / 2;
      canvas.drawLine(
        Offset(x, size.height - tall),
        Offset(x, size.height),
        Paint()
          ..color = i == 0 ? major : minor
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(_Ticks old) =>
      old.parts != parts ||
      old.apart != apart ||
      old.until != until ||
      old.rtl != rtl ||
      old.major != major ||
      old.minor != minor;
}
