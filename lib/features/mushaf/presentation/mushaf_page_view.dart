import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import '../../../core/widgets/pinch_zoom.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../quran_text/domain/ayah_texts.dart';
import '../../settings/application/digits_provider.dart';
import '../../settings/domain/app_settings.dart';
import '../../startup/presentation/reader_painted_mark.dart';
import 'mushaf_page_frame.dart';
import 'surah_banner.dart';
import 'touch_flash.dart';

/// One Mushaf page drawn like a printed copy: a banner at each surah opening,
/// the basmala, and the ayahs with their markers, inside the reader's frame.
///
/// The ayahs on a page are those its reading's printed Mushaf starts there, in
/// that reading's script and font (the King Fahd Complex's, when held). Line
/// breaks come from the text layout, not the printed Mushaf. Two fingers
/// change the text size.
class MushafPageView extends StatefulWidget {
  /// Creates page [page] of [texts].
  const MushafPageView({
    super.key,
    required this.texts,
    required this.page,
    required this.fontScale,
    required this.onTap,
    this.digits = _defaultDigits,
    this.onAyahLongPress,
    this.onAyahTap,
    this.onBasmalaLongPress,
    this.onFontScaleChanged,
    this.bookmarked = const {},
    this.selected,
    this.selectedBasmala,
    this.framed = true,
    this.spread = false,
    this.frame = SurahFrameStyle.cartouche,
  });

  /// The frame drawn around each surah's name.
  final SurahFrameStyle frame;

  /// The reading's verified text.
  final AyahTexts texts;

  /// Page number, 1–604.
  final int page;

  /// Size of the text relative to the default.
  final double fontScale;

  /// Called when the page is tapped.
  final VoidCallback onTap;

  /// Formats reader labels using the saved digit preference.
  final String Function(int) digits;

  static String _defaultDigits(int value) => formatDigits(value, arabic: true);

  /// Called with the ayah that was pressed and held.
  final ValueChanged<AyahRef>? onAyahLongPress;

  /// Called with the ayah that was tapped, in place of [onTap]: set while
  /// ayahs are being chosen, so a tap takes the choice to an ayah. While it
  /// is set, a press of any length on an ayah is a tap, and
  /// [onAyahLongPress] is not called.
  final ValueChanged<AyahRef>? onAyahTap;

  /// Called with the surah whose basmala was pressed and held. A basmala
  /// is not part of the ayah under it: it is chosen on its own.
  final ValueChanged<int>? onBasmalaLongPress;

  /// Called with the new text size after a two-finger pinch. Null turns
  /// pinching off.
  final ValueChanged<double>? onFontScaleChanged;

  /// Ayahs the reader bookmarked. Their markers are coloured differently.
  final Set<AyahRef> bookmarked;

  /// The ayahs highlighted on the page: the one whose actions are open, or
  /// the ones chosen to share.
  final AyahRange? selected;

  /// The surah whose basmala is highlighted: the one whose actions are
  /// open.
  final int? selectedBasmala;

  /// Whether to draw the page's own frame and labels. Off when the page is
  /// shown inside another frame, as the stand-in of a printed page.
  final bool framed;

  /// Whether this page faces another, which keeps only its outer arrow.
  final bool spread;

  static const double _minSize = 15;
  static const double _maxSize = 34;
  static const double _bannerExtent = 78;
  static const double _lineHeight = 2.05;

  @override
  State<MushafPageView> createState() => _MushafPageViewState();
}

/// Size of the basmala relative to the ayahs.
const double _basmalaScale = 0.82;

class _MushafPageViewState extends State<MushafPageView>
    with SingleTickerProviderStateMixin {
  final Map<AyahRef, LongPressGestureRecognizer> _longPresses = {};

  /// The flash of the ayah a tap touched, as the printed page flashes it.
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: AppTokens.motionTouchFlash,
  )..addListener(() => setState(() {}));

  /// The ayah [_flash] lights.
  AyahRef? _flashed;
  final Map<AyahRef, TapGestureRecognizer> _taps = {};
  final ScrollController _scroll = ScrollController();
  final GlobalKey _selectedParagraph = GlobalKey();
  TextSelection? _selectedText;

  /// The text size the fingers of a pinch have reached, until it is kept.
  double? _pinched;

  /// The text size drawn: the pinch's while it is under way, else the kept one.
  double get _fontScale => _pinched ?? widget.fontScale;

  /// The size the page's text was last fitted at, and what it was fitted
  /// for. Fitting lays the whole page out some ten times, so it is done again
  /// only when something that moves the lines changes, never for a colour, a
  /// highlight, a pinch or the bars coming and going.
  ({_FitKey key, double size})? _fitted;

  AyahTexts get texts => widget.texts;

  String _n(int value) => widget.digits(value);

  @override
  void initState() {
    super.initState();
    if (widget.selected?.isSingle ?? false) _scheduleSelectedScroll();
  }

  @override
  void didUpdateWidget(MushafPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The size the pinch reached has been kept: it is the page's own now.
    if (widget.fontScale != oldWidget.fontScale) _pinched = null;
    if (widget.selected != oldWidget.selected &&
        (widget.selected?.isSingle ?? false)) {
      _scheduleSelectedScroll();
    }
  }

  void _scheduleSelectedScroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final paragraph = _selectedParagraph.currentContext?.findRenderObject();
      final selected = _selectedText;
      if (paragraph is! RenderParagraph || selected == null) return;
      final boxes = paragraph.getBoxesForSelection(selected);
      if (boxes.isEmpty) return;
      final viewport = RenderAbstractViewport.of(paragraph);
      final position = _scroll.position;
      final target =
          (viewport.getOffsetToReveal(paragraph, 0).offset +
                  boxes.first.top -
                  position.viewportDimension * 0.2)
              .clamp(position.minScrollExtent, position.maxScrollExtent);
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(target);
      } else {
        _scroll.animateTo(
          target,
          duration: AppTokens.motionMedium,
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _flash.dispose();
    _scroll.dispose();
    for (final recognizer in [..._longPresses.values, ..._taps.values]) {
      recognizer.dispose();
    }
    super.dispose();
  }

  /// What a press on the ayah [ref] does: a tap while [MushafPageView.onAyahTap]
  /// is set, else a press held, if [MushafPageView.onAyahLongPress] is set.
  /// The recognizers are made once per ayah and kept until the page goes.
  GestureRecognizer? _recognizerFor(AyahRef ref) {
    if (widget.onAyahTap != null) {
      return _taps.putIfAbsent(
        ref,
        () => TapGestureRecognizer()
          ..onTap = () {
            _touch(ref);
            widget.onAyahTap?.call(ref);
          },
      );
    }
    if (widget.onAyahLongPress != null) {
      return _longPresses.putIfAbsent(
        ref,
        () =>
            LongPressGestureRecognizer()
              ..onLongPress = () => widget.onAyahLongPress?.call(ref),
      );
    }
    return null;
  }

  /// Flashes [ref], the ayah a tap touched, unless animations are off.
  void _touch(AyahRef ref) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _flashed = ref;
    _flash.forward(from: 0);
  }

  /// The ayah whose words are under [position], on the screen: the one whose
  /// press the words under it answer to. Null between the ayahs, or when no
  /// ayah takes a press.
  AyahRef? _ayahAt(Offset position) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      result,
      position,
      View.of(context).viewId,
    );
    for (final entry in result.path) {
      final target = entry.target;
      final recognizer = target is TextSpan ? target.recognizer : null;
      if (recognizer == null) continue;
      for (final presses in [_longPresses, _taps]) {
        for (final MapEntry(:key, :value) in presses.entries) {
          if (identical(value, recognizer)) return key;
        }
      }
    }
    return null;
  }

  /// A tap on the page: the ayah under it flashes, then the page takes it.
  void _onTapUp(TapUpDetails details) {
    if (_ayahAt(details.globalPosition) case final ayah?) _touch(ayah);
    widget.onTap();
  }

  /// [child], the basmala of [surah], held to open its actions when
  /// [MushafPageView.onBasmalaLongPress] is set. While ayahs are being
  /// chosen it takes no press: it is not one of them.
  Widget _basmala(int surah, Widget child) {
    final press = widget.onBasmalaLongPress;
    if (press == null || widget.onAyahTap != null) return child;
    return GestureDetector(onLongPress: () => press(surah), child: child);
  }

  /// The reader's font: the reading's own script.
  String get _fontFamily => texts.fontFamily;

  /// The page's content in reading order.
  List<_Segment> _segments(
    QuranColors colors,
    Color bookmark,
    String Function(String) label,
  ) {
    final metadata = texts.metadata;
    final segments = <_Segment>[];
    var spans = <InlineSpan>[];
    TextSelection? selected;
    AyahRef? last;
    void flush() {
      if (spans.isEmpty) return;
      final ends = last != null && last.ayah == texts.ayahCount(last.surah);
      segments.add(_Paragraph(spans, selected, endsSurah: ends));
      spans = <InlineSpan>[];
      selected = null;
    }

    for (final ref in texts.ayahsOn(widget.page)) {
      final ayah = (ref: ref, text: texts.display(ref), mark: texts.mark(ref));
      if (ayah.ref.ayah == 1) {
        flush();
        segments.add(_Banner(metadata.surah(ayah.ref.surah)));
        if (texts.basmalaDisplay(ayah.ref.surah) case final basmala?) {
          // Chosen on its own, never with the ayah it opens.
          segments.add(
            _Basmala(
              basmala,
              surah: ayah.ref.surah,
              highlighted: widget.selectedBasmala == ayah.ref.surah,
            ),
          );
        }
      }
      final highlight = widget.selected?.contains(ayah.ref) ?? false
          ? colors.highlight
          : ayah.ref == _flashed
          ? _flashColour(colors.highlight)
          : null;
      final recognizer = _recognizerFor(ayah.ref);
      final marked = widget.bookmarked.contains(ayah.ref);
      // The Mushaf script carries its own hizb marks, where print has them.
      if (!texts.marksQuarters && metadata.rubStartingAt(ayah.ref) != null) {
        spans.add(
          TextSpan(
            // Kept with the ayah it marks: never alone at a line's end.
            text: '\u06DE\u00A0',
            style: TextStyle(color: colors.ayahNumber),
          ),
        );
      }
      if ((widget.selected?.isSingle ?? false) &&
          widget.selected!.start == ayah.ref) {
        final start = spans.fold<int>(
          0,
          (length, span) =>
              length + span.toPlainText(includeSemanticsLabels: false).length,
        );
        selected = TextSelection(
          baseOffset: start,
          extentOffset: start + ayah.text.length,
        );
      }
      last = ayah.ref;
      spans
        ..add(
          TextSpan(
            // A space that does not break: the ayah's number stays with its
            // last word, never alone at the start of a line.
            text: '${ayah.text}\u00A0',
            recognizer: recognizer,
            style: TextStyle(backgroundColor: highlight),
          ),
        )
        ..add(
          TextSpan(
            // The Mushaf font's own number glyph when held; otherwise the
            // end-of-ayah sign around the digits.
            text: '${ayah.mark ?? '\u06DD${_n(ayah.ref.ayah)}'} ',
            recognizer: recognizer,
            style: TextStyle(
              color: marked ? bookmark : colors.ayahNumber,
              fontWeight: marked ? FontWeight.bold : null,
              backgroundColor: highlight,
            ),
            semanticsLabel: label('${ayah.ref.ayah}'),
          ),
        );
    }
    flush();
    _selectedText = segments
        .whereType<_Paragraph>()
        .map((paragraph) => paragraph.selected)
        .whereType<TextSelection>()
        .firstOrNull;
    return segments;
  }

  /// [highlight] as strong as the flash is now; null when it is out.
  Color? _flashColour(Color highlight) {
    final t = _flash.value;
    if (t == 0 || t == 1) return null;
    return highlight.withValues(alpha: highlight.a * touchFlashStrength(t));
  }

  /// [_fittedSize], worked out again only when its [_FitKey] changes.
  double _fittedSizeOf(List<_Segment> segments, Size size) {
    final key = _FitKey.of(segments, size, _fontFamily);
    final last = _fitted;
    if (last != null && last.key == key) return last.size;
    final fitted = _fittedSize(segments, size, _fontFamily);
    _fitted = (key: key, size: fitted);
    return fitted;
  }

  /// Largest font size at which every segment fits in [size].
  static double _fittedSize(
    List<_Segment> segments,
    Size size,
    String fontFamily,
  ) {
    double heightAt(double fontSize) {
      final style = TextStyle(
        fontFamily: fontFamily,
        fontSize: fontSize,
        height: MushafPageView._lineHeight,
      );
      var total = 0.0;
      for (final segment in segments) {
        switch (segment) {
          case _Banner():
            total += MushafPageView._bannerExtent;
          case _Basmala(:final text):
            total +=
                _measure(
                  TextSpan(
                    text: text,
                    style: style.copyWith(fontSize: fontSize * _basmalaScale),
                  ),
                  size.width,
                ) +
                4;
          case _Paragraph(:final spans):
            total += _measure(
              TextSpan(children: spans, style: style),
              size.width,
            );
        }
      }
      return total;
    }

    var low = MushafPageView._minSize;
    var high = MushafPageView._maxSize;
    if (heightAt(low) > size.height) return low;
    for (var i = 0; i < 9; i++) {
      final mid = (low + high) / 2;
      if (heightAt(mid) <= size.height) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return low;
  }

  /// A paragraph of ayahs, justified. With [centreLast], its last line
  /// stands in the middle while the lines above stay justified: the last
  /// line of a surah, as the Mushaf prints it. Flutter justifies every line
  /// but the last and cannot centre that one alone, so the paragraph is laid
  /// out whole with its last line unseen, and that line is set over it,
  /// centred, in the same place.
  static Widget _paragraph(
    List<InlineSpan> spans,
    TextStyle style, {
    required double width,
    required bool centreLast,
    Key? key,
  }) {
    Widget text(List<InlineSpan> children, TextAlign align, {Key? key}) =>
        Text.rich(
          TextSpan(children: children),
          key: key,
          textAlign: align,
          textScaler: TextScaler.noScaling,
          style: style,
        );
    final whole = text(spans, TextAlign.justify, key: key);
    if (!centreLast) return whole;
    final painter = TextPainter(
      text: TextSpan(children: spans, style: style),
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: width);
    final length = painter.plainText.length;
    final start = length == 0
        ? 0
        : painter.getLineBoundary(TextPosition(offset: length - 1)).start;
    painter.dispose();
    final (head, tail) = _splitAt(spans, start);
    if (tail.isEmpty) return whole;
    // The last line in the paragraph keeps its place and what a screen
    // reader finds there, but is not drawn: the line set over it is, and
    // takes the touches.
    final clear = style.color?.withValues(alpha: 0);
    final unseen = [
      ...head,
      for (final span in tail)
        if (span is TextSpan)
          TextSpan(
            text: span.text,
            children: span.children,
            recognizer: span.recognizer,
            semanticsLabel: span.semanticsLabel,
            style: (span.style ?? const TextStyle()).copyWith(
              color: clear,
              backgroundColor: span.style?.backgroundColor == null
                  ? null
                  : clear,
            ),
          )
        else
          span,
    ];
    return Stack(
      children: [
        text(unseen, TextAlign.justify, key: key),
        PositionedDirectional(
          start: 0,
          end: 0,
          bottom: 0,
          child: ExcludeSemantics(child: text(tail, TextAlign.center)),
        ),
      ],
    );
  }

  /// [spans] cut at the character [offset]: what comes before and after.
  static (List<InlineSpan>, List<InlineSpan>) _splitAt(
    List<InlineSpan> spans,
    int offset,
  ) {
    final head = <InlineSpan>[];
    final tail = <InlineSpan>[];
    var at = 0;
    for (final span in spans) {
      final size = span.toPlainText(includeSemanticsLabels: false).length;
      final text = span is TextSpan ? span.text : null;
      if (at + size <= offset) {
        head.add(span);
      } else if (at >= offset ||
          span is! TextSpan ||
          text == null ||
          span.children != null) {
        tail.add(span);
      } else {
        TextSpan part(String piece) => TextSpan(
          text: piece,
          style: span.style,
          recognizer: span.recognizer,
          semanticsLabel: span.semanticsLabel,
        );
        head.add(part(text.substring(0, offset - at)));
        tail.add(part(text.substring(offset - at)));
      }
      at += size;
    }
    return (head, tail);
  }

  static double _measure(InlineSpan span, double width) {
    final painter = TextPainter(
      text: span,
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  @override
  Widget build(BuildContext context) {
    final colors = QuranColors.of(context);
    final segments = _segments(
      colors,
      Theme.of(context).colorScheme.tertiary,
      context.l10n.ayahNumber,
    );

    final page = LayoutBuilder(
      builder: (context, constraints) {
        final fitted = _fittedSizeOf(segments, constraints.biggest);
        final quran = TextStyle(
          fontFamily: _fontFamily,
          fontSize: fitted * _fontScale,
          height: MushafPageView._lineHeight,
          color: colors.ink,
        );
        // Quran text size follows the reader's own setting, so it is not
        // scaled again by the system. Larger text scrolls in the frame.
        return SingleChildScrollView(
          controller: _scroll,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final segment in segments)
                  switch (segment) {
                    _Banner(:final surah) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: SizedBox(
                        height: MushafPageView._bannerExtent - 16,
                        child: SurahBanner(surah: surah, style: widget.frame),
                      ),
                    ),
                    _Basmala(:final text, :final surah, :final highlighted) =>
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: _basmala(
                          surah,
                          Text(
                            text,
                            textAlign: TextAlign.center,
                            textScaler: TextScaler.noScaling,
                            // Smaller than the ayahs, as printed.
                            style: quran.copyWith(
                              fontSize: quran.fontSize! * _basmalaScale,
                              backgroundColor: highlighted
                                  ? colors.highlight
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    _Paragraph(
                      :final spans,
                      :final selected,
                      :final endsSurah,
                    ) =>
                      _paragraph(
                        spans,
                        quran,
                        width: constraints.maxWidth,
                        centreLast: endsSurah,
                        key: selected == null ? null : _selectedParagraph,
                      ),
                  },
              ],
            ),
          ),
        );
      },
    );
    final resize = widget.onFontScaleChanged;
    // Taps on the page come here before its frame, to find the ayah touched.
    final tappable = GestureDetector(
      excludeFromSemantics: true,
      onTapUp: _onTapUp,
      child: page,
    );
    final body = resize == null
        ? tappable
        : PinchZoom(
            value: widget.fontScale,
            min: AppSettings.minReaderFontScale,
            max: AppSettings.maxReaderFontScale,
            onChanging: (scale) => setState(() => _pinched = scale),
            onChanged: resize,
            child: tappable,
          );
    if (!widget.framed) return body;
    return ReaderPaintedMark(
      child: MushafPageFrame(
        metadata: texts.metadata,
        page: widget.page,
        onTap: widget.onTap,
        spread: widget.spread,
        child: body,
      ),
    );
  }
}

/// Everything the fitted size of a page depends on: the room, the font, and
/// the characters and weights of the text, which a page's text, its digits,
/// its hizb marks and its bookmarked (bold) ayahs decide. Colours and
/// highlights do not move a line, so they are not in it.
@immutable
class _FitKey {
  const _FitKey(this.size, this.fontFamily, this.text);

  factory _FitKey.of(List<_Segment> segments, Size size, String fontFamily) {
    final text = StringBuffer();
    void add(InlineSpan span) {
      span.visitChildren((child) {
        if (child is TextSpan) {
          // Bold or not, written beside the text it is set in.
          text
            ..write('\u0000')
            ..write(child.style?.fontWeight?.value ?? 0)
            ..write(child.text ?? '');
        }
        return true;
      });
    }

    for (final segment in segments) {
      switch (segment) {
        case _Banner(:final surah):
          text.write('\u0001${surah.number}');
        case _Basmala(text: final basmala):
          text.write('\u0002$basmala');
        case _Paragraph(:final spans):
          text.write('\u0003');
          spans.forEach(add);
      }
    }
    return _FitKey(size, fontFamily, text.toString());
  }

  final Size size;
  final String fontFamily;

  /// The page's text as it is laid out.
  final String text;

  @override
  bool operator ==(Object other) =>
      other is _FitKey &&
      other.size == size &&
      other.fontFamily == fontFamily &&
      other.text == text;

  @override
  int get hashCode => Object.hash(size, fontFamily, text);
}

sealed class _Segment {
  const _Segment();
}

class _Banner extends _Segment {
  const _Banner(this.surah);
  final Surah surah;
}

class _Basmala extends _Segment {
  const _Basmala(this.text, {required this.surah, this.highlighted = false});
  final String text;

  /// The surah it opens.
  final int surah;

  /// Whether it is chosen.
  final bool highlighted;
}

class _Paragraph extends _Segment {
  const _Paragraph(this.spans, this.selected, {this.endsSurah = false});
  final List<InlineSpan> spans;
  final TextSelection? selected;

  /// Whether its last ayah is its surah's last: its last line is then
  /// centred, as printed.
  final bool endsSurah;
}
