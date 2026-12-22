import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../settings/application/digits_provider.dart';
import '../application/prayer_provider.dart';
import '../domain/calendar_month.dart';
import '../domain/hijri_date.dart';
import 'prayer_labels.dart';

/// Asks for a day, picked in a month of the Hijri or the Gregorian calendar,
/// each day carrying both dates, so it also tells what one date is in the
/// other (D-193). Null when the sheet is closed without choosing.
///
/// [initial] is chosen as the sheet opens, and [today] is marked.
Future<DateTime?> showCalendarDateSheet(
  BuildContext context, {
  required DateTime initial,
  required DateTime today,
}) => AppSheet.show<DateTime>(
  context: context,
  builder: (_) => _DateSheet(initial: initial, today: today),
);

/// From this text size the month and the year stand one over the other.
const double _stackedScale = 1.3;

class _DateSheet extends ConsumerStatefulWidget {
  const _DateSheet({required this.initial, required this.today});

  final DateTime initial;
  final DateTime today;

  @override
  ConsumerState<_DateSheet> createState() => _DateSheetState();
}

class _DateSheetState extends ConsumerState<_DateSheet> {
  CalendarBasis _basis = CalendarBasis.hijri;
  late final int _shift = ref.read(hijriShiftProvider);
  late DateTime _chosen = CalendarMonth.clamp(widget.initial, shift: _shift);
  late CalendarMonth _month = CalendarMonth.of(_basis, _chosen, shift: _shift);

  void _read(CalendarBasis basis) => setState(() {
    _basis = basis;
    _month = CalendarMonth.of(basis, _chosen, shift: _shift);
  });

  /// Shows [month], the chosen day moving into it: the same day of the month,
  /// or its last where the month is shorter.
  void _show(CalendarMonth month) {
    final days = month.days(shift: _shift);
    final day = CalendarMonth.dayOf(_basis, _chosen, shift: _shift);
    setState(() {
      _month = month;
      _chosen = days.lastWhere(
        (date) => CalendarMonth.dayOf(_basis, date, shift: _shift) <= day,
        orElse: () => days.first,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(displayDigitsFormatterProvider);
    final language = Localizations.localeOf(context).languageCode;
    final days = _month.days(shift: _shift);
    String gregorianMonth(DateTime date) =>
        digits(DateFormat.yMMMM(language).format(date));
    String hijriMonth(DateTime date) {
      final hijri = HijriDate.of(date, shift: _shift);
      return l10n.hijriMonthYear(
        hijriMonthName(l10n, hijri.month),
        digits('${hijri.year}'),
      );
    }

    // What the month shown is called in the other calendar.
    final other = _basis == CalendarBasis.hijri ? gregorianMonth : hijriMonth;
    final from = other(days.first);
    final to = other(days.last);
    final previous = _month.plus(-1, shift: _shift);
    final next = _month.plus(1, shift: _shift);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        AppTokens.spaceTiny,
        AppTokens.gutterCompact,
        MediaQuery.paddingOf(context).bottom + AppTokens.gutterWide,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppTokens.spaceMedium,
        children: [
          AppSheetTitle(l10n.calendarGoTo, icon: Icons.event_outlined),
          AppSegmentedControl<CalendarBasis>(
            segments: {
              CalendarBasis.hijri: l10n.calendarHijri,
              CalendarBasis.gregorian: l10n.calendarGregorian,
            },
            value: _basis,
            onChanged: _read,
          ),
          _MonthAndYear(month: _month, shift: _shift, onChanged: _show),
          Row(
            children: [
              IconButton(
                tooltip: l10n.calendarPreviousMonth,
                onPressed: previous == _month ? null : () => _show(previous),
                icon: const AppBackChevron(),
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    from == to ? from : l10n.calendarSpan(from, to),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.calendarNextMonth,
                onPressed: next == _month ? null : () => _show(next),
                icon: const AppForwardChevron(),
              ),
            ],
          ),
          _DayGrid(
            days: days,
            basis: _basis,
            shift: _shift,
            chosen: _chosen,
            today: widget.today,
            onChosen: (date) => setState(() => _chosen = date),
          ),
          // The chosen day in both calendars.
          Semantics(
            liveRegion: true,
            child: Column(
              children: [
                Text(
                  hijriLabel(
                    l10n,
                    HijriDate.of(_chosen, shift: _shift),
                    digits,
                  ),
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                Text(
                  digits(DateFormat.yMMMMEEEEd(language).format(_chosen)),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_chosen),
            child: Text(l10n.calendarShowDay),
          ),
        ],
      ),
    );
  }
}

/// The month and the year shown, each picked from its list: any month of any
/// year in two presses.
class _MonthAndYear extends ConsumerWidget {
  const _MonthAndYear({
    required this.month,
    required this.shift,
    required this.onChanged,
  });

  final CalendarMonth month;
  final int shift;
  final ValueChanged<CalendarMonth> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final language = Localizations.localeOf(context).languageCode;
    final basis = month.basis;
    final (firstYear, lastYear) = CalendarMonth.years(basis, shift: shift);
    // A year at the range's edge may not have the month shown.
    CalendarMonth held(int year, int of) => basis == CalendarBasis.hijri
        ? CalendarMonth(basis, year, of)
        : CalendarMonth.of(basis, DateTime(year, of, 1, 12), shift: shift);
    final months = AppSelectField<int>(
      label: l10n.calendarMonth,
      value: month.month,
      options: [
        for (var i = 1; i <= 12; i++)
          AppSelectOption(
            value: i,
            label: basis == CalendarBasis.hijri
                ? hijriMonthName(l10n, i)
                : DateFormat.MMMM(language).format(DateTime(2000, i)),
          ),
      ],
      onChanged: (of) => onChanged(held(month.year, of)),
    );
    final years = AppSelectField<int>(
      label: l10n.calendarYear,
      value: month.year,
      showSelected: true,
      options: [
        for (var year = firstYear; year <= lastYear; year++)
          AppSelectOption(value: year, label: digits('$year')),
      ],
      onChanged: (year) => onChanged(held(year, month.month)),
    );
    if (MediaQuery.textScalerOf(context).scale(1) > _stackedScale) {
      return Column(spacing: AppTokens.spaceSmall, children: [months, years]);
    }
    return Row(
      spacing: AppTokens.spaceSmall,
      children: [
        Expanded(child: months),
        Expanded(child: years),
      ],
    );
  }
}

/// The days of a month under the names of the week's days, the week starting
/// where the language's does. A day shows its number in the calendar read,
/// and small under it its number in the other.
class _DayGrid extends ConsumerWidget {
  const _DayGrid({
    required this.days,
    required this.basis,
    required this.shift,
    required this.chosen,
    required this.today,
    required this.onChosen,
  });

  final List<DateTime> days;
  final CalendarBasis basis;
  final int shift;
  final DateTime chosen;
  final DateTime today;
  final ValueChanged<DateTime> onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final material = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // 0 is Sunday, in both of the lists below.
    final start = material.firstDayOfWeekIndex;
    final blanks = (days.first.weekday % 7 - start) % 7;
    final cells = <DateTime?>[for (var i = 0; i < blanks; i++) null, ...days];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return Material(
      type: MaterialType.transparency,
      child: Column(
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Text(
                      material.narrowWeekdays[(start + i) % 7],
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
          for (var row = 0; row < cells.length; row += 7)
            Row(
              children: [
                for (final date in cells.skip(row).take(7))
                  Expanded(
                    child: date == null
                        ? const SizedBox.shrink()
                        : _Day(
                            key: ValueKey(date),
                            date: date,
                            basis: basis,
                            shift: shift,
                            chosen: DateUtils.isSameDay(date, chosen),
                            today: DateUtils.isSameDay(date, today),
                            onTap: () => onChosen(date),
                          ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// One day of the grid: filled when chosen, ringed when it is today.
class _Day extends ConsumerWidget {
  const _Day({
    super.key,
    required this.date,
    required this.basis,
    required this.shift,
    required this.chosen,
    required this.today,
    required this.onTap,
  });

  final DateTime date;
  final CalendarBasis basis;
  final int shift;
  final bool chosen;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final language = Localizations.localeOf(context).languageCode;
    final second = basis == CalendarBasis.hijri
        ? CalendarBasis.gregorian
        : CalendarBasis.hijri;
    final ink = chosen
        ? scheme.onPrimary
        : date.weekday == DateTime.friday
        ? scheme.primary
        : scheme.onSurface;
    return Semantics(
      button: true,
      selected: chosen,
      label: [
        hijriLabel(l10n, HijriDate.of(date, shift: shift), digits),
        digits(DateFormat.yMMMMEEEEd(language).format(date)),
        if (today) l10n.calendarToday,
      ].join('، '),
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppTokens.spaceHairline),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              color: chosen ? scheme.primary : null,
              border: today ? Border.all(color: scheme.primary) : null,
              borderRadius: BorderRadius.circular(AppTokens.radiusBadge),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    digits('${CalendarMonth.dayOf(basis, date, shift: shift)}'),
                    style: theme.textTheme.titleSmall?.copyWith(color: ink),
                  ),
                  Text(
                    digits(
                      '${CalendarMonth.dayOf(second, date, shift: shift)}',
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: chosen
                          ? scheme.onPrimary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
