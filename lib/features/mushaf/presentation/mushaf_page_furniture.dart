import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import '../../settings/domain/app_settings.dart';
import 'mushaf_ornaments.dart';
import 'reader_header_layout.dart';

/// What a Mushaf page carries around its text, as a printed copy does: a
/// header with the surah, the hizb and the juz over a thin rule, and a
/// footer with the page number under one. Ink and the accent on the paper,
/// in the Quran font: part of the page, never a bar or a chip over it.

/// The style of the words around a Mushaf page, in [colors]' ink.
TextStyle mushafLabelStyle(QuranColors colors) => TextStyle(
  fontFamily: AppTokens.quranFontFamily,
  fontSize: AppTokens.readerLabelSize,
  height: AppTokens.readerLabelLineHeight,
  leadingDistribution: TextLeadingDistribution.even,
  color: colors.ink,
);

/// The sign the Mushaf sets where a quarter of a hizb begins (۞).
const String rubElHizb = '۞';

/// One of a page's words that can be tapped: the surah, the hizb, the juz,
/// the page number, or an arrow. Ink on the paper with no pill around it; a
/// press shows a soft wash, and the whole height of its row takes the tap.
class MushafPageLabel extends StatelessWidget {
  /// Creates a label showing [text], or [icon] when [text] is null.
  const MushafPageLabel({
    super.key,
    this.text,
    this.icon,
    required this.label,
    required this.tooltip,
    required this.onPressed,
  }) : assert((text == null) != (icon == null));

  /// How much narrower a label can be made before its words are cut: the
  /// padding its two sides can spare.
  static const double give = 2 * (AppTokens.spaceSmall - AppTokens.spaceTiny);

  /// The words, styled; their ornaments may be in the accent.
  final InlineSpan? text;

  /// An arrow, shown instead of words.
  final IconData? icon;

  /// What the label says, for screen readers: its words without ornaments.
  final String label;

  /// What a tap does, for screen readers and a long press.
  final String tooltip;

  /// Called on tap.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = QuranColors.of(context);
    final text = this.text;
    final Widget content = text == null
        ? SizedBox(
            width: AppTokens.minTarget,
            // The Mushaf turns right to left in every language, so its
            // arrows are never mirrored.
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Icon(
                icon,
                size: AppTokens.readerLabelIcon,
                color: colors.ayahNumber,
              ),
            ),
          )
        : YieldingPadding(
            most: AppTokens.spaceSmall,
            least: AppTokens.spaceTiny,
            child: Text.rich(
              text,
              // The page runs right to left in every language, but its words
              // are the app's: read that way, "¾ Hizb 60" keeps its order.
              textDirection: WidgetsLocalizations.of(context).textDirection,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: '$label, $tooltip',
        // The node replaces its children's semantics, so it carries the tap.
        onTap: onPressed,
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AppTokens.radiusField),
            // The words are small; the touch target is a row's full height.
            child: SizedBox(height: AppTokens.minTarget, child: content),
          ),
        ),
      ),
    );
  }
}

/// A word of the header, in every wording it has, from the longest to the
/// shortest: the header writes the longest its row has room for.
@immutable
class MushafHeaderItem {
  /// Creates an item worded [wordings], longest first.
  const MushafHeaderItem({
    required this.wordings,
    required this.tooltip,
    required this.onPressed,
    this.marked = false,
    this.primary = false,
  }) : assert(wordings.length > 0);

  /// The wordings, longest first.
  final List<String> wordings;

  /// What a tap does.
  final String tooltip;

  /// Called on tap.
  final VoidCallback onPressed;

  /// Whether the sign of a quarter's start (۞) goes before the words, in
  /// the accent: on the hizb of a page on which a quarter begins.
  final bool marked;

  /// Whether this is the word the eye looks for first, the surah's name:
  /// written a step larger, at the ink's full strength. The others are
  /// written softer.
  final bool primary;

  /// Wording [index], or the shortest when there are fewer.
  String wording(int index) => wordings[index.clamp(0, wordings.length - 1)];
}

/// The header of a Mushaf page: the surah at the reading start, the juz at
/// the end, the hizb in the middle, over a thin rule.
///
/// Each word takes the room it needs. When the row is short, room is found
/// in this order, so that the surah's name is never cut: the gaps and the
/// padding close up ([ReaderHeaderLayout]), the hizb is written shorter
/// («¾ الحزب ٥٨»), the surah's name drops its «سورة», and the hizb gives
/// its place up. Only in a row too narrow for the juz and the name alone
/// is any of them cut.
class MushafPageHeader extends StatelessWidget {
  /// Creates the header.
  const MushafPageHeader({
    super.key,
    required this.surah,
    required this.hizb,
    required this.juz,
  });

  /// The surah: with «سورة», then without.
  final MushafHeaderItem surah;

  /// The hizb: in words, then with a figure for the fraction.
  final MushafHeaderItem hizb;

  /// The juz.
  final MushafHeaderItem juz;

  /// The wordings tried, in order: the surah's and the hizb's, the hizb
  /// left out where it is null.
  static const List<(int, int?)> _plans = [(0, 0), (0, 1), (1, 1), (1, null)];

  @override
  Widget build(BuildContext context) {
    final colors = QuranColors.of(context);
    return MediaQuery.withClampedTextScaling(
      // The row has fixed room above the page.
      maxScaleFactor: 1.3,
      child: SizedBox(
        height: AppTokens.readerHeaderExtent,
        child: Stack(
          children: [
            const PositionedDirectional(
              start: 0,
              end: 0,
              bottom: AppTokens.spaceTiny,
              child: MushafPageRule(),
            ),
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final style = DefaultTextStyle.of(context).style
                      .merge(mushafLabelStyle(colors));
                  final direction = WidgetsLocalizations.of(context)
                      .textDirection;
                  final scaler = MediaQuery.textScalerOf(context);
                  InlineSpan span(MushafHeaderItem item, int wording) =>
                      TextSpan(
                        style: item.primary
                            ? style.copyWith(
                                fontSize: AppTokens.readerTitleSize,
                              )
                            : style.copyWith(
                                color: colors.ink.withValues(
                                  alpha: AppTokens.readerSecondaryOpacity,
                                ),
                              ),
                        children: [
                          if (item.marked)
                            TextSpan(
                              text: '$rubElHizb ',
                              style: TextStyle(color: colors.ayahNumber),
                            ),
                          TextSpan(text: item.wording(wording)),
                        ],
                      );
                  double width(InlineSpan text) {
                    final painter = TextPainter(
                      text: text,
                      textDirection: direction,
                      textScaler: scaler,
                      maxLines: 1,
                    )..layout();
                    final width = painter.width.ceilToDouble();
                    painter.dispose();
                    return width;
                  }

                  // A plan fits when its words, with the least padding and
                  // the least gaps the row closes up to, take the row.
                  bool fits((int, int?) plan) {
                    final (name, quarter) = plan;
                    final words = [
                      width(span(surah, name)),
                      width(span(juz, 0)),
                      if (quarter != null) width(span(hizb, quarter)),
                    ];
                    final need =
                        words.fold<double>(0, (sum, w) => sum + w) +
                        words.length * 2 * AppTokens.spaceTiny +
                        (words.length - 1) * AppTokens.spaceTiny;
                    return need <= constraints.maxWidth;
                  }

                  final (name, quarter) = _plans.firstWhere(
                    fits,
                    orElse: () => _plans.last,
                  );
                  Widget slot(
                    ReaderHeaderSide side,
                    MushafHeaderItem item,
                    int wording,
                  ) => ReaderHeaderSlot(
                    side: side,
                    give: MushafPageLabel.give,
                    child: MushafPageLabel(
                      text: span(item, wording),
                      label: item.wording(wording),
                      tooltip: item.tooltip,
                      onPressed: item.onPressed,
                    ),
                  );
                  return ReaderHeaderLayout(
                    children: [
                      slot(ReaderHeaderSide.start, surah, name),
                      if (quarter != null)
                        slot(ReaderHeaderSide.middle, hizb, quarter),
                      slot(ReaderHeaderSide.end, juz, 0),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The footer of a Mushaf page, under a thin rule: the page number in the
/// middle, in a small plaque of the person's surah frame style, with a step
/// to the previous page on its right and to the next on its left. The Mushaf turns right to left in every language, so the sides
/// never swap.
class MushafPageFooter extends StatelessWidget {
  /// Creates the footer.
  const MushafPageFooter({
    super.key,
    required this.number,
    this.plaque = SurahFrameStyle.cartouche,
    this.back,
    this.onward,
  });

  /// The page number.
  final Widget number;

  /// The shape of the plaque the number stands in: the one that frames the
  /// surahs' names, so the page's ornaments match.
  final SurahFrameStyle plaque;

  /// The step back, at the right; room kept for it when null.
  final Widget? back;

  /// The step onward, at the left; room kept for it when null.
  final Widget? onward;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: SizedBox(
      height: AppTokens.readerFooterExtent,
      child: Stack(
        children: [
          const PositionedDirectional(
            start: 0,
            end: 0,
            top: AppTokens.spaceTiny,
            child: MushafPageRule(),
          ),
          Positioned.fill(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  back ?? const SizedBox(width: AppTokens.minTarget),
                  Flexible(
                    child: _Plaque(style: plaque, child: number),
                  ),
                  onward ?? const SizedBox(width: AppTokens.minTarget),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// [child] standing in a plaque of [style], whose ends are kept clear of it.
class _Plaque extends StatelessWidget {
  const _Plaque({required this.style, required this.child});

  final SurahFrameStyle style;
  final Widget child;

  /// The plaque's height.
  static const double _height =
      AppTokens.readerFooterExtent * AppTokens.readerPlaqueShare;

  @override
  Widget build(BuildContext context) {
    final colors = QuranColors.of(context);
    return CustomPaint(
      painter: PagePlaquePainter(
        style: style,
        height: _height,
        // Filled as the ayah numbers' medallions are, so it reads as one of
        // the page's ornaments.
        paper: colors.ayahNumberFill,
        stroke: colors.ayahNumber,
      ),
      child: Padding(
        // The plaque's ends come to a point or a curve; the number keeps
        // inside them.
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: _height * 0.4,
        ),
        child: ConstrainedBox(
          // A short number still gets a plaque of a plaque's proportions.
          constraints: const BoxConstraints(minWidth: _height * 1.6),
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    );
  }
}

/// The thin rule between a Mushaf page's text and its header or footer, in
/// the accent, with a small diamond at each end.
class MushafPageRule extends StatelessWidget {
  /// Creates the rule.
  const MushafPageRule({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppTokens.readerRuleDiamond,
    width: double.infinity,
    child: CustomPaint(
      painter: _RulePainter(color: QuranColors.of(context).ayahNumber),
    ),
  );
}

/// Paints the rule across its box, with a diamond at each end. The same
/// both ways, so it reads alike in either direction.
class _RulePainter extends CustomPainter {
  const _RulePainter({required this.color});

  final Color color;

  /// How strong the line is, beside its diamonds.
  static const double _lineAlpha = 0.55;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final half = size.height / 2;
    canvas.drawLine(
      Offset(half * 2, middle),
      Offset(size.width - half * 2, middle),
      Paint()
        ..color = color.withValues(alpha: color.a * _lineAlpha)
        ..strokeWidth = AppTokens.readerRule,
    );
    final diamond = Paint()..color = color;
    for (final x in [half, size.width - half]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, middle - half)
          ..lineTo(x + half, middle)
          ..lineTo(x, middle + half)
          ..lineTo(x - half, middle)
          ..close(),
        diamond,
      );
    }
  }

  @override
  bool shouldRepaint(_RulePainter old) => old.color != color;
}
