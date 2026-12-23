import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/mushaf_edition.dart';
import 'book_solid.dart';
import 'flip/book_flip.dart';
import 'mushaf_cover.dart';

/// The Mushaf closing on its cover and opening again.
///
/// Pulling the first page on past the start first draws the eye back until
/// the page facing it shows beside it, then swings its board over that page
/// onto the front cover, and brings the closed book to the middle. The last
/// page closes the same way onto the back cover, and the book then turns over
/// to show its front. A tap or a swipe opens it where it was. Nothing of this is saved, and the reading position
/// never moves.
///
/// The book's geometry is physical: an Arabic book opens the same way in
/// every app language, so this renderer alone places things by left and top.
class ClosingBook extends StatefulWidget {
  /// Wraps the book made by [builder].
  const ClosingBook({
    super.key,
    required this.edition,
    required this.spread,
    required this.page,
    required this.pageCount,
    this.onEnd,
    required this.facing,
    required this.builder,
    required this.canClose,
    required this.onClose,
  });

  /// The reading on the cover.
  final MushafEdition edition;

  /// Whether two pages face each other.
  final bool spread;

  /// The page the book is on. A change from elsewhere opens a closed book.
  final int page;

  /// Number of pages, to know the last one.
  final int pageCount;

  /// Told, after the frame, which end the open book stands at: null inside
  /// it, and while it closes or is closed.
  final ValueChanged<BookEnd?>? onEnd;

  /// Builds the page that faces [page] across the spine. A single page is
  /// shown without it until the book closes; two pages already face.
  final Widget Function(BuildContext context, int page) facing;

  /// Builds the open book, which hands its ends to [BookEdges] and is turned
  /// by the keyboard through the [BookController].
  final Widget Function(BookEdges edges, BookController keys) builder;

  /// Whether the book may be closed now.
  final bool Function() canClose;

  /// Called when the book begins to close.
  final VoidCallback onClose;

  @override
  State<ClosingBook> createState() => _ClosingBookState();
}

class _ClosingBookState extends State<ClosingBook>
    with TickerProviderStateMixin
    implements BookEdges {
  /// 0 open, 1 closed.
  late final AnimationController _closing = AnimationController(vsync: this);

  /// After the back cover closed: 0 shows it, 1 the front.
  late final AnimationController _over = AnimationController(vsync: this);

  final GlobalKey _live = GlobalKey();
  final GlobalKey _beside = GlobalKey();

  /// Holds the keyboard while the reader is on screen.
  final FocusNode _focus = FocusNode(debugLabel: 'Mushaf');
  final BookController _keys = BookController();
  bool _onScreen = true;

  /// The end last told to [ClosingBook.onEnd].
  BookEnd? _told;

  /// The end closed or closing, null while the book is open.
  BookEnd? _end;

  /// The open pages as they were when the closing began.
  ui.Image? _pages;

  /// A single page's facing page, pictured with it.
  ui.Image? _other;

  /// Whether the live book is painted under the cover, to be pictured again.
  bool _peeking = false;

  /// Whether an opening is under way, so a second tap does not start another.
  bool _opening = false;

  /// Where the finger took hold of the closed front cover, while it holds it.
  double? _held;

  /// The end [page] is at, or null inside the book.
  BookEnd? _endAt(int page, {required bool spread}) => page <= (spread ? 2 : 1)
      ? BookEnd.front
      : (page > widget.pageCount - (spread ? 2 : 1) ? BookEnd.back : null);

  void _tell(BookEnd? at) {
    if (at == _told) return;
    _told = at;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onEnd?.call(_told);
    });
  }

  @override
  void didUpdateWidget(ClosingBook old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page && _end != null) _reset();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final onScreen = TickerMode.valuesOf(context).enabled;
    // Back on the reader's tab: the keys are its again.
    if (onScreen && !_onScreen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
    _onScreen = onScreen;
  }

  /// The arrows turn pages the way an Arabic book goes, in every language:
  /// left on, right back. Space and Page Down go on, Page Up back. A closed
  /// book opens on Enter, Space, Escape or the arrow that goes back into it.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isMetaPressed ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final step = switch (key) {
      LogicalKeyboardKey.arrowLeft ||
      LogicalKeyboardKey.pageDown ||
      LogicalKeyboardKey.space => 1,
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.pageUp => -1,
      _ => 0,
    };
    final opens =
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.escape;
    final end = _end;
    // A held key turns pages, but only a fresh press closes or opens.
    final pressed = event is KeyDownEvent;
    if (end != null) {
      final back = step == (end == BookEnd.front ? 1 : -1);
      if (!opens && !back) return KeyEventResult.ignored;
      if (pressed) _open();
      return KeyEventResult.handled;
    }
    if (step == 0) return KeyEventResult.ignored;
    _keys.turn(step, close: pressed);
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _closing.dispose();
    _over.dispose();
    _focus.dispose();
    _pages?.dispose();
    _other?.dispose();
    super.dispose();
  }

  /// Puts the book back open at once.
  void _reset() {
    _closing
      ..stop()
      ..value = 0;
    _over
      ..stop()
      ..value = 0;
    _end = null;
    _peeking = false;
    _opening = false;
    _held = null;
    _drop();
  }

  void _drop() {
    final images = [_pages, _other];
    _pages = null;
    _other = null;
    // The frame being built may still draw them.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      for (final image in images) {
        image?.dispose();
      }
    });
  }

  void _picture() {
    _drop();
    _pages = _shot(_live);
    _other = _shot(_beside);
  }

  ui.Image? _shot(GlobalKey key) {
    final render = key.currentContext?.findRenderObject();
    if (render is! RenderRepaintBoundary || !render.hasSize) return null;
    try {
      return render.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0),
      );
    } on Object {
      // Not painted yet: the page shows as blank paper while it moves.
      return null;
    }
  }

  bool _begin(BookEnd end) {
    if (_end == end) return true;
    if (_end != null || !widget.canClose()) return false;
    _picture();
    widget.onClose();
    setState(() => _end = end);
    return true;
  }

  @override
  bool pull(BookEnd end, double amount) {
    if (!_begin(end)) return false;
    _closing
      ..stop()
      ..value = amount;
    return true;
  }

  @override
  void release(double velocity) {
    if (_end == null) return;
    _settle(_closing.value + velocity * 0.2 > 0.35, released: true);
  }

  @override
  void close(BookEnd end) {
    if (_begin(end)) _settle(true);
  }

  /// Carries [controller] to [target], at once when animations are off.
  /// A leaf let go of ([released]) is already moving, so it only slows down.
  Future<void> _move(
    AnimationController controller,
    double target, {
    bool released = false,
  }) async {
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.value = target;
      return;
    }
    final part = (target - controller.value).abs();
    // The book's own movements ease themselves along the way (_book).
    final turning = controller == _over;
    try {
      await controller
          .animateTo(
            target,
            duration:
                (turning ? AppTokens.motionBookTurn : AppTokens.motionBook) *
                math.max(part, 0.35),
            curve: released
                ? Curves.easeOut
                : (turning ? Curves.easeInOutCubic : Curves.linear),
          )
          .orCancel;
    } on TickerCanceled {
      // A hand or another move took over.
    }
  }

  Future<void> _settle(bool closed, {bool released = false}) async {
    final end = _end;
    await _move(_closing, closed ? 1 : 0, released: released);
    if (!mounted || _end != end) return;
    if (!closed && _closing.value == 0) {
      setState(_reset);
    } else if (closed && _closing.value == 1) {
      if (end == BookEnd.back) await _move(_over, 1);
    }
    if (mounted) setState(() {});
  }

  /// Pictures the open pages afresh: the screen, theme or reading may have
  /// changed while the book lay closed. The live book is painted for a frame
  /// under the cover to be pictured.
  Future<void> _repicture() async {
    setState(() => _peeking = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || _end == null) return;
    _picture();
    setState(() => _peeking = false);
  }

  /// Whether the book is moving by itself, so a hand waits.
  bool get _busy => _opening || _closing.isAnimating;

  /// Opens a closed book where it was.
  Future<void> _open() async {
    if (_end == null || _busy) return;
    _opening = true;
    try {
      await _repicture();
      if (!mounted || _end == null) return;
      if (_over.value > 0) await _move(_over, 0);
      if (!mounted || _end == null) return;
      await _settle(false);
    } finally {
      _opening = false;
    }
  }

  /// A closed front cover is opened by hand, following the finger. A book
  /// closed at its back has to turn over first, so a swipe just opens it.
  void _take(DragStartDetails details) {
    if (_end == null || _busy) return;
    if (_end == BookEnd.back) {
      _open();
      return;
    }
    _held = details.globalPosition.dx;
    _repicture();
  }

  void _lift(DragUpdateDetails details, double leafWidth) {
    final held = _held;
    if (held == null) return;
    // A drag to the right opens an Arabic book's front cover.
    final opened = (details.globalPosition.dx - held) / leafWidth;
    _closing.value = (1 - opened).clamp(0.0, 1.0);
  }

  void _letGo(double velocity) {
    if (_held == null) return;
    _held = null;
    _settle(_closing.value - velocity * 0.2 > 0.65, released: true);
  }

  @override
  Widget build(BuildContext context) {
    final end = _end;
    final open = end == null;
    _tell(open ? _endAt(widget.page, spread: widget.spread) : null);
    final live = IgnorePointer(
      ignoring: !open,
      child: ExcludeSemantics(
        excluding: !open,
        child: Opacity(
          opacity: open || _peeking ? 1 : 0,
          child: RepaintBoundary(
            key: _live,
            // A touch on the book takes the keyboard back.
            child: Listener(
              onPointerDown: (_) => _focus.requestFocus(),
              child: widget.builder(this, _keys),
            ),
          ),
        ),
      ),
    );
    final at = _endAt(widget.page, spread: widget.spread);
    final beside = widget.spread || at == null
        ? null
        : widget.page + (at == BookEnd.front ? 1 : -1);
    return PopScope(
      canPop: open || !TickerMode.valuesOf(context).enabled,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _open();
      },
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Built on arriving at an end and hidden under the open page, so
            // it is ready to be pictured when the book begins to close.
            if (beside != null) ...[
              IgnorePointer(
                child: ExcludeSemantics(
                  child: ExcludeFocus(
                    child: RepaintBoundary(
                      key: _beside,
                      child: widget.facing(context, beside),
                    ),
                  ),
                ),
              ),
              ColoredBox(color: Theme.of(context).colorScheme.surface),
            ] else ...const [SizedBox.shrink(), SizedBox.shrink()],
            live,
            if (end != null)
              Semantics(
                button: true,
                label: context.l10n.mushafCoverOpen,
                value: widget.edition.name(
                  Localizations.localeOf(context).languageCode,
                ),
                onTap: _open,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final leafWidth = widget.spread
                        ? constraints.maxWidth / 2
                        : constraints.maxWidth;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _open,
                      onHorizontalDragStart: _take,
                      onHorizontalDragUpdate: (d) => _lift(d, leafWidth),
                      onHorizontalDragEnd: (d) =>
                          _letGo(d.velocity.pixelsPerSecond.dx / leafWidth),
                      onHorizontalDragCancel: () => _letGo(0),
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_closing, _over]),
                        builder: (context, _) =>
                            _book(constraints.biggest, end),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// How far [progress] is through the stretch from [from] to [to], eased.
  static double _part(double progress, double from, double to, Curve curve) =>
      curve.transform(((progress - from) / (to - from)).clamp(0.0, 1.0));

  /// The book [_closing] of the way shut in a room of [size]: the block of
  /// the pages that stay, and the board or leaf still in the air over it, all
  /// seen by one eye.
  ///
  /// Three movements overlap along the way: the eye draws back until both
  /// facing pages show, the board swings over and lands, and the closed book
  /// comes to the middle.
  Widget _book(Size size, BookEnd end) {
    final scheme = Theme.of(context).colorScheme;
    final binding = mushafBindingOf(widget.edition);
    final front = end == BookEnd.front;
    final progress = _closing.value;
    final back = _part(progress, 0, 0.34, Curves.easeInOutSine);
    // Gathers speed, as a board falling shut does.
    final swung = _part(progress, 0.2, 0.8, const Cubic(0.45, 0, 0.75, 0.75));
    final closed = _part(progress, 0.68, 1, Curves.easeInOutCubic);
    final openLeaf = Size(
      widget.spread ? size.width / 2 : size.width,
      size.height,
    );
    final closedWidth = math.min(
      openLeaf.width * AppTokens.closedBookRoom,
      size.height * AppTokens.closedBookRoom / AppTokens.closedBookTallness,
    );
    // Never larger than the closed book, so the board in the air, nearer the
    // eye, stays on the screen.
    final facingWidth = math.min(
      size.width * AppTokens.facingPagesRoom / 2,
      closedWidth,
    );
    // A page's shape goes over to the board's all the way, so neither is ever
    // squeezed at once.
    final shape = ui.lerpDouble(
      openLeaf.height / openLeaf.width,
      AppTokens.closedBookTallness,
      Curves.easeInOutSine.transform(progress),
    )!;
    final width = ui.lerpDouble(
      ui.lerpDouble(openLeaf.width, facingWidth, back)!,
      closedWidth,
      closed,
    )!;
    final leaf = Size(width, width * shape);
    // Open, the spine is between two pages, or at the single page's side.
    final openSpine = widget.spread
        ? size.width / 2
        : (front ? 0.0 : size.width);
    final closedSpine = size.width / 2 + (front ? 1 : -1) * closedWidth / 2;
    final spine = ui.lerpDouble(
      ui.lerpDouble(openSpine, size.width / 2, back)!,
      closedSpine,
      closed,
    )!;
    // The middle of the pages that stay: the first page lies right of the
    // spine and closes onto what is left of it, the last the other way.
    final middle = Offset(
      spine + (front ? -1 : 1) * leaf.width / 2,
      size.height / 2,
    );

    // Closed, the book is turned and tipped a little so its thickness shows.
    // After the back cover it turns over, spine first, to its front.
    final side = front ? -1.0 : 1.0;
    final turned = _over.value;
    final rest = side * AppTokens.closedBookYaw;
    final over = -math.pi - AppTokens.closedBookYaw;
    final yaw = turned > 0 ? ui.lerpDouble(rest, over, turned)! : rest * closed;
    final pose = BookPose(
      yaw: yaw,
      pitch: -AppTokens.closedBookPitch * closed,
      // The eye stands as many widths away whatever the book's size.
      eye: 6 * leaf.width,
    );
    final depth = closedWidth * AppTokens.closedBookDepth * back;
    // Down on the block: from here the closed book alone moves.
    final landed = swung >= 1;
    // The book gives once as its board lands.
    final shut = _opening
        ? 1.0
        : 1 -
              0.03 *
                  math.sin(math.pi * _part(progress, 0.8, 0.92, Curves.linear));
    // How much of the table the board still in the air lies over.
    final standing = math.max(0.0, math.cos(swung * math.pi));
    // The leather showing round the open pages.
    final rim = AppTokens.openBookRim * back * (1 - closed);

    final Widget face = landed
        ? MushafCover(
            edition: widget.edition,
            front: front,
            spineOnRight: front,
          )
        : _sheet(
            left: front,
            staying: true,
            scheme: scheme,
            binding: binding,
            rim: rim,
            gutter: 0.14 * back + 0.3 * math.sin(math.pi * swung),
          );

    return ColoredBox(
      color: scheme.surface,
      child: Transform.scale(
        scale: shut,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The shadow it throws on the table.
            Positioned.fromRect(
              rect: Rect.fromCenter(
                center: middle.translate(0, 14 * back),
                // As wide as what the turned book shows.
                width:
                    leaf.width * math.cos(yaw).abs() +
                    depth * math.sin(yaw).abs(),
                height: leaf.height,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: scheme.shadow.withValues(alpha: 0.45 * back),
                      blurRadius: 28,
                    ),
                  ],
                ),
              ),
            ),
            // And the one under the open board, narrowing as it stands.
            if (swung < 0.5)
              Positioned.fromRect(
                rect: Rect.fromCenter(
                  center: middle.translate(
                    (front ? 1 : -1) * leaf.width * (1 + standing) / 2,
                    14 * back,
                  ),
                  width: leaf.width * standing,
                  height: leaf.height,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: scheme.shadow.withValues(
                          alpha: 0.45 * back * standing,
                        ),
                        blurRadius: 28,
                      ),
                    ],
                  ),
                ),
              ),
            ...bookSolid(
              middle: middle,
              size: leaf,
              depth: depth,
              pose: pose,
              binding: binding,
              spineTitle: context.l10n.mushafCoverTitle,
              spineOnRight: front,
              face: face,
              under: MushafCover(
                edition: widget.edition,
                front: !front,
                spineOnRight: !front,
              ),
            ),
            if (!landed)
              ...bookLeaf(
                middle: middle,
                size: leaf,
                depth: depth,
                pose: pose,
                hingeOnRight: front,
                edge: binding.leatherDeep,
                thickness: depth * 0.18,
                angle: swung * math.pi,
                // Its page until it stands, then the cover on its back.
                child: swung > 0.5
                    // Seen from behind, so drawn mirrored to read right.
                    ? Transform.flip(
                        flipX: true,
                        child: MushafCover(
                          edition: widget.edition,
                          front: front,
                          spineOnRight: front,
                        ),
                      )
                    : DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          // It darkens as it turns from the light.
                          color: scheme.shadow.withValues(
                            alpha: 0.3 * math.sin(swung * math.pi),
                          ),
                        ),
                        child: _sheet(
                          left: !front,
                          staying: false,
                          scheme: scheme,
                          binding: binding,
                          rim: rim,
                          gutter: 0.14 * back,
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }

  /// A page of the open book as pictured, lying [left] of the spine or right
  /// of it: the one [staying] on the block, or the one that swings over. It
  /// keeps its proportions on a leaf of another shape, over its paper, with
  /// [rim] of leather round its outer edges and a shade into the [gutter].
  Widget _sheet({
    required bool left,
    required bool staying,
    required ColorScheme scheme,
    required MushafBinding binding,
    required double rim,
    required double gutter,
  }) {
    // Two facing pages are two halves of one picture; a single page and the
    // page facing it are a picture each.
    final image = widget.spread || !staying ? _pages : _other;
    final wide = widget.spread ? 2 : 1;
    final Widget? page = image == null
        ? null
        : FittedBox(
            child: SizedBox(
              width: image.width / wide,
              height: image.height.toDouble(),
              child: ClipRect(
                child: OverflowBox(
                  maxWidth: image.width.toDouble(),
                  alignment: FractionalOffset(
                    widget.spread && !left ? 1 : 0,
                    0.5,
                  ),
                  child: RawImage(
                    image: image,
                    width: image.width.toDouble(),
                    height: image.height.toDouble(),
                  ),
                ),
              ),
            ),
          );
    // Toward the spine: a left page's is on its right.
    final spineAt = FractionalOffset(left ? 1 : 0, 0.5);
    final awayAt = FractionalOffset(left ? 0 : 1, 0.5);
    return LayoutBuilder(
      builder: (context, constraints) {
        final Size(:width, :height) = constraints.biggest;
        return ColoredBox(
          color: binding.leather,
          child: Align(
            alignment: spineAt,
            child: SizedBox(
              width: math.max(0, width - rim),
              height: math.max(0, height - 2 * rim),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: spineAt,
                    end: awayAt,
                    colors: [
                      scheme.shadow.withValues(alpha: gutter.clamp(0.0, 1.0)),
                      scheme.shadow.withValues(alpha: 0),
                    ],
                    stops: const [0, 0.45],
                  ),
                ),
                child: ColoredBox(color: scheme.surface, child: page),
              ),
            ),
          ),
        );
      },
    );
  }
}
