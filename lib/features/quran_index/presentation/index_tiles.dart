import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_tag.dart';
import '../../../core/widgets/press_scale.dart';
import '../domain/quran_metadata.dart';
import 'revelation_mark.dart';

/// The tag that says where [surah] was revealed: one colour for Meccan, another
/// for Medinan, so the two kinds tell apart at a glance down the list.
class RevelationTag extends StatelessWidget {
  /// Creates the tag of [surah].
  const RevelationTag(this.surah, {super.key});

  /// The surah.
  final Surah surah;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return switch (surah.revelation) {
      Revelation.meccan => AppTag(
        l10n.revelationMeccan,
        mark: const RevelationMark(Revelation.meccan),
        tone: AppTagTone.primary,
      ),
      Revelation.medinan => AppTag(
        l10n.revelationMedinan,
        mark: const RevelationMark(Revelation.medinan),
        tone: AppTagTone.accent,
      ),
    };
  }
}

/// A row of the surah list: its number, its name, where it was revealed and
/// how many ayahs it has, the page it begins on, and a button for more about
/// it.
class SurahTile extends StatelessWidget {
  /// Creates a row for [surah].
  const SurahTile({
    super.key,
    required this.surah,
    required this.digits,
    required this.onTap,
    this.onInfo,
    this.current = false,
    this.showRevelationOrder = false,
  });

  /// Surah to show.
  final Surah surah;

  /// Formats numbers for display.
  final String Function(int) digits;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  /// Opens more about the surah; no button when null.
  final VoidCallback? onInfo;

  /// Whether the reader is in this surah now.
  final bool current;

  /// Whether its place in the order of revelation is told too: only where
  /// the list is in that order, the sheet of facts has it otherwise.
  final bool showRevelationOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final name = surah.nameIn(language);
    return IndexRow(
      number: digits(surah.number),
      title: name,
      // In English, what the name means.
      subtitle: name == surah.arabicName ? null : surah.englishName,
      // The surah's name as the Mushaf writes it.
      titleFont: name == surah.arabicName ? AppTokens.quranFontFamily : null,
      mark: RevelationMark(surah.revelation),
      details: [
        surah.revelation == Revelation.meccan
            ? l10n.revelationMeccan
            : l10n.revelationMedinan,
        l10n.ayahCount(surah.ayahCount, digits(surah.ayahCount)),
        if (showRevelationOrder)
          l10n.revelationOrderTag(digits(surah.revelationOrder)),
      ].join(' · '),
      page: digits(surah.startPage),
      onTap: onTap,
      current: current,
      info: onInfo == null
          ? null
          : IconButton(
              tooltip: l10n.surahInfo(name),
              icon: const Icon(Icons.info_outline_rounded),
              onPressed: onInfo,
            ),
    );
  }
}

/// A row of the juz list: where it begins, and the words it begins with.
class JuzTile extends StatelessWidget {
  /// Creates a row for [juz] starting in the surah named [surahName].
  const JuzTile({
    super.key,
    required this.juz,
    required this.surahName,
    required this.digits,
    required this.onTap,
    this.opening,
    this.openingFont,
    this.current = false,
  });

  /// Juz to show.
  final Juz juz;

  /// Name of the surah the juz starts in, in the app's language.
  final String surahName;

  /// Formats numbers for display.
  final String Function(int) digits;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  /// The first words of its first ayah, as the Mushaf prints them.
  final String? opening;

  /// The font of [opening].
  final String? openingFont;

  /// Whether the reader is in this juz now.
  final bool current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IndexRow(
      number: digits(juz.number),
      title: l10n.juzTitle(digits(juz.number)),
      subtitle: l10n.juzStartsAt(surahName, digits(juz.ayah)),
      opening: opening,
      openingFont: openingFont,
      page: digits(juz.startPage),
      onTap: onTap,
      current: current,
    );
  }
}

/// A row of the hizb list: where it begins, and the words it begins with.
class HizbTile extends StatelessWidget {
  /// Creates a row for [hizb] starting in the surah named [surahName].
  const HizbTile({
    super.key,
    required this.hizb,
    required this.surahName,
    required this.digits,
    required this.onTap,
    this.opening,
    this.openingFont,
    this.current = false,
  });

  /// Hizb to show.
  final Hizb hizb;

  /// Name of the surah the hizb starts in, in the app's language.
  final String surahName;

  /// Formats numbers for display.
  final String Function(int) digits;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  /// The first words of its first ayah, as the Mushaf prints them.
  final String? opening;

  /// The font of [opening].
  final String? openingFont;

  /// Whether the reader is in this hizb now.
  final bool current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IndexRow(
      number: digits(hizb.number),
      title: l10n.hizbTitle(digits(hizb.number)),
      subtitle: l10n.juzStartsAt(surahName, digits(hizb.ayah)),
      opening: opening,
      openingFont: openingFont,
      page: digits(hizb.startPage),
      onTap: onTap,
      current: current,
    );
  }
}

/// A row of the sajda list.
class SajdaTile extends StatelessWidget {
  /// Creates a row for [sajda], in the surah named [surahName], in [juz].
  const SajdaTile({
    super.key,
    required this.sajda,
    required this.surahName,
    required this.juz,
    required this.digits,
    required this.onTap,
  });

  /// Sajda to show.
  final Sajda sajda;

  /// Name of the surah it is in, in the app's language.
  final String surahName;

  /// The juz it is in.
  final int juz;

  /// Formats numbers for display.
  final String Function(int) digits;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IndexRow(
      number: digits(sajda.number),
      title: l10n.sajdaTitle(surahName),
      subtitle: l10n.sajdaAt(digits(sajda.ayah), digits(juz)),
      page: digits(sajda.startPage),
      onTap: onTap,
    );
  }
}

/// The heading over a group of rows, such as the juz a pair of hizb belong
/// to.
class IndexSectionHeader extends StatelessWidget {
  /// Creates a heading reading [title].
  const IndexSectionHeader({
    super.key,
    required this.title,
    this.padding = AppTokens.indexHeaderPadding,
  });

  /// What the group is.
  final String title;

  /// The room around it.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: padding,
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Text(
              title,
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppTokens.spaceMedium),
            Expanded(
              child: Divider(
                height: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where a row stands among rows drawn as one sheet. A row with none above it
/// in the tree stands alone, as a sheet of its own.
class IndexGroupPlace extends InheritedWidget {
  /// Places [child] in a group.
  const IndexGroupPlace({
    super.key,
    required this.first,
    required this.last,
    this.divided = true,
    required super.child,
  });

  /// Whether it is the top row of its sheet.
  final bool first;

  /// Whether it is the bottom row of its sheet.
  final bool last;

  /// Whether a hairline parts it from the row above: not under a heading,
  /// which parts them itself.
  final bool divided;

  @override
  bool updateShouldNotify(IndexGroupPlace old) =>
      first != old.first || last != old.last || divided != old.divided;
}

/// A numbered row of the index and of search results: the number, the title,
/// then a line of text, the opening words of the place, or its details, and
/// the page at the end.
class IndexRow extends StatelessWidget {
  /// Creates a row.
  const IndexRow({
    super.key,
    required this.number,
    required this.title,
    this.titleFont,
    this.subtitle,
    this.opening,
    this.openingFont,
    this.mark,
    this.details,
    required this.page,
    required this.onTap,
    this.info,
    this.current = false,
  });

  /// Number at the start, already formatted.
  final String number;

  /// Main line.
  final String title;

  /// The font of [title], when not the app's.
  final String? titleFont;

  /// Second line.
  final String? subtitle;

  /// The first words of the place, in the Mushaf's script.
  final String? opening;

  /// The font of [opening].
  final String? openingFont;

  /// A small drawing before [details].
  final Widget? mark;

  /// A quiet line of facts under the title.
  final String? details;

  /// The page at the end, its number already formatted.
  final String page;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  /// A button after the page, such as one for more about the row.
  final Widget? info;

  /// Whether the reader is here now: the row is marked, and says so.
  final bool current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final subtitle = this.subtitle;
    final opening = this.opening;
    final details = this.details;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    // With large text the page goes under the title, so the title keeps the
    // row's width.
    final stacked = scale >= AppTokens.stackTextScale;
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    // Named, as a bare number beside the row's own reads as another of it.
    final pageLabel = Text(
      l10n.indexPageShort(page),
      semanticsLabel: l10n.pageNumber(page),
      style: theme.textTheme.labelMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    );
    final place = context.dependOnInheritedWidgetOfExactType<IndexGroupPlace>();
    final first = place?.first ?? true;
    final last = place?.last ?? true;
    const corner = Radius.circular(AppTokens.radiusCard);
    final line = BorderSide(
      color: scheme.outlineVariant.withValues(alpha: 0.5),
    );
    final row = Material(
      color: current ? scheme.secondaryContainer : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.vertical(
        top: first ? corner : Radius.zero,
        bottom: last ? corner : Radius.zero,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Semantics(
          selected: current,
          child: Stack(
            children: [
              // A hairline parts it from the row above, clear of the number.
              if (!first && (place?.divided ?? true))
                PositionedDirectional(
                  top: 0,
                  start: AppTokens.indexDividerIndent,
                  end: AppTokens.cardPadding,
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: Border(top: line)),
                    child: const SizedBox(width: double.infinity),
                  ),
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppTokens.indexRowMinHeight,
                ),
                child: Padding(
                  padding: AppTokens.indexRowPadding,
                  child: Row(
                    children: [
                      ConstrainedBox(
                        // Grows with the text, so three digits fit.
                        constraints: BoxConstraints(
                          minWidth: AppTokens.indexNumberWidth * scale,
                        ),
                        child: Text(
                          number,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTokens.spaceMedium),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: titleFont == null
                                  ? theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    )
                                  : theme.textTheme.titleLarge?.copyWith(
                                      fontFamily: titleFont,
                                      height: 1.7,
                                    ),
                            ),
                            // The Mushaf's letters hang low under the line.
                            if (titleFont != null)
                              SizedBox(height: AppTokens.quranNameRoom * scale),
                            if (subtitle != null) ...[
                              const SizedBox(height: AppTokens.spaceHairline),
                              Text(subtitle, style: quiet),
                            ],
                            if (opening != null) ...[
                              const SizedBox(height: AppTokens.spaceTiny),
                              Text(
                                opening,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: openingFont,
                                  fontSize:
                                      theme.textTheme.titleMedium?.fontSize,
                                  color: scheme.primary,
                                  height: 1.6,
                                ),
                              ),
                            ],
                            if (details != null || current)
                              Wrap(
                                spacing: AppTokens.spaceSmall,
                                runSpacing: AppTokens.spaceHairline,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (details != null)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (mark case final mark?) ...[
                                          IconTheme.merge(
                                            data: IconThemeData(
                                              size: AppTokens.iconTiny,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                            child: mark,
                                          ),
                                          const SizedBox(
                                            width: AppTokens.tagGap,
                                          ),
                                        ],
                                        Flexible(
                                          child: Text(details, style: quiet),
                                        ),
                                      ],
                                    ),
                                  if (current)
                                    Text(
                                      l10n.indexYouAreHere,
                                      style: quiet?.copyWith(
                                        color: scheme.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                ],
                              ),
                            if (stacked) ...[
                              const SizedBox(height: AppTokens.spaceTiny),
                              pageLabel,
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: AppTokens.spaceSmall),
                      if (!stacked) pageLabel,
                      if (info case final info?)
                        info
                      else
                        const SizedBox(width: AppTokens.spaceSmall),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // Only a row that stands alone gives under the finger: one of a joined
    // sheet would open a gap around itself.
    return first && last ? PressScale(child: row) : row;
  }
}
