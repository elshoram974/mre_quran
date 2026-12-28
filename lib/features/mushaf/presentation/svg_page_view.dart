import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vector_graphics/vector_graphics_compat.dart'
    show RenderingStrategy;

import '../../../app/router.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/pinch_zoom.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/application/settings_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../../startup/application/startup_providers.dart';
import '../../../core/widgets/loading_sign.dart';
import '../../startup/presentation/reader_painted_mark.dart';
import '../application/highlighted_ayah_provider.dart';
import '../application/svg_page_providers.dart';
import '../data/svg_page_store.dart';
import '../domain/svg_page.dart';
import 'mushaf_page_frame.dart';
import 'mushaf_page_furniture.dart';
import 'surah_banner.dart';
import 'touch_flash.dart';

/// One page of the printed Mushaf, drawn from its vector artwork almost
/// from edge to edge, with nothing over it, inside the page's frame: the
/// surah, the hizb and the juz above it and the page number below, as a
/// printed copy carries them.
///
/// The script takes the theme's ink colour and the ayah-number ornaments its
/// accent, so the page follows every paper and accent. The selected ayah is
/// highlighted under the ink, and a long press selects the ayah under the
/// finger, from the page's own ayah regions.
class SvgPageView extends StatelessWidget {
  /// Creates printed page [page].
  const SvgPageView({
    super.key,
    required this.metadata,
    required this.page,
    required this.onTap,
    this.onAyahLongPress,
    this.onAyahTap,
    this.onBasmalaLongPress,
    this.bookmarked = const {},
    this.selected,
    this.selectedBasmala,
    this.fillWidth = false,
    this.spread = false,
    this.digits,
    this.fallbackBuilder,
    this.onOffline,
    this.onReadText,
    this.offlineExtras,
    this.onPinchOut,
    this.quarterMarks = false,
    this.fallbackAfter = const Duration(seconds: 30),
  });

  /// Whether the start of a quarter of a hizb is marked (۞) in the margin
  /// beside its line, where the page has a margin wide enough. Only for a
  /// reading whose ayahs are numbered as the app's metadata numbers them.
  final bool quarterMarks;

  /// Called when the artwork cannot be had because the internet is not
  /// there (see [isUnreachable]), after the frame that shows it.
  final VoidCallback? onOffline;

  /// Offered, where no text stands in, on a page that cannot be had: reads
  /// the Mushaf as the app's typeset text instead. Told whether the page
  /// failed for want of the internet.
  final ValueChanged<bool>? onReadText;

  /// More ways to read on, shown under a page that cannot be had for want
  /// of the internet: the readings that have it on the device, say.
  final WidgetBuilder? offlineExtras;

  /// Called when two fingers spread apart on the page. A printed page is
  /// artwork and does not enlarge; the owner suggests reading it bigger
  /// another way. Null leaves the gesture alone.
  final VoidCallback? onPinchOut;

  /// Builds the page as typeset text, shown in place of the artwork when it
  /// cannot be had: offline, a failed download, or one that takes longer
  /// than [fallbackAfter]. The artwork replaces it as soon as it arrives.
  final WidgetBuilder? fallbackBuilder;

  /// How long the artwork may take before the text stands in for it.
  final Duration fallbackAfter;

  /// Quran structure, for the frame labels.
  final QuranMetadata metadata;

  /// Page number, 1–604.
  final int page;

  /// Called when the page is tapped.
  final VoidCallback onTap;

  /// Called with the ayah that was pressed and held.
  final ValueChanged<AyahRef>? onAyahLongPress;

  /// Called with the ayah that was tapped, in place of [onTap], when given.
  /// A tap outside every ayah still calls [onTap].
  final ValueChanged<AyahRef>? onAyahTap;

  /// Called with the surah whose basmala was pressed and held. A basmala
  /// is not part of the ayah under it: it is chosen on its own.
  final ValueChanged<int>? onBasmalaLongPress;

  /// Ayahs the reader bookmarked, tinted lightly.
  final Set<AyahRef> bookmarked;

  /// The ayahs to highlight.
  final AyahRange? selected;

  /// The surah whose basmala is highlighted.
  final int? selectedBasmala;

  /// Whether this is the single-page reader: it uses the available width and
  /// lets a tall page scroll vertically instead of shrinking it.
  final bool fillWidth;

  /// Whether this page faces another, which keeps only its outer arrow.
  final bool spread;

  /// Formats the page number using the saved digit preference.
  final String Function(int)? digits;

  @override
  Widget build(BuildContext context) {
    final frame = MushafPageFrame(
      metadata: metadata,
      page: page,
      onTap: onTap,
      spread: spread,
      gutter: AppTokens.readerGutterPrinted,
      sheetWidth: (body) => sheetWidthIn(body, fillWidth: fillWidth),
      child: _SlowGate(
        key: ValueKey<int>(page),
        after: fallbackAfter,
        // The room decides how far the lines are spread, and so which
        // picture of the page to ask for.
        builder: (context, slow, restart, heal) => LayoutBuilder(
          builder: (context, constraints) => _SvgBody(
            metadata: metadata,
            request: (
              page: page,
              stretch: _stretchFor(constraints.biggest, fillWidth: fillWidth),
            ),
            label: context.l10n.printedPageLabel(
              (digits ?? (value) => formatDigits(value, arabic: true))(page),
            ),
            onTap: onTap,
            onAyahLongPress: onAyahLongPress,
            onAyahTap: onAyahTap,
            onBasmalaLongPress: onBasmalaLongPress,
            bookmarked: bookmarked,
            selected: selected,
            selectedBasmala: selectedBasmala,
            fillWidth: fillWidth,
            quarterMarks: quarterMarks,
            fallbackBuilder: fallbackBuilder,
            onOffline: onOffline,
            onReadText: onReadText,
            offlineExtras: offlineExtras,
            slow: slow,
            onRetry: restart,
            onHeal: heal,
          ),
        ),
      ),
    );
    final onPinchOut = this.onPinchOut;
    if (onPinchOut == null) return frame;
    return PinchOut(onPinchOut: onPinchOut, child: frame);
  }

  /// What a page view of [page] in a slot of [slot] asks for: the same
  /// request as the view itself makes, so a page made ready ahead of time is
  /// the one the view shows.
  static SvgPageRequest requestIn(
    Size slot, {
    required int page,
    required bool fillWidth,
  }) => (
    page: page,
    stretch: _stretchFor(
      // The room the frame leaves the page.
      MushafPageFrame.bodyIn(slot, gutter: AppTokens.readerGutterPrinted),
      fillWidth: fillWidth,
    ),
  );

  /// How wide a page whose visible part is [aspect] (its width over its
  /// height) is drawn in [area].
  ///
  /// Facing pages are fitted whole. The single-page reader fills the width;
  /// a page a little too tall for the room is made just small enough to fit,
  /// to no less than [AppTokens.readerFitLeast] of the width, and one that
  /// would be made smaller than that keeps the full width and scrolls.
  static double sheetWidthIn(
    Size area, {
    required bool fillWidth,
    double aspect = SvgPageLayout.fullPageAspect,
  }) {
    if (area.isEmpty || !area.isFinite) return area.width;
    final fitted = math.min(area.width, area.height * aspect);
    if (!fillWidth) return fitted;
    return fitted >= area.width * AppTokens.readerFitLeast
        ? fitted
        : area.width;
  }

  /// How far to spread a full page's lines in [area], in thousandths of its
  /// printed height. The single-page reader fills the width; on a screen
  /// taller than the page the lines move apart to fill the height too, up
  /// to [AppTokens.readerMaxLineSpread].
  static int _stretchFor(Size area, {required bool fillWidth}) {
    if (!fillWidth || area.isEmpty || !area.isFinite) return _printed;
    final natural = area.width / SvgPageLayout.fullPageAspect;
    final stretch = math.min(
      area.height / natural,
      AppTokens.readerMaxLineSpread,
    );
    return stretch <= 1 ? _printed : (stretch * _printed).round();
  }

  /// A page at its printed height, in thousandths.
  static const int _printed = 1000;
}

/// Tells its builder when [after] has passed since it began (or since it was
/// restarted): how long the page's artwork has been awaited.
///
/// Restarting also builds what it holds afresh, as new widgets: a retry
/// never reuses the page view that failed, nor anything it held on to.
class _SlowGate extends StatefulWidget {
  const _SlowGate({super.key, required this.after, required this.builder});

  final Duration after;
  final Widget Function(
    BuildContext context,
    bool slow,
    VoidCallback restart,
    bool Function(VoidCallback reset) heal,
  )
  builder;

  @override
  State<_SlowGate> createState() => _SlowGateState();
}

class _SlowGateState extends State<_SlowGate> {
  Timer? _timer;
  bool _slow = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer(widget.after, () {
      if (mounted) setState(() => _slow = true);
    });
  }

  void _restart() {
    if (!mounted) return;
    setState(() {
      _slow = false;
      _generation++;
    });
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// When the view was last built afresh to recover, and how many times in
  /// a row: a view that fails again at once is not rebuilt for ever.
  DateTime? _healedAt;
  int _heals = 0;

  /// Builds the view afresh after the frame, after [reset], to recover from
  /// a failure of its own; false (and nothing done) when it has just been
  /// tried twice.
  bool _heal(VoidCallback reset) {
    final now = DateTime.now();
    final last = _healedAt;
    _heals = last != null && now.difference(last).abs() < _healWindow
        ? _heals + 1
        : 1;
    _healedAt = now;
    if (_heals > _healsAllowed) return false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      reset();
      _restart();
    });
    return true;
  }

  static const Duration _healWindow = Duration(seconds: 5);
  static const int _healsAllowed = 2;

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: ValueKey<int>(_generation),
    child: widget.builder(context, _slow, _restart, _heal),
  );
}

/// The page in one of its four states: artwork, text standing in, error,
/// or loading.
class _SvgBody extends ConsumerWidget {
  const _SvgBody({
    required this.metadata,
    required this.request,
    required this.label,
    required this.onTap,
    required this.onAyahLongPress,
    required this.onAyahTap,
    required this.onBasmalaLongPress,
    required this.bookmarked,
    required this.selected,
    required this.selectedBasmala,
    required this.fillWidth,
    required this.quarterMarks,
    required this.fallbackBuilder,
    required this.onOffline,
    required this.onReadText,
    required this.offlineExtras,
    required this.slow,
    required this.onRetry,
    required this.onHeal,
  });

  final QuranMetadata metadata;
  final SvgPageRequest request;
  final String label;
  final VoidCallback onTap;
  final ValueChanged<AyahRef>? onAyahLongPress;
  final ValueChanged<AyahRef>? onAyahTap;
  final ValueChanged<int>? onBasmalaLongPress;
  final Set<AyahRef> bookmarked;
  final AyahRange? selected;
  final int? selectedBasmala;
  final bool fillWidth;
  final bool quarterMarks;
  final WidgetBuilder? fallbackBuilder;
  final VoidCallback? onOffline;
  final ValueChanged<bool>? onReadText;
  final WidgetBuilder? offlineExtras;
  final bool slow;
  final VoidCallback onRetry;
  final bool Function(VoidCallback reset) onHeal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final AsyncValue<SvgPagePicture> artwork;
    try {
      artwork = ref.watch(svgPageProvider(request));
    } on StateError catch (error, stack) {
      // The view's hold on the page was found closed. It happened on a phone
      // and stayed until the app was opened again, so the page's providers
      // are made anew, as a new start would, and the view built afresh.
      AppLogger.recovered(error, stack, 'Printed page view built afresh');
      void reset() => ref
        ..invalidate(svgPageProvider)
        ..invalidate(svgPageStoreProvider)
        ..invalidate(printedEditionProvider);
      if (onHeal(reset)) {
        return const _Late(
          key: ValueKey('loading'),
          after: _placeholderAfter,
          child: _PageSkeleton(),
        );
      }
      return EmptyState(
        icon: Icons.error_outline,
        title: l10n.readerLoadError,
        message: l10n.printedPageError,
        actionLabel: l10n.retry,
        onAction: () {
          reset();
          onRetry();
        },
      );
    }
    final frame = ref.watch(
      settingsProvider.select(
        (settings) => settings.value?.surahFrame ?? SurahFrameStyle.cartouche,
      ),
    );
    void retry() {
      ref.invalidate(svgPageProvider(request));
      onRetry();
    }

    // A page being fetched again still carries its last failure; it is
    // loading, not failed.
    final failure = artwork.isLoading ? null : artwork.error;
    if (failure != null && isUnreachable(failure) && onOffline != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onOffline?.call());
    }

    final Widget child = switch (artwork) {
      AsyncValue(:final value?) => _SvgArtwork(
        key: const ValueKey('artwork'),
        metadata: metadata,
        page: value,
        frame: frame,
        label: label,
        onTap: onTap,
        onAyahLongPress: onAyahLongPress,
        onAyahTap: onAyahTap,
        onBasmalaLongPress: onBasmalaLongPress,
        bookmarked: bookmarked,
        selected: selected,
        selectedBasmala: selectedBasmala,
        fillWidth: fillWidth,
        quarterMarks: quarterMarks,
      ),
      // The artwork cannot be had, or is taking too long: show the page as
      // text, with a way to try again.
      _ when fallbackBuilder != null && (slow || failure != null) =>
        _TextStandIn(
          key: const ValueKey('fallback'),
          // Failed, or only slow to come: each says which.
          notice: failure != null
              ? l10n.printedFallbackNotice
              : l10n.printedSlowNotice,
          retryLabel: l10n.retry,
          onRetry: retry,
          child: fallbackBuilder!(context),
        ),
      // No text can stand in (another reading): say why, and how to read
      // it without a connection next time.
      _ when failure != null => _PageNotice(
        key: const ValueKey('error'),
        icon: Icons.cloud_off_outlined,
        title: l10n.readerLoadError,
        message: isUnreachable(failure)
            ? l10n.printedPageOffline
            : l10n.printedPageError,
        onRetry: retry,
        children: [
          if (onReadText case final read?)
            TextButton.icon(
              onPressed: () => read(isUnreachable(failure)),
              icon: const Icon(Icons.text_fields),
              label: Text(l10n.printedReadText),
            ),
          if (isUnreachable(failure))
            if (offlineExtras case final extras?) extras(context),
          TextButton.icon(
            onPressed: () => context.push(AppRoute.settingsOffline.path),
            icon: const Icon(Icons.download_for_offline_outlined),
            label: Text(l10n.printedPageDownload),
          ),
        ],
      ),
      // Still on its way after a long wait, and no text can stand in: say
      // so, with a way to try again or to read on as text, rather than a
      // placeholder that may never end.
      _ when slow => _PageNotice(
        key: const ValueKey('slow'),
        icon: Icons.hourglass_empty_rounded,
        title: l10n.printedPageSlowTitle,
        message: l10n.printedPageSlow,
        onRetry: retry,
        children: [
          if (onReadText case final read?)
            TextButton.icon(
              onPressed: () => read(false),
              icon: const Icon(Icons.text_fields),
              label: Text(l10n.printedReadText),
            ),
        ],
      ),
      // A page on the device is ready in a moment; the placeholder only
      // comes if it is not, so a quick turn never flashes one.
      _ => const _Late(
        key: ValueKey('loading'),
        after: _placeholderAfter,
        child: _PageSkeleton(),
      ),
    };
    return AnimatedSwitcher(
      // The first page at start-up appears at once, under the splash, so the
      // splash can go the moment it is drawn; later pages fade in.
      duration:
          MediaQuery.disableAnimationsOf(context) ||
              !ref.watch(readerPaintedProvider)
          ? Duration.zero
          : AppTokens.motionMedium,
      // Anything but the placeholder lets the start-up splash give way.
      child: child.key == const ValueKey('loading')
          ? child
          : ReaderPaintedMark(key: child.key, child: child),
    );
  }
}

/// A page taller than its room, scrolled when the ayah selected on it is out
/// of view, so the reader follows a reciter down the page too.
class _AyahScroll extends StatefulWidget {
  const _AyahScroll({required this.span, required this.child});

  /// The ayah's top and bottom down the page, or null.
  final (double, double)? span;

  final Widget child;

  @override
  State<_AyahScroll> createState() => _AyahScrollState();
}

class _AyahScrollState extends State<_AyahScroll> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(_AyahScroll oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.span != oldWidget.span) _reveal();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _reveal() {
    final span = widget.span;
    if (span == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final position = _scroll.position;
      final (top, bottom) = span;
      if (top >= position.pixels &&
          bottom <= position.pixels + position.viewportDimension) {
        return;
      }
      final target = (top - position.viewportDimension * 0.2).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(target);
      } else {
        unawaited(
          _scroll.animateTo(
            target,
            duration: AppTokens.motionMedium,
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) =>
      SingleChildScrollView(controller: _scroll, child: widget.child);
}

/// A page that cannot be shown yet: what happened, a button to try again,
/// and [children], other ways to read on. Scrolls rather than overflows on a
/// short page or with large text.
class _PageNotice extends StatelessWidget {
  const _PageNotice({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.onRetry,
    this.children = const [],
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback onRetry;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            EmptyState(
              icon: icon,
              title: title,
              message: message,
              actionLabel: context.l10n.retry,
              onAction: onRetry,
            ),
            ...children,
          ],
        ),
      ),
    ),
  );
}

/// How long a page may take before its placeholder shows.
const Duration _placeholderAfter = Duration(milliseconds: 250);

/// Shows [child] only once [after] has passed; plain paper until then.
class _Late extends StatefulWidget {
  const _Late({super.key, required this.after, required this.child});

  final Duration after;
  final Widget child;

  @override
  State<_Late> createState() => _LateState();
}

class _LateState extends State<_Late> {
  late final Timer _timer;
  bool _due = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.after, () {
      if (mounted) setState(() => _due = true);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      LoadingSign(child: _due ? widget.child : const SizedBox.expand());
}

/// One compiled layer of a page, handed to the renderer as it is.
class _CompiledLayer extends BytesLoader {
  const _CompiledLayer(this.bytes);

  final Uint8List bytes;

  @override
  Future<ByteData> loadBytes(BuildContext? context) =>
      SynchronousFuture(ByteData.sublistView(bytes));

  // A layer is its own bytes: the same page gives the same picture.
  @override
  bool operator ==(Object other) =>
      other is _CompiledLayer && identical(other.bytes, bytes);

  @override
  int get hashCode => identityHashCode(bytes);
}

/// The artwork of a page, fitted to the space, with highlights under the
/// ink and gestures mapped back to the page's ayah regions.
class _SvgArtwork extends StatelessWidget {
  const _SvgArtwork({
    super.key,
    required this.metadata,
    required this.page,
    required this.frame,
    required this.label,
    required this.onTap,
    required this.onAyahLongPress,
    required this.onAyahTap,
    required this.onBasmalaLongPress,
    required this.bookmarked,
    required this.selected,
    required this.selectedBasmala,
    required this.fillWidth,
    required this.quarterMarks,
  });

  final QuranMetadata metadata;
  final SvgPagePicture page;
  final SurahFrameStyle frame;
  final String label;
  final VoidCallback onTap;
  final ValueChanged<AyahRef>? onAyahLongPress;
  final ValueChanged<AyahRef>? onAyahTap;
  final ValueChanged<int>? onBasmalaLongPress;
  final Set<AyahRef> bookmarked;
  final AyahRange? selected;
  final int? selectedBasmala;
  final bool fillWidth;
  final bool quarterMarks;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final area = constraints.biggest;
      final content = page.layout.content;
      final aspect = pageBoxWidth(content) / pageBoxHeight(content);
      final width = SvgPageView.sheetWidthIn(
        area,
        fillWidth: fillWidth,
        aspect: aspect,
      );
      if (!fillWidth || width < area.width) {
        final size = Size(width, width / aspect);
        final scale = size.width / pageBoxWidth(content);
        final sheet = Center(
          child: SizedBox.fromSize(
            size: size,
            child: _sheet(context, scale, 1),
          ),
        );
        final margin = (area.width - size.width) / 2;
        if (!quarterMarks || margin < AppTokens.readerMarginMarkLeast) {
          return sheet;
        }
        return Stack(
          children: [
            Positioned.fill(child: sheet),
            ..._quarterMarks(
              context,
              margin: margin,
              top: (area.height - size.height) / 2,
              scale: scale,
            ),
          ],
        );
      }
      // The single-page reader fills the width. The picture was made for
      // this room, with its lines spread to fill the height; a page taller
      // than the screen scrolls.
      final natural = area.width / aspect;
      final stretch = page.stretch;
      return _AyahScroll(
        span: _spanOfSelected(area.width / pageBoxWidth(content) * stretch),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: area.height),
          child: Center(
            child: SizedBox(
              width: area.width,
              height: natural * stretch,
              child: _sheet(
                context,
                area.width / pageBoxWidth(content),
                stretch,
              ),
            ),
          ),
        ),
      );
    },
  );

  /// The top and bottom of the one ayah selected, down a page drawn at
  /// [scale] screen pixels per page unit, or null without one on this page.
  (double, double)? _spanOfSelected(double scale) {
    final range = selected;
    if (range == null || !range.isSingle) return null;
    final region = page.layout.regionOf(range.start);
    if (region == null) return null;
    final ys = [
      for (final ring in region.rings)
        for (final point in ring) point.y - page.layout.content.top,
    ];
    return (ys.reduce(math.min) * scale, ys.reduce(math.max) * scale);
  }

  /// The line of the basmala that opens the surah of [region], when it is
  /// the surah's first ayah: a surah's basmala belongs to no ayah region,
  /// and is chosen and highlighted on its own, never with that ayah. Al-Fatiha
  /// (whose basmala is its first ayah) and At-Tawbah (which has none) have
  /// none, nor a reading that counts the basmala into the first ayah's
  /// region already (its name then lies inside that region).
  AyahRegion? _basmalaOf(AyahRegion region) {
    final ref = region.ref;
    if (ref.ayah != 1 || ref.surah == 1 || ref.surah == 9) return null;
    final layout = page.layout;
    final top = region.bounds.top;
    for (final title in page.titles) {
      if (title.surah == ref.surah && title.box.top >= top) return null;
    }
    final width = pageBoxWidth(layout.content);
    final pitch = pageBoxHeight(layout.viewBox) / SvgPageLayout.printedLines;
    // The middle of the text, which the page is centred on.
    final middle = layout.content.left + width / 2;
    final half = width * _basmalaHalfWidth;
    return AyahRegion(
      ref: ref,
      rings: [
        [
          (x: middle - half, y: top - pitch),
          (x: middle + half, y: top - pitch),
          (x: middle + half, y: top),
          (x: middle - half, y: top),
        ],
      ],
    );
  }

  /// Half the width a basmala's line takes, as a share of the page's width.
  static const double _basmalaHalfWidth = 0.37;

  /// The sign of a quarter's start (۞) in the margin, beside the line on
  /// which each quarter of a hizb that begins on this page begins, as a
  /// printed Mushaf marks it: in the page's outer margin, the right of an
  /// odd page and the left of an even one. The sheet is [margin] from each
  /// side of the room, [top] from its top, at [scale].
  ///
  /// Mushaf page geometry: a printed page has its right and its left margin
  /// whatever the app's language, so each mark's side is worked out from the
  /// direction around it, here only.
  List<Widget> _quarterMarks(
    BuildContext context, {
    required double margin,
    required double top,
    required double scale,
  }) {
    final layout = page.layout;
    // The opening pages are cropped to their ornate frames.
    if (layout.cropped) return const [];
    final colors = QuranColors.of(context);
    final size = math.min(AppTokens.readerMarginMarkSize, margin * 0.8);
    // The right is the start where the page reads right to left, and the
    // end where it reads left to right.
    final atStart =
        page.page.isOdd == (Directionality.of(context) == TextDirection.rtl);
    final marks = <Widget>[];
    for (final region in layout.regions) {
      if (metadata.rubStartingAt(region.ref) == null) continue;
      // The quarter begins where its first ayah does: on that ayah's
      // highest line.
      final (from, to) = region.rings
          .map((ring) {
            final ys = ring.map((point) => point.y);
            return (ys.reduce(math.min), ys.reduce(math.max));
          })
          .reduce((a, b) => a.$1 <= b.$1 ? a : b);
      final y = top + ((from + to) / 2 - layout.content.top) * scale;
      marks.add(
        PositionedDirectional(
          start: atStart ? 0 : null,
          end: atStart ? null : 0,
          width: margin,
          top: y - size / 2,
          height: size,
          child: ExcludeSemantics(
            child: Center(
              child: Text(
                rubElHizb,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: AppTokens.quranFontFamily,
                  fontSize: size,
                  height: 1,
                  color: colors.ayahNumber,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return marks;
  }

  /// The frame of [title], around the name the page prints: as tall as the
  /// name with a margin, across the page, and moved with the name's line
  /// as far as spreading moves it.
  Widget _titleFrame(
    BuildContext context,
    SvgSurahTitle title, {
    required double scale,
    required double stretch,
  }) {
    final colors = QuranColors.of(context);
    final content = page.layout.content;
    final width = pageBoxWidth(content);
    final pitch =
        pageBoxHeight(page.layout.viewBox) / SvgPageLayout.printedLines;
    final box = title.box;
    final ink = box.bottom - box.top;
    // Spreading opens a gap of (stretch - 1) lines above and below the
    // name's line; the frame takes most of it, so it stands as a band of
    // its own rather than a thin rule around the letters.
    final height =
        (ink + pitch * _titleMargin * 2).clamp(
          pitch * _titleLeast,
          pitch * _titleMost,
        ) +
        pitch * (stretch - 1) * _titleGrowth;
    // Spreading moves each line as a whole, by as much as stretching the
    // page would move its middle.
    final moved = (title.line - content.top) * (stretch - 1);
    final middle = (box.top + box.bottom) / 2 - content.top + moved;
    // The same margin on both sides, so the frame sits alike whichever way
    // the app reads.
    final side = width * _titleSide;
    return PositionedDirectional(
      start: side * scale,
      end: side * scale,
      top: (middle - height / 2) * scale,
      height: height * scale,
      child: SurahBanner(
        surah: metadata.surah(title.surah),
        style: frame,
        showTitle: false,
        // The plaque is centred; the name may sit a little off the page's
        // middle, so the plaque reaches to its farther side on both.
        nameWidth:
            2 *
            math.max(
              (content.left + width / 2) - box.left,
              box.right - (content.left + width / 2),
            ) *
            scale,
        paper: colors.paper,
        band: colors.ayahNumber.withValues(alpha: 0.12),
        stroke: colors.ayahNumber.withValues(alpha: 0.85),
      ),
    );
  }

  /// A surah frame's margin above and below the name, and its least and
  /// most height before spreading, in printed lines; and its margin at each
  /// side, as a share of the page's width.
  static const double _titleMargin = 0.2;
  static const double _titleLeast = 1;
  static const double _titleMost = 1.18;

  /// How much of the gap spreading opens around the name's line the frame
  /// takes.
  static const double _titleGrowth = 0.8;
  static const double _titleSide = 0.015;

  /// The page at [scale] screen pixels per page unit, its lines spread for
  /// a page [stretch] times as tall.
  Widget _sheet(BuildContext context, double scale, double stretch) {
    final colors = QuranColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final layout = page.layout;
    final content = layout.content;
    AyahRef? ayahAt(Offset position) {
      final x = content.left + position.dx / scale;
      // Spreading moves a line as far as stretching the page would.
      final y = content.top + position.dy / scale / stretch;
      return layout.ayahAt(x, y);
    }

    // The surah whose basmala lies under [position]: no ayah's.
    int? basmalaAt(Offset position) {
      final x = content.left + position.dx / scale;
      final y = content.top + position.dy / scale / stretch;
      for (final region in layout.regions) {
        if (_basmalaOf(region)?.contains(x, y) ?? false) {
          return region.ref.surah;
        }
      }
      return null;
    }

    // Each layer's view box is the visible part of the page, so it simply
    // fills the sheet.
    Widget layer(Uint8List compiled, Color color) => Positioned.fill(
      child: SvgPicture(
        _CompiledLayer(compiled),
        fit: BoxFit.fill,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        // A page is some 1,400 outlines. Drawn as a picture, they are
        // tessellated again on every frame of a turn, inside an offscreen
        // layer for the colour. Drawn once into an image at the screen's
        // own resolution, a frame only blits it, tinted as it goes.
        renderingStrategy: RenderingStrategy.raster,
        excludeFromSemantics: true,
      ),
    );
    final longPress = onAyahLongPress;
    final ayahTap = onAyahTap;
    // While ayahs are being chosen a basmala takes no press: it is not one
    // of them.
    final basmalaPress = ayahTap == null ? onBasmalaLongPress : null;
    // A screen reader's double tap shows or hides the bars, as a tap on the
    // page does. The gestures below find the ayah under the finger; given
    // no finger, they would pick the ayah in the middle of the page, so
    // they say nothing to the screen reader.
    return Semantics(
      container: true,
      image: true,
      label: label,
      onTap: onTap,
      child: Consumer(
        builder: (context, ref, child) => GestureDetector(
          excludeFromSemantics: true,
          onTapUp: (details) {
            final ayah = ayahAt(details.localPosition);
            // The ayah under the finger flashes, as a pressed button shows
            // it was pressed; then the tap does what it does.
            if (ayah != null) ref.read(ayahTouchProvider.notifier).touch(ayah);
            if (ayah != null && ayahTap != null) {
              ayahTap(ayah);
            } else {
              onTap();
            }
          },
          onLongPressStart: longPress == null && basmalaPress == null
              ? null
              : (details) {
                  final position = details.localPosition;
                  if (ayahAt(position) case final ayah?) {
                    longPress?.call(ayah);
                  } else if (basmalaAt(position) case final surah?) {
                    basmalaPress?.call(surah);
                  }
                },
          child: child,
        ),
        child: ClipRect(
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _RegionPainter(
                    scale: scale,
                    stretch: stretch,
                    origin: (x: content.left, y: content.top),
                    washes: [
                      for (final ayah in bookmarked)
                        if (layout.regionOf(ayah) case final region?)
                          (
                            region: region,
                            color: scheme.tertiary.withValues(alpha: 0.16),
                          ),
                      if (selected case final range?)
                        for (final region in layout.regions)
                          if (range.contains(region.ref))
                            (region: region, color: colors.highlight),
                      for (final region in layout.regions)
                        if (region.ref.surah == selectedBasmala)
                          if (_basmalaOf(region) case final basmala?)
                            (region: basmala, color: colors.highlight),
                    ],
                  ),
                ),
              ),
              // The ayah a tap just touched, flashed for a moment.
              Positioned.fill(
                child: _TouchFlash(
                  layout: layout,
                  scale: scale,
                  stretch: stretch,
                  origin: (x: content.left, y: content.top),
                ),
              ),
              // A frame under each surah's name, as printed Mushafs set
              // it. The name itself is the page's own calligraphy, drawn
              // over the frame.
              for (final title in page.titles)
                _titleFrame(context, title, scale: scale, stretch: stretch),
              layer(page.ink, colors.ink),
              layer(page.marks, colors.ayahNumber),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flashes the ayah a single tap touched, if it is on this page: the
/// selection's colour rises quickly and fades, under the ink. Nothing when
/// animations are off.
class _TouchFlash extends ConsumerStatefulWidget {
  const _TouchFlash({
    required this.layout,
    required this.scale,
    required this.stretch,
    required this.origin,
  });

  final SvgPageLayout layout;
  final double scale;
  final double stretch;
  final PagePoint origin;

  @override
  ConsumerState<_TouchFlash> createState() => _TouchFlashState();
}

class _TouchFlashState extends ConsumerState<_TouchFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: AppTokens.motionTouchFlash,
  );
  AyahRegion? _region;

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(ayahTouchProvider, (_, touch) {
      if (touch == null || MediaQuery.disableAnimationsOf(context)) return;
      final region = widget.layout.regionOf(touch.ayah);
      if (region == null) return;
      setState(() {
        _region = region;
      });
      unawaited(_flash.forward(from: 0));
    });
    final colors = QuranColors.of(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _flash,
        builder: (context, _) {
          final t = _flash.value;
          final region = _region;
          if (t == 0 || t == 1 || region == null) {
            return const SizedBox.expand();
          }
          final strength = touchFlashStrength(t);
          final color = colors.highlight.withValues(
            alpha: colors.highlight.a * strength,
          );
          return CustomPaint(
            painter: _RegionPainter(
              scale: widget.scale,
              stretch: widget.stretch,
              origin: widget.origin,
              washes: [(region: region, color: color)],
            ),
          );
        },
      ),
    );
  }
}

/// Paints a colour wash over ayah regions, under the ink.
class _RegionPainter extends CustomPainter {
  const _RegionPainter({
    required this.scale,
    required this.stretch,
    required this.origin,
    required this.washes,
  });

  /// Screen pixels per page unit.
  final double scale;

  /// How many times taller than printed the page is drawn.
  final double stretch;

  /// The page point at the top-left corner of the canvas.
  final PagePoint origin;

  /// Regions to wash, each in its colour, painted in order.
  final List<({AyahRegion region, Color color})> washes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final wash in washes) {
      final path = Path();
      for (final ring in wash.region.rings) {
        path.addPolygon([
          for (final point in ring)
            Offset(
              (point.x - origin.x) * scale,
              (point.y - origin.y) * scale * stretch,
            ),
        ], true);
      }
      canvas.drawPath(path, Paint()..color = wash.color);
    }
  }

  @override
  bool shouldRepaint(_RegionPainter old) {
    if (old.scale != scale ||
        old.stretch != stretch ||
        old.origin != origin ||
        old.washes.length != washes.length) {
      return true;
    }
    for (var i = 0; i < washes.length; i++) {
      if (old.washes[i].region != washes[i].region ||
          old.washes[i].color != washes[i].color) {
        return true;
      }
    }
    return false;
  }
}

/// A page of text standing in for its artwork, under a one-line notice with
/// a button to try the artwork again.
class _TextStandIn extends StatelessWidget {
  const _TextStandIn({
    super.key,
    required this.notice,
    required this.retryLabel,
    required this.onRetry,
    required this.child,
  });

  final String notice;
  final String retryLabel;
  final VoidCallback onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      children: [
        Row(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: AppTokens.iconSmall,
              color: muted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                notice,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(color: muted),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              // A full-size target: the line is thin, the button is not.
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  AppTokens.minTarget,
                  AppTokens.minTarget,
                ),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppTokens.spaceSmall,
                ),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              child: Text(retryLabel),
            ),
          ],
        ),
        Expanded(child: child),
      ],
    );
  }
}

/// Fifteen line placeholders spread like the printed page.
class _PageSkeleton extends StatelessWidget {
  const _PageSkeleton();

  static const int _lines = 15;

  @override
  Widget build(BuildContext context) => AppShimmer(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final pitch = constraints.maxHeight / _lines;
        return Column(
          children: [
            for (var line = 0; line < _lines; line++)
              SizedBox(
                height: pitch,
                child: Padding(
                  padding: EdgeInsetsDirectional.symmetric(
                    vertical: pitch * 0.28,
                  ),
                  child: const SkeletonBox(height: double.infinity),
                ),
              ),
          ],
        );
      },
    ),
  );
}
