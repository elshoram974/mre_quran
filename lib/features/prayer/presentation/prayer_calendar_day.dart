import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/app_tag.dart';
import '../application/prayer_month_provider.dart';
import '../application/prayer_provider.dart';
import '../domain/prayer_times.dart';
import 'prayer_labels.dart';

/// How a day of the calendar is laid out in the room it has: how many of its
/// six times go side by side, and whether its date stands beside them.
@immutable
class PrayerCalendarLayout {
  /// Creates a layout.
  const PrayerCalendarLayout({required this.columns, this.beside = false});

  /// The layout for a day card with [width] inside it, from the room the
  /// widest name or time takes at the person's text size, so nothing is cut or
  /// made smaller: six across where they fit, else three, two or one.
  factory PrayerCalendarLayout.of(BuildContext context, double width) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    var cell = 0.0;
    for (final (words, style) in [
      for (final name in [
        l10n.prayerFajr,
        l10n.prayerSunrise,
        l10n.prayerDhuhr,
        l10n.prayerJumuah,
        l10n.prayerAsr,
        l10n.prayerMaghrib,
        l10n.prayerIsha,
      ])
        (name, text.labelMedium),
      // Two digits in the hour and in the minutes: the longest a time gets.
      for (final hour in [0, 12])
        (
          formatPrayerTime(context, DateTime(2000, 1, 1, hour, 58), (v) => v),
          text.titleSmall,
        ),
    ]) {
      painter
        ..text = TextSpan(text: words, style: style)
        ..layout();
      if (painter.width > cell) cell = painter.width;
    }
    painter.dispose();
    cell += AppTokens.spaceSmall;
    final dayWidth =
        AppTokens.calendarDayWidth * MediaQuery.textScalerOf(context).scale(1);
    if (width - dayWidth - AppTokens.spaceMedium >= cell * 6) {
      return const PrayerCalendarLayout(columns: 6, beside: true);
    }
    return PrayerCalendarLayout(
      columns: [
        6,
        3,
        2,
      ].firstWhere((columns) => width >= cell * columns, orElse: () => 1),
    );
  }

  /// Times in a row: 6, 3, 2 or 1.
  final int columns;

  /// Whether the date is at the start of the times' row, not over it.
  final bool beside;

  @override
  bool operator ==(Object other) =>
      other is PrayerCalendarLayout &&
      other.columns == columns &&
      other.beside == beside;

  @override
  int get hashCode => Object.hash(columns, beside);
}

/// One day of the prayer calendar: its Hijri day, weekday and Gregorian date,
/// then Fajr, sunrise and the other four prayers. Today is filled with the
/// accent and tagged; a Friday carries the mosque and its own badge.
class PrayerCalendarDay extends StatelessWidget {
  /// Creates the card for [day].
  const PrayerCalendarDay({
    super.key,
    required this.day,
    required this.today,
    required this.layout,
    required this.digits,
    this.chosen = false,
  });

  /// The day and its times.
  final PrayerMonthDay day;

  /// Whether it is today.
  final bool today;

  /// Whether the person went to it by its date: filled and tagged as today
  /// is, with its own tag.
  final bool chosen;

  /// How it is laid out.
  final PrayerCalendarLayout layout;

  /// Writes the digits as the app shows them.
  final String Function(String) digits;

  @override
  Widget build(BuildContext context) {
    final marked = today || chosen;
    final heading = _Heading(
      day: day,
      today: today,
      marked: marked,
      digits: digits,
    );
    final times = _Times(
      day: day,
      marked: marked,
      columns: layout.columns,
      digits: digits,
    );
    return Semantics(
      container: true,
      child: AppSurfaceCard(
        highlighted: marked,
        padding: const EdgeInsetsDirectional.all(AppTokens.spaceMedium),
        child: layout.beside
            ? Row(
                children: [
                  SizedBox(
                    width:
                        AppTokens.calendarDayWidth *
                        MediaQuery.textScalerOf(context).scale(1),
                    child: heading,
                  ),
                  const SizedBox(width: AppTokens.spaceMedium),
                  Expanded(child: times),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading,
                  const SizedBox(height: AppTokens.spaceMedium),
                  times,
                ],
              ),
      ),
    );
  }
}

/// The Hijri day in its badge, the weekday and the Gregorian date.
class _Heading extends StatelessWidget {
  const _Heading({
    required this.day,
    required this.today,
    required this.marked,
    required this.digits,
  });

  final PrayerMonthDay day;
  final bool today;

  /// Today, or the day gone to by date.
  final bool marked;
  final String Function(String) digits;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final language = Localizations.localeOf(context).languageCode;
    final friday = day.date.weekday == DateTime.friday;
    final ink = marked ? scheme.onPrimaryContainer : scheme.onSurface;
    final soft = marked ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    final accent = marked ? scheme.onPrimaryContainer : scheme.primary;
    final weekday = Text(
      DateFormat.EEEE(language).format(day.date),
      style: theme.textTheme.titleMedium?.copyWith(
        color: friday ? accent : ink,
        fontWeight: friday ? FontWeight.w700 : null,
      ),
    );
    return Row(
      children: [
        Container(
          constraints: const BoxConstraints(
            minWidth: AppTokens.badgeMedium,
            minHeight: AppTokens.badgeMedium,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppTokens.spaceTiny,
          ),
          decoration: BoxDecoration(
            color: friday ? scheme.primary : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              digits('${day.hijriDay}'),
              style: theme.textTheme.titleLarge?.copyWith(
                color: friday ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppTokens.spaceMedium),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppTokens.spaceSmall,
                runSpacing: AppTokens.spaceTiny,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (friday)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.mosque_outlined,
                          size: AppTokens.iconSmall,
                          color: accent,
                        ),
                        const SizedBox(width: AppTokens.spaceTiny),
                        Flexible(child: weekday),
                      ],
                    )
                  else
                    weekday,
                  if (today)
                    AppTag(l10n.calendarToday)
                  else if (marked)
                    AppTag(l10n.calendarChosen),
                ],
              ),
              Text(
                digits(DateFormat.yMMMd(language).format(day.date)),
                style: theme.textTheme.bodySmall?.copyWith(color: soft),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The six times, each under its name, in rows of [columns].
class _Times extends StatelessWidget {
  const _Times({
    required this.day,
    required this.marked,
    required this.columns,
    required this.digits,
  });

  final PrayerMonthDay day;
  final bool marked;
  final int columns;
  final String Function(String) digits;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final times = day.times;
    final name = theme.textTheme.labelMedium?.copyWith(
      color: marked ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
    );
    final value = theme.textTheme.titleSmall?.copyWith(
      color: marked ? scheme.onPrimaryContainer : scheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final cells = [
      (l10n.prayerFajr, times?.fajr),
      (l10n.prayerSunrise, times?.sunrise),
      (prayerNameOn(l10n, DailyPrayer.dhuhr, day.date), times?.dhuhr),
      (l10n.prayerAsr, times?.asr),
      (l10n.prayerMaghrib, times?.maghrib),
      (l10n.prayerIsha, times?.isha),
    ];
    return Column(
      children: [
        for (var row = 0; row < cells.length; row += columns)
          Padding(
            padding: EdgeInsetsDirectional.only(
              top: row == 0 ? 0 : AppTokens.spaceSmall,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (label, at) in cells.skip(row).take(columns))
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        children: [
                          Text(label, style: name, textAlign: TextAlign.center),
                          // Kept while there is no time, so nothing moves
                          // when it comes.
                          Text(
                            at == null
                                ? ''
                                : formatPrayerTime(context, at, digits),
                            style: value,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
