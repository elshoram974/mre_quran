import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/quran_colors.dart';
import 'reader_header_layout.dart';

/// What a Mushaf page carries around its text: a header with the surah, the
/// hizb where a quarter of it begins, and the juz, and a footer with the
/// page number. They are set apart from the text by the room around them
/// and by their type: the app's own font, not the Quran's, in the accent
/// and a softer ink. No rule, frame or pill: the page stays the page.

/// The style of the softer words around a Mushaf page (the hizb, the juz):
/// the app's font, in [colors]' ink at [AppTokens.readerSecondaryOpacity].
TextStyle mushafLabelStyle(BuildContext context, QuranColors colors) =>
    (Theme.of(context).textTheme.labelLarge ?? const TextStyle()).copyWith(
      fontSize: AppTokens.readerLabelSize,
      fontWeight: FontWeight.w500,
      height: AppTokens.readerLabelLineHeight,
      leadingDistribution: TextLeadingDistribution.even,
      color: colors.ink.withValues(alpha: AppTokens.readerSecondaryOpacity),
      // Figures keep one width, so a page number does not shift as it turns.
      fontFeatures: const [FontFeature.tabularFigures()],
    );

/// The style of the words the eye looks for first (the surah's name, the
/// page number): a step larger, bolder, and in the accent of the ayah
/// numbers, so they read as the page's own ornaments.
TextStyle mushafTitleStyle(BuildContext context, QuranColors colors) =>
    mushafLabelStyle(context, colors).copyWith(
      fontSize: AppTokens.readerTitleSize,
      fontWeight: FontWeight.w600,
      color: colors.ayahNumber,
    );

/// The sign the Mushaf sets where a quarter of a hizb begins (۞).
const String rubElHizb = '۞';

/// One of a page's words that can be tapped: the surah, the hizb, the juz,
/// the page number, or an arrow. Words on the paper with no pill around
/// them; a press shows a soft wash.
///
/// The words sit in their row ([AppTokens.readerLabelBand]) at [edge] of a
/// touch target's height: the target reaches past the row into the page's
/// own margin, so a small row still takes a full-size tap.
class MushafPageLabel extends StatelessWidget {
  /// Creates a label showing [text], or [icon] when [text] is null.
  const MushafPageLabel({
    super.key,
    this.text,
    this.icon,
    required this.label,
    required this.tooltip,
    required this.onPressed,
    this.edge = VerticalDirection.down,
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

  /// Where the row of words sits in the touch target: at its top
  /// ([VerticalDirection.down], the header, whose target reaches down into
  /// the page) or its bottom ([VerticalDirection.up], the footer).
  final VerticalDirection edge;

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
                color: colors.ink.withValues(
                  alpha: AppTokens.readerSecondaryOpacity,
                ),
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
              // One line box for every label, whatever its size, so the
              // smaller words sit on the surah's name's baseline.
              strutStyle: const StrutStyle(
                fontSize: AppTokens.readerTitleSize,
                height: AppTokens.readerLabelLineHeight,
                leadingDistribution: TextLeadingDistribution.even,
                forceStrutHeight: true,
              ),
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
            // The words are small; the touch target is a full one.
            child: SizedBox(
              height: AppTokens.minTarget,
              child: Align(
                alignment: edge == VerticalDirection.down
                    ? Alignment.topCenter
                    : Alignment.bottomCenter,
                child: SizedBox(
                  height: AppTokens.readerLabelBand,
                  child: Center(widthFactor: 1, child: content),
                ),
              ),
            ),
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
  /// the accent.
  final bool marked;

  /// Whether this is the word the eye looks for first, the surah's name:
  /// written in [mushafTitleStyle]. The others are in [mushafLabelStyle].
  final bool primary;

  /// Wording [index], or the shortest when there are fewer.
  String wording(int index) => wordings[index.clamp(0, wordings.length - 1)];
}

/// The header of a Mushaf page: the surah at the reading start, the juz at
/// the end, and, on a page where a quarter of a hizb begins, the hizb in
/// the middle.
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
    this.hizb,
    required this.juz,
  });

  /// The surah: with «سورة», then without.
  final MushafHeaderItem surah;

  /// The hizb: in words, then with a figure for the fraction. Null on a
  /// page where no quarter begins: the hizb is told where it changes, as a
  /// printed Mushaf marks it, not on every page.
  final MushafHeaderItem? hizb;

  /// The juz.
  final MushafHeaderItem juz;

  /// The wordings tried, in order: the surah's and the hizb's, the hizb
  /// left out where it is null.
  static const List<(int, int?)> _plans = [(0, 0), (0, 1), (1, 1), (1, null)];

  /// The wordings tried without a hizb.
  static const List<(int, int?)> _plansAlone = [(0, null), (1, null)];

  @override
  Widget build(BuildContext context) {
    final colors = QuranColors.of(context);
    final hizb = this.hizb;
    final plans = hizb == null ? _plansAlone : _plans;
    return MediaQuery.withClampedTextScaling(
      // The row has fixed room above the page.
      maxScaleFactor: AppTokens.readerLabelMaxScale,
      child: SizedBox(
        // The words' row and, under it, the rest of their touch targets,
        // which reach into the page's own margin.
        height: AppTokens.minTarget,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final soft = mushafLabelStyle(context, colors);
            final title = mushafTitleStyle(context, colors);
            final direction = WidgetsLocalizations.of(context).textDirection;
            final scaler = MediaQuery.textScalerOf(context);
            InlineSpan span(MushafHeaderItem item, int wording) => TextSpan(
              style: item.primary ? title : soft,
              children: [
                if (item.marked)
                  TextSpan(
                    text: '$rubElHizb ',
                    // The app's font draws the sign too small to read: it is
                    // the Mushaf's own ornament, so it takes the Quran font.
                    style: TextStyle(
                      fontFamily: AppTokens.quranFontFamily,
                      fontSize: AppTokens.readerTitleSize,
                      color: colors.ayahNumber,
                    ),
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

            // A plan fits when its words, with the least padding and the
            // least gaps the row closes up to, take the row.
            bool fits((int, int?) plan) {
              final (name, quarter) = plan;
              final words = [
                width(span(surah, name)),
                width(span(juz, 0)),
                if (hizb != null && quarter != null) width(span(hizb, quarter)),
              ];
              final need =
                  words.fold<double>(0, (sum, w) => sum + w) +
                  words.length * 2 * AppTokens.spaceTiny +
                  (words.length - 1) * AppTokens.spaceTiny;
              return need <= constraints.maxWidth;
            }

            final (name, quarter) = plans.firstWhere(
              fits,
              orElse: () => plans.last,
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
                if (hizb != null && quarter != null)
                  slot(ReaderHeaderSide.middle, hizb, quarter),
                slot(ReaderHeaderSide.end, juz, 0),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The footer of a Mushaf page: the page number in the middle, with a step
/// to the previous page on its right and to the next on its left. The
/// Mushaf turns right to left in every language, so the sides never swap.
class MushafPageFooter extends StatelessWidget {
  /// Creates the footer.
  const MushafPageFooter({
    super.key,
    required this.number,
    this.back,
    this.onward,
  });

  /// The page number.
  final Widget number;

  /// The step back, at the right; room kept for it when null.
  final Widget? back;

  /// The step onward, at the left; room kept for it when null.
  final Widget? onward;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: AppTokens.readerLabelMaxScale,
    child: SizedBox(
      // As the header's: the touch targets reach up into the page's margin.
      height: AppTokens.minTarget,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Row(
          children: [
            back ?? const SizedBox(width: AppTokens.minTarget),
            // Both sides keep the same room, so the number stands at the
            // page's centre.
            Expanded(child: Center(child: number)),
            onward ?? const SizedBox(width: AppTokens.minTarget),
          ],
        ),
      ),
    ),
  );
}
