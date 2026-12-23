import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/mushaf_edition.dart';
import 'book_solid.dart';
import 'close_hint.dart';
import 'flip/book_flip.dart';
import 'mushaf_cover.dart';

/// The Mushaf closing on its cover and opening again.
///
/// Pulling the first page on past the start folds it over onto the front
/// cover; pulling the last page past the end folds it onto the back cover,
/// and the closed book then turns over to show its front. A tap or a swipe
/// opens it where it was. Nothing of this is saved, and the reading position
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
    this.placeHint,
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

  /// Places the closing hint over the book; at its foot when not given.
  final Widget Function(Widget hint)? placeHint;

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

  /// The settling of the closed book once its cover lands.
  late final AnimationController _thud = AnimationController(
    vsync: this,
    duration: AppTokens.motionBookThud,
  );

  /// After the back cover closed: 0 shows it, 1 the front.
  late final AnimationController _over = AnimationController(vsync: this);

  final GlobalKey _live = GlobalKey();

  /// Holds the keyboard while the reader is on screen.
  final FocusNode _focus = FocusNode(debugLabel: 'Mushaf');
  final BookController _keys = BookController();
  bool _onScreen = true;

  /// The time of the hint shown on reaching either end.
  late final AnimationController _hint = AnimationController(
    vsync: this,
    duration: AppTokens.closeHintLife,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// The end closed or closing, null while the book is open.
  BookEnd? _end;

  /// The open pages as they were when the closing began.
  ui.Image? _pages;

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

  /// Tells how the book closes, each time the reader comes to an end of it.
  void _tell() {
    if (_endAt(widget.page, spread: widget.spread) != null &&
        widget.canClose()) {
      _hint.forward(from: 0);
    } else {
      _hint.value = 0;
    }
  }

  @override
  void initState() {
    super.initState();
    _tell();
  }

  @override
  void didUpdateWidget(ClosingBook old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page && _end != null) _reset();
    if (_endAt(old.page, spread: old.spread) !=
        _endAt(widget.page, spread: widget.spread)) {
      _tell();
    }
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
    _thud.dispose();
    _hint.dispose();
    _focus.dispose();
    _pages?.dispose();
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
    final image = _pages;
    _pages = null;
    // The frame being built may still draw it.
    if (image != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) => image.dispose());
    }
  }

  void _picture() {
    _drop();
    final render = _live.currentContext?.findRenderObject();
    if (render is! RenderRepaintBoundary || !render.hasSize) return;
    try {
      _pages = render.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0),
      );
    } on Object {
      // Not painted yet: the pages show as blank paper while it moves.
    }
  }

  bool _begin(BookEnd end) {
    if (_end == end) return true;
    if (_end != null || !widget.canClose()) return false;
    _picture();
    widget.onClose();
    _hint.value = 0;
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
    try {
      // Only the cover falling shut gathers speed; let go of, it already
      // moves. Turning over and opening come to rest.
      final falls = controller == _closing && target == 1;
      await controller
          .animateTo(
            target,
            duration: AppTokens.motionBook * math.max(part, 0.35),
            curve: falls
                ? (released
                      ? const Cubic(0.3, 0.2, 0.8, 0.7)
                      : Curves.easeInCubic)
                : (released ? Curves.easeOutCubic : Curves.easeInOutCubic),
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
      if (!MediaQuery.disableAnimationsOf(context)) {
        await _thud.forward(from: 0).orCancel.catchError((Object _) {});
      }
      if (!mounted || _end != end || _closing.value != 1) return;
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
  bool get _busy => _opening || _closing.isAnimating || _thud.isAnimating;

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
    final live = IgnorePointer(
      ignoring: !open,
      child: ExcludeSemantics(
        excluding: !open,
        child: Opacity(
          opacity: open || _peeking ? 1 : 0,
          child: RepaintBoundary(
            key: _live,
            // A touch on the book puts the hint away.
            child: Listener(
              onPointerDown: (_) {
                _hint.value = 0;
                _focus.requestFocus();
              },
              child: widget.builder(this, _keys),
            ),
          ),
        ),
      ),
    );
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
            live,
            if (open)
              if (_endAt(widget.page, spread: widget.spread) case final at?)
                (widget.placeHint ?? _atFoot)(CloseHint(end: at, life: _hint)),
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
                        animation: Listenable.merge([_closing, _over, _thud]),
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

  static Widget _atFoot(Widget hint) =>
      Align(alignment: AlignmentDirectional.bottomCenter, child: hint);

  /// The book [_closing] of the way shut in a room of [size]: the block of
  /// the pages that stay, and the board or leaf still in the air over it, all
  /// seen by one eye.
  Widget _book(Size size, BookEnd end) {
    final scheme = Theme.of(context).colorScheme;
    final front = end == BookEnd.front;
    final progress = _closing.value;
    final eased = Curves.easeInOutSine.transform(progress);
    final openLeaf = Size(
      widget.spread ? size.width / 2 : size.width,
      size.height,
    );
    final closedWidth = math.min(
      openLeaf.width * AppTokens.closedBookRoom,
      size.height * AppTokens.closedBookRoom / AppTokens.closedBookTallness,
    );
    final leaf = Size.lerp(
      openLeaf,
      Size(closedWidth, closedWidth * AppTokens.closedBookTallness),
      eased,
    )!;
    // Open, the spine is between two pages, or at the single page's side.
    final openSpine = widget.spread
        ? size.width / 2
        : (front ? 0.0 : size.width);
    final closedSpine = size.width / 2 + (front ? 1 : -1) * closedWidth / 2;
    final spine = ui.lerpDouble(openSpine, closedSpine, eased)!;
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
    final yaw = turned > 0 ? ui.lerpDouble(rest, over, turned)! : rest * eased;
    final pose = BookPose(
      yaw: yaw,
      pitch: -AppTokens.closedBookPitch * eased,
      // The eye stands as many widths away whatever the book's size.
      eye: 6 * leaf.width,
    );
    final depth = closedWidth * AppTokens.closedBookDepth * eased;
    final landed = progress >= 1;
    final shut = 1 - 0.035 * math.sin(math.pi * _thud.value);

    final Widget face = landed
        ? MushafCover(
            edition: widget.edition,
            front: front,
            spineOnRight: front,
          )
        : _half(
            left: front,
            scheme: scheme,
            // Where no page was in sight, the block of pages shows as the
            // book leaves the screen's own colour.
            blank: Color.lerp(
              scheme.surface,
              scheme.surfaceContainerHighest,
              eased,
            )!,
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
                center: middle.translate(0, 14 * eased),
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
                      color: scheme.shadow.withValues(alpha: 0.45 * eased),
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
              binding: mushafBindingOf(widget.edition),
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
                edge: mushafBindingOf(widget.edition).leatherDeep,
                thickness: depth * 0.18,
                angle: progress * math.pi,
                // Its page until it stands, then the cover on its back.
                child: progress > 0.5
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
                          color: scheme.shadow.withValues(
                            alpha: 0.25 * math.sin(progress * math.pi),
                          ),
                        ),
                        child: _half(left: !front, scheme: scheme),
                      ),
              ),
          ],
        ),
      ),
    );
  }

  /// One side of the open book as pictured: the [left] page or the right one.
  /// A single page is the side that turns; the other was out of sight.
  Widget _half({
    required bool left,
    required ColorScheme scheme,
    Color? blank,
  }) {
    final image = _pages;
    final end = _end;
    final shown = widget.spread || left == (end == BookEnd.back);
    return ColoredBox(
      color: image == null || !shown ? blank ?? scheme.surface : scheme.surface,
      child: image == null || !shown
          ? null
          : FittedBox(
              child: SizedBox(
                width: image.width / (widget.spread ? 2 : 1),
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
            ),
    );
  }
}
