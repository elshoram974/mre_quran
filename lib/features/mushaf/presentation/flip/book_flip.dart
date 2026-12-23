import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'book_geometry.dart';
import 'curl_mesh.dart';
import 'page_curl_painter.dart';
import 'paper_shade_painter.dart';

/// Builds one page of the book.
typedef BookPageBuilder = Widget Function(BuildContext context, int page);

/// An end of the book, past which there is only its cover.
enum BookEnd {
  /// Before the first page.
  front,

  /// After the last page.
  back,
}

/// What takes a turn past either end of a [BookFlip]: its covers.
abstract interface class BookEdges {
  /// The hand has pulled [amount] page widths past [end]. False when the
  /// book cannot be closed now.
  bool pull(BookEnd end, double amount);

  /// The hand let go, moving [velocity] page widths a second toward closing.
  void release(double velocity);

  /// Closes past [end] without a hand (a screen reader action).
  void close(BookEnd end);
}

/// Turns a [BookFlip] without a hand, for the keyboard.
class BookController {
  void Function(int by, bool close)? _turn;

  /// Turns [by] steps: one on, or minus one back. Past an end it closes the
  /// book, unless [close] is false. A turn already under way is let finish.
  void turn(int by, {bool close = true}) => _turn?.call(by, close);
}

/// A book that turns its pages like paper.
///
/// The book opens right to left. A drag to the right turns forward. In spread
/// mode the left-hand page is lifted by its outer (left) edge: that edge rolls
/// up and folds back over the page toward the spine, showing the next page on
/// its back, while the part between the fold and the spine stays flat. The
/// fold travels to the spine, and the leaf lands on the right. A drag to the
/// left turns back, the mirror image: the right-hand page is lifted by its
/// right edge and folds over toward the spine, showing the page before. The
/// paper folds and never stretches (see [CurlFold]); held near a corner, it
/// lifts that corner first.
///
/// Single mode shows one page of that open book at a time, and moves the way
/// the reader's eyes and hands would. Going from a right-hand (odd) page to the
/// page facing it slides across the open book: nothing turns. Going from a
/// left-hand (even) page to the next one turns the leaf: the even page lifts,
/// swings over the spine onto the page before it, and lands showing the next
/// page on its back while the page after appears underneath; the view follows
/// the sheet across. Going back does the same in reverse. A drag to the left
/// turns back. Letting go finishes or undoes the turn with a spring that
/// keeps the speed of the hand. One gesture turns at most one step: one page,
/// or one pair of facing pages.
///
/// Every page is drawn as the side of the book it is: darker toward the
/// spine, with the edges of the pages lying under it showing at its outer
/// edge, more of them the further into the book that side is.
///
/// The sheet is drawn from snapshots of the pages, so any widget can be a page.
/// The neighbouring pages stay built underneath the visible ones so a snapshot
/// is ready the moment a drag starts.
///
/// [pageBuilder] runs once for each page the book keeps, not on every frame of
/// a turn: the frames of a turn only move and paint the pages it already has.
/// The pages are built afresh when the book is rebuilt by its parent or when
/// something [pageBuilder] read from the context changes.
///
/// [page] is the page the book should rest on. [onPageChanged] reports the
/// right-hand page whenever a turn settles.
class BookFlip extends StatefulWidget {
  /// Creates a book of [pageCount] pages resting on [page].
  const BookFlip({
    super.key,
    required this.pageCount,
    required this.spread,
    required this.page,
    required this.pageBuilder,
    required this.onPageChanged,
    this.paper,
    this.realistic = true,
    this.nextLabel,
    this.previousLabel,
    this.onTurnStart,
    this.edges,
    this.controller,
  });

  /// Number of pages.
  final int pageCount;

  /// Whether two pages face each other.
  final bool spread;

  /// The page the book rests on, 1-based.
  final int page;

  /// Builds a page. Called with the book's own context, once per page kept
  /// (see [BookFlip]).
  final BookPageBuilder pageBuilder;

  /// Called with the right-hand page after a turn settles.
  final ValueChanged<int> onPageChanged;

  /// Colour of the paper behind every page. Defaults to the theme surface.
  final Color? paper;

  /// Whether pages bend and turn like paper. When false, pages slide.
  final bool realistic;

  /// Screen reader label of the "next page" action.
  final String? nextLabel;

  /// Screen reader label of the "previous page" action.
  final String? previousLabel;

  /// Called when a turn begins, by a drag or an action, before anything moves.
  final VoidCallback? onTurnStart;

  /// Turns the book from outside.
  final BookController? controller;

  /// Takes a turn past either end. Without it the book stops there.
  final BookEdges? edges;

  @override
  State<BookFlip> createState() => _BookFlipState();
}

class _BookFlipState extends State<BookFlip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _settle = AnimationController.unbounded(
    vsync: this,
  )..addListener(_onTick);

  final Map<int, GlobalKey> _keys = {};

  /// The pages as [BookFlip.pageBuilder] built them, by number. A frame of a
  /// turn hands the same widgets back, so the framework skips the pages
  /// entirely instead of building each of them again, many times a second.
  final Map<int, Widget> _pages = {};
  late BookGeometry _geometry = _makeGeometry();
  late double _position = _geometry.stepOfPage(widget.page).toDouble();
  bool _dragging = false;

  /// The end the drag in hand is pulling past, and how far.
  BookEnd? _pulling;
  double _pulled = 0;
  late int _dragStartStep = _position.round();
  int _reportedStep = 0;

  /// The step whose leaf is in the air, or null while the book is at rest.
  int? _liftedStep;

  /// Whether the leaf in the air was lifted off the right-hand side, turning
  /// back. It is the side the hand took it from and stays so until the leaf
  /// lies down again, whichever way the hand then moves.
  bool _fromRight = false;

  /// Where along its free edge the hand holds the leaf in the air: -1 top
  /// corner, 0 middle, 1 bottom corner.
  double _grip = 0;

  /// The grip the next leaf to lift will be held by.
  double _nextGrip = _actionGrip;

  /// A turn by a screen reader action is drawn as a hand would make it, from
  /// low on the edge.
  static const double _actionGrip = 0.5;

  /// How far a leaf must be off its page to count as lifted.
  static const double _rest = 0.0005;

  ui.Image? _front;
  ui.Image? _back;
  int? _textureStep;

  /// The pages drawn, not hidden, in the frame last painted. Only these are
  /// snapshotted. A hidden page sits under a clear [Opacity], which does not
  /// paint it, so its layer keeps what it showed when it was last painted:
  /// a highlight since cleared, the theme before, the page before it loaded.
  /// The framework's own flag for this, [RenderObject.debugNeedsPaint], is
  /// always false outside debug builds, so the book keeps its own.
  Set<int> _painted = const {};

  /// The pages drawn, not hidden, in the frame being built. They become
  /// [_painted] once that frame has been painted.
  Set<int> _drawn = const {};
  bool _paintPending = false;

  double _pixelRatio = 1;

  BookGeometry _makeGeometry() =>
      BookGeometry(pageCount: widget.pageCount, spread: widget.spread);

  @override
  void initState() {
    super.initState();
    _reportedStep = _position.round();
    widget.controller?._turn = _byController;
  }

  void _byController(int by, bool close) {
    if (_dragging || _settle.isAnimating) return;
    _turn(by, close: close);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The pages may depend on what the builder read from the book's context.
    _pages.clear();
  }

  @override
  void didUpdateWidget(BookFlip old) {
    super.didUpdateWidget(old);
    widget.controller?._turn = _byController;
    // A new builder may build different pages.
    _pages.clear();
    final geometry = _makeGeometry();
    final changedMode =
        geometry.spread != _geometry.spread ||
        geometry.pageCount != _geometry.pageCount;
    _geometry = geometry;
    final target = geometry.stepOfPage(widget.page);
    if (changedMode ||
        (!_dragging && !_settle.isAnimating && target != _reportedStep)) {
      _settle.stop();
      _disposeTextures();
      _position = target.toDouble();
      _liftedStep = null;
      _reportedStep = target;
    }
  }

  @override
  void dispose() {
    _settle.dispose();
    _disposeTextures();
    super.dispose();
  }

  GlobalKey _keyFor(int page) => _keys.putIfAbsent(page, GlobalKey.new);

  /// Page [number] as the builder made it, built once and then handed back
  /// as it is. The builder gets the book's own context, so whatever it reads
  /// from there clears the pages when it changes (see
  /// [didChangeDependencies]).
  Widget _page(int number) => _pages.putIfAbsent(
    number,
    () => KeyedSubtree(
      key: ValueKey<int>(number),
      child: widget.pageBuilder(context, number),
    ),
  );

  void _disposeTextures() {
    final front = _front;
    final back = _back;
    _front = null;
    _back = null;
    _textureStep = null;
    // The frame being built may still hold the old painter; free its
    // images once that frame is done.
    if (front != null || back != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        front?.dispose();
        back?.dispose();
      });
    }
  }

  ui.Image? _snapshot(int? page) {
    if (page == null) return null;
    // Not painted in the last frame: what its layer holds may be old. The
    // turn draws it now and asks again on its next frame.
    if (!_painted.contains(page)) return null;
    final render = _keys[page]?.currentContext?.findRenderObject();
    if (render is! RenderRepaintBoundary || !render.hasSize) return null;
    try {
      return render.toImageSync(pixelRatio: _pixelRatio);
    } on Object {
      // The page has not been painted yet, or (in a debug build) changed
      // since. The turn asks again on its next frame.
      return null;
    }
  }

  /// Notes that the pages in [drawn] are drawn in the frame being built, and
  /// once it is painted that they may be snapshotted.
  void _drawing(Set<int> drawn) {
    _drawn = drawn;
    if (_paintPending) return;
    _paintPending = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _paintPending = false;
      _painted = _drawn;
    });
  }

  /// Whether going from [step] to [step] + 1 turns a leaf. In single mode
  /// only a left-hand (even) page turns; a right-hand page slides to the page
  /// facing it in the same spread.
  bool _turnsLeaf(int step) => _geometry.spread || (step + 1).isEven;

  /// Takes the snapshots a turn between [step] and [step] + 1 needs: the
  /// page that lifts, and the page on its back.
  void _ensureTextures(int step) {
    if (!widget.realistic || !_turnsLeaf(step)) return;
    if (_textureStep == step && _front != null) return;
    _disposeTextures();
    // The leaf that turns is the left-hand page: a spread's left page, or
    // the single page on screen.
    final front = _snapshot(
      _geometry.spread ? _geometry.leftPage(step) : _geometry.rightPage(step),
    );
    if (front == null) return;
    // Its back is the page that follows it. Past the last page there is
    // none, and the back is blank paper.
    final following = _geometry.rightPage(step + 1);
    final back = _snapshot(following);
    if (following != null && back == null) {
      // That page is built but not painted yet; it is being painted for
      // this turn now. Take both faces together on the next frame, never a
      // sheet with a blank back.
      front.dispose();
      return;
    }
    _front = front;
    _back = back;
    _textureStep = step;
  }

  /// Moves the book to [next]. A leaf that leaves its page now is lifted off
  /// the side it lay on: the left going forward, the right going back, and
  /// by the grip of the hand that moved it.
  void _moveTo(double next) {
    final step = next.floor();
    if (next - step <= _rest) {
      _liftedStep = null;
    } else if (_liftedStep != step) {
      _liftedStep = step;
      // Coming from the step after, the leaf lay on the right.
      _fromRight = _position > step + 0.5;
      _grip = _nextGrip;
    }
    _position = next;
  }

  void _onTick() {
    final next = _geometry.clampPosition(_settle.value);
    final step = next.floor();
    if (next - step > _rest) _ensureTextures(step);
    setState(() => _moveTo(next));
  }

  void _report() {
    final step = _position.round();
    if (step == _reportedStep) return;
    _reportedStep = step;
    widget.onPageChanged(_geometry.pageOfStep(step));
  }

  void _dragStart(DragStartDetails details, double height) {
    _settle.stop();
    _dragging = true;
    _pulling = null;
    _pulled = 0;
    _dragStartStep = _position.round();
    // Held high on the edge the top corner leads, held low the bottom one.
    _nextGrip = height > 0
        ? (details.localPosition.dy / height * 2 - 1).clamp(-1.0, 1.0)
        : 0;
    widget.onTurnStart?.call();
  }

  /// Gives the drag to the cover when it starts past an end of the book. Once
  /// given it stays there; a drag that started inside never closes the book.
  bool _pullPast(DragUpdateDetails details, double width) {
    final edges = widget.edges;
    if (edges == null) return false;
    final leafWidth = _geometry.spread ? width / 2 : width;
    var end = _pulling;
    if (end == null) {
      if ((_position - _dragStartStep).abs() > _rest) return false;
      if (_dragStartStep == 0 && details.delta.dx < 0) {
        end = BookEnd.front;
      } else if (_dragStartStep == _geometry.stepCount - 1 &&
          details.delta.dx > 0) {
        end = BookEnd.back;
      } else {
        return false;
      }
    }
    final toward = end == BookEnd.front ? -details.delta.dx : details.delta.dx;
    final pulled = _pulled + toward / leafWidth;
    if (!edges.pull(end, pulled.clamp(0.0, 1.0))) return false;
    _pulling = end;
    _pulled = pulled;
    return true;
  }

  void _dragUpdate(DragUpdateDetails details, double width) {
    if (_pullPast(details, width)) return;
    // A drag to the right turns forward. A leaf is light under the finger:
    // a full width of travel is a bit more than a full turn. Two facing
    // pages sliding past keep exactly to the finger.
    final leaf =
        _geometry.spread ||
        _turnsLeaf(
          details.delta.dx < 0 ? _position.ceil() - 1 : _position.floor(),
        );
    var next = _position + details.delta.dx / (width * (leaf ? 0.7 : 1.0));
    next = next.clamp(_dragStartStep - 1.0, _dragStartStep + 1.0);
    next = _geometry.clampPosition(next);
    final step = next.floor();
    if (next - step > _rest) _ensureTextures(step);
    setState(() => _moveTo(next));
  }

  void _dragEnd(DragEndDetails details, double width) {
    _dragging = false;
    final end = _pulling;
    if (end != null) {
      _pulling = null;
      final speed =
          details.velocity.pixelsPerSecond.dx /
          (_geometry.spread ? width / 2 : width);
      widget.edges?.release(end == BookEnd.front ? -speed : speed);
      return;
    }
    final velocity = details.velocity.pixelsPerSecond.dx / (width * 0.7);
    final projected = _position + velocity * 0.18;
    final target = _geometry.clampPosition(
      projected.roundToDouble().clamp(
        _dragStartStep - 1.0,
        _dragStartStep + 1.0,
      ),
    );
    _animateTo(target, velocity);
  }

  void _animateTo(double target, [double velocity = 0]) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _settle.stop();
      setState(() => _moveTo(target));
      _finish();
      return;
    }
    _settle.value = _position;
    final spring = SpringSimulation(
      // Slightly under-damped: the sheet settles with a little life.
      const SpringDescription(mass: 1, stiffness: 190, damping: 24),
      _position,
      target,
      velocity,
    );
    _settle.animateWith(spring).whenComplete(() {
      if (!mounted || _dragging) return;
      setState(() => _moveTo(target));
      _finish();
    });
  }

  void _finish() {
    _disposeTextures();
    _report();
  }

  void _turn(int by, {bool close = true}) {
    widget.onTurnStart?.call();
    final base = _position.round();
    _dragStartStep = base;
    _nextGrip = _actionGrip;
    final target = _geometry.clampPosition((base + by).toDouble());
    if (target == base && widget.edges != null) {
      if (close) widget.edges!.close(by < 0 ? BookEnd.front : BookEnd.back);
      return;
    }
    _animateTo(target);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final paper = widget.paper ?? scheme.surface;
    final shade = scheme.shadow;
    _pixelRatio = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final spread = _geometry.spread;
        final half = width / 2;
        final lastStep = _geometry.stepCount - 1;
        final k = _position.floor().clamp(0, lastStep);
        final f = k >= lastStep ? 0.0 : (_position - k).clamp(0.0, 1.0);
        final turning = f > 0.0005 && _front != null && _textureStep == k;
        final rest = _position.round().clamp(0, lastStep);
        // Single mode, within one spread: the two facing pages slide.
        final sliding = !spread && f > 0.0005 && !_turnsLeaf(k);
        // A leaf is about to turn and its sheet has no snapshots yet: the
        // pages that may be its two faces, whichever way the hand goes, must
        // be painted so a snapshot can be taken of them.
        final snapshotting =
            (_dragging || _settle.isAnimating) && _front == null && !sliding;
        final faces = <int>{
          if (snapshotting)
            for (final s in [rest - 1, rest]) ...[
              ?(spread ? _geometry.leftPage(s) : _geometry.rightPage(s)),
              ?_geometry.rightPage(s + 1),
            ],
        };

        // Pages that must stay built so a snapshot is always ready: the
        // current step and the steps on either side. Single mode also keeps
        // the page that faces the turning sheet.
        final needed = <int>{
          for (
            var s = rest - (spread ? 1 : 2);
            s <= rest + (spread ? 1 : 2);
            s++
          ) ...[?_geometry.rightPage(s), ?_geometry.leftPage(s)],
        };

        // Pages that are visible now. While a sheet turns, the pages under it
        // are the next step's left page and this step's right page (spread),
        // or just the next page (single).
        final visible = <int>{};
        if (sliding) {
          visible.addAll([
            ?_geometry.rightPage(k),
            ?_geometry.rightPage(k + 1),
          ]);
        } else if (turning && spread) {
          visible.addAll([?_geometry.rightPage(k), ?_geometry.leftPage(k + 1)]);
        } else if (turning) {
          // The sheet's back shows the next page; under it lies the page after.
          visible.addAll([?_geometry.rightPage(k + 2)]);
        } else if (spread) {
          visible.addAll([
            ?_geometry.rightPage(rest),
            ?_geometry.leftPage(rest),
          ]);
        } else {
          visible.addAll([?_geometry.rightPage(rest)]);
        }

        // In single mode the sheet swings past the spine onto the facing page,
        // the one before it, which slides into view with the sheet.
        final facing = turning && !spread ? _geometry.rightPage(k - 1) : null;

        // Each page sits in the slot its number says: odd on the right half,
        // even on the left half in spread mode, the whole area in single mode.
        Widget slot(int pageNumber, {required bool hidden}) {
          final isFacing = pageNumber == facing;
          final right = pageNumber.isOdd;
          final child = RepaintBoundary(
            key: _keyFor(pageNumber),
            // The shading is part of the page, so the sheet a turn lifts
            // carries it.
            child: CustomPaint(
              foregroundPainter: PaperShadePainter(
                rightHand: right,
                shade: shade,
                // The pages already turned lie under the right-hand page;
                // the pages still to come lie under the left-hand one.
                stack: right
                    ? pageNumber / widget.pageCount
                    : 1 - pageNumber / widget.pageCount,
              ),
              child: ColoredBox(color: paper, child: _page(pageNumber)),
            ),
          );
          final content = IgnorePointer(
            ignoring: hidden || isFacing,
            // A page under the visible one is kept built, so it is ready,
            // but painted only while a turn may need a snapshot of it. At
            // rest and once the snapshots are taken it costs nothing to
            // draw. Opacity, not Offstage: a page off stage has its tickers
            // and its provider subscriptions paused, and coming back on
            // stage mid-turn read a closed subscription.
            child: Opacity(
              opacity: hidden && !faces.contains(pageNumber) ? 0 : 1,
              child: child,
            ),
          );
          if (isFacing) {
            // Beyond the spine: one page width past the reading start.
            return PositionedDirectional(
              key: ValueKey<String>('slot-$pageNumber'),
              start: -width,
              width: width,
              top: 0,
              bottom: 0,
              child: content,
            );
          }
          return spread
              ? PositionedDirectional(
                  key: ValueKey<String>('slot-$pageNumber'),
                  start: right ? 0 : half,
                  width: half,
                  top: 0,
                  bottom: 0,
                  child: content,
                )
              : Positioned.fill(
                  key: ValueKey<String>('slot-$pageNumber'),
                  // Right to left: the facing page comes in from the left as
                  // the current one moves out to the right.
                  child: sliding && !hidden
                      ? Transform.translate(
                          offset: Offset(
                            (pageNumber == k + 1 ? f : f - 1) * width,
                            0,
                          ),
                          child: content,
                        )
                      : content,
                );
        }

        // Pages the book no longer keeps are let go.
        _pages.removeWhere(
          (number, _) => widget.realistic
              ? !needed.contains(number) && number != facing
              : !_slidePages(k, f).contains(number),
        );

        final ordered = needed.toList()..sort();
        if (widget.realistic) {
          _drawing({...visible, ?facing, ...faces});
        }
        final children = !widget.realistic
            ? const <Widget>[]
            : <Widget>[
                for (final n in ordered)
                  if (!visible.contains(n) && n != facing)
                    slot(n, hidden: true),
                ?facing == null ? null : slot(facing, hidden: false),
                for (final n in ordered)
                  if (visible.contains(n)) slot(n, hidden: false),
              ];

        if (turning && widget.realistic) {
          children.add(
            PositionedDirectional(
              // The turning sheet is the left half in spread mode and the
              // whole area in single mode, hinged on the spine.
              start: spread ? half : 0,
              width: spread ? half : width,
              top: 0,
              bottom: 0,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: PageCurlPainter(
                    progress: f,
                    front: _front!,
                    back: _back,
                    pixelRatio: _pixelRatio,
                    paper: paper,
                    shadow: shade,
                    fromRight: _fromRight,
                    grip: _grip,
                  ),
                  size: Size(spread ? half : width, height),
                ),
              ),
            ),
          );
        }

        // In single mode the view follows the sheet as it lands, so the page
        // on its back ends up in front of the reader. It pans once the fold
        // is well under way. Going back is the mirror image of going
        // forward: the leaf was lifted off the right-hand side, so the view
        // stays where it is while that edge lifts and pans as it folds over.
        double followed(double turned) =>
            width *
            Curves.easeInOutCubic.transform(
              ((turned - 0.25) / 0.75).clamp(0.0, 1.0),
            );
        final shift = turning && !spread
            ? (_fromRight ? width - followed(1 - f) : followed(f))
            : 0.0;

        final Widget content = widget.realistic
            ? Transform.translate(
                offset: Offset(-shift, 0),
                // The facing page and the landing sheet lie past the edge.
                child: Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: children,
                ),
              )
            : _slide(context, paper: paper, k: k, f: f, width: width);

        return Semantics(
          customSemanticsActions: {
            if (widget.nextLabel != null)
              CustomSemanticsAction(label: widget.nextLabel!): () => _turn(1),
            if (widget.previousLabel != null)
              CustomSemanticsAction(label: widget.previousLabel!): () =>
                  _turn(-1),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (d) => _dragStart(d, height),
            onHorizontalDragUpdate: (d) => _dragUpdate(d, width),
            onHorizontalDragEnd: (d) => _dragEnd(d, width),
            onHorizontalDragCancel: () {
              if (_pulling == null) return;
              _pulling = null;
              widget.edges?.release(0);
            },
            // The book opens right to left in every app language.
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: ClipRect(
                clipper: const _SideClip(),
                child: ColoredBox(color: paper, child: content),
              ),
            ),
          ),
        );
      },
    );
  }

  /// The pages the plain slide shows with the book at [k] + [f]: one step at
  /// rest, two while sliding.
  Set<int> _slidePages(int k, double f) {
    final steps = f >= 0.0005 ? [k, k + 1] : [_position.round()];
    return {
      for (final s in steps) ...[
        ?_geometry.rightPage(s),
        if (_geometry.spread) ?_geometry.leftPage(s),
      ],
    };
  }

  /// Plain sliding pages, used when realistic turning is off.
  Widget _slide(
    BuildContext context, {
    required Color paper,
    required int k,
    required double f,
    required double width,
  }) {
    Widget page(int? number) => number == null
        ? const SizedBox.shrink()
        : ColoredBox(color: paper, child: _page(number));

    Widget step(int s) => _geometry.spread
        ? Row(
            children: [
              Expanded(child: page(_geometry.rightPage(s))),
              Expanded(child: page(_geometry.leftPage(s))),
            ],
          )
        : page(_geometry.rightPage(s));

    // One layer per step on screen, each under its own key and always inside
    // the same kind of parent. A page then stays the same element from rest,
    // through the slide, to rest again: its state, its scroll offset and its
    // decoded artwork are kept. Building a different tree at rest and while
    // sliding would throw the page away and build it afresh at both ends of
    // every turn.
    final sliding = f >= 0.0005;
    final rest = _position.round();
    Widget layer(int s, double dx) => Transform.translate(
      key: ValueKey<String>('step-$s'),
      offset: Offset(dx, 0),
      child: step(s),
    );
    // Right to left: the next step comes in from the left as the current one
    // moves out to the right.
    return Stack(
      fit: StackFit.expand,
      children: sliding
          ? [layer(k, f * width), layer(k + 1, (f - 1) * width)]
          : [layer(rest, 0)],
    );
  }
}

/// Clips the sides of the book but not its top and bottom, so a leaf folded
/// over from a corner, whose flap rises a little past the page, is not cut
/// off.
class _SideClip extends CustomClipper<Rect> {
  const _SideClip();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, -size.height * 0.1, size.width, size.height * 1.1);

  @override
  bool shouldReclip(_SideClip old) => false;
}
