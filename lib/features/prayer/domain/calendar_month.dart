import 'package:meta/meta.dart';

import 'hijri_date.dart';
import 'hijri_month.dart';

/// Which calendar a month is counted in.
enum CalendarBasis {
  /// Umm al-Qura's.
  hijri,

  /// The everyday one.
  gregorian,
}

/// A month of either calendar, as the date sheet pages through them, held to
/// the days the Hijri tables cover ([HijriMonth.first] to [HijriMonth.last]).
///
/// [shift] is the person's Hijri date adjustment, as everywhere else.
@immutable
class CalendarMonth {
  /// Creates the month [month] (1 to 12) of [year] in [basis].
  const CalendarMonth(this.basis, this.year, this.month);

  /// The month of [basis] that [date] falls in, held to the range.
  factory CalendarMonth.of(
    CalendarBasis basis,
    DateTime date, {
    int shift = 0,
  }) {
    if (basis == CalendarBasis.hijri) {
      final month = HijriMonth.of(date, shift: shift);
      return CalendarMonth(basis, month.year, month.month);
    }
    final held = clamp(date, shift: shift);
    return CalendarMonth(basis, held.year, held.month);
  }

  /// The calendar it is counted in.
  final CalendarBasis basis;

  /// The year in [basis].
  final int year;

  /// The month, 1 to 12.
  final int month;

  /// The first day any calendar shows, at noon.
  static DateTime firstDay({int shift = 0}) =>
      HijriMonth.first.days(shift: shift).first;

  /// The last day any calendar shows, at noon.
  static DateTime lastDay({int shift = 0}) =>
      HijriMonth.last.days(shift: shift).last;

  /// [date] at noon, held between [firstDay] and [lastDay].
  static DateTime clamp(DateTime date, {int shift = 0}) {
    final noon = DateTime(date.year, date.month, date.day, 12);
    final first = firstDay(shift: shift);
    final last = lastDay(shift: shift);
    if (noon.isBefore(first)) return first;
    return noon.isAfter(last) ? last : noon;
  }

  /// The years a month of [basis] can be chosen in.
  static (int, int) years(CalendarBasis basis, {int shift = 0}) =>
      basis == CalendarBasis.hijri
      ? (HijriMonth.first.year, HijriMonth.last.year)
      : (firstDay(shift: shift).year, lastDay(shift: shift).year);

  /// This month moved by [months], held to the range.
  CalendarMonth plus(int months, {int shift = 0}) {
    if (basis == CalendarBasis.hijri) {
      final moved = HijriMonth(year, month).plus(months);
      return CalendarMonth(basis, moved.year, moved.month);
    }
    // The first of the month, at noon: no month is skipped by a short one.
    return CalendarMonth.of(
      basis,
      DateTime(year, month + months, 1, 12),
      shift: shift,
    );
  }

  /// Its days in order, each at noon.
  List<DateTime> days({int shift = 0}) {
    if (basis == CalendarBasis.hijri) {
      return HijriMonth(year, month).days(shift: shift);
    }
    final first = firstDay(shift: shift);
    final last = lastDay(shift: shift);
    return [
      for (var day = 1; day <= DateTime(year, month + 1, 0).day; day++)
        if (DateTime(year, month, day, 12) case final date
            when !date.isBefore(first) && !date.isAfter(last))
          date,
    ];
  }

  /// The day of the month [date] has in [basis].
  static int dayOf(CalendarBasis basis, DateTime date, {int shift = 0}) =>
      basis == CalendarBasis.hijri
      ? HijriDate.of(date, shift: shift).day
      : date.day;

  @override
  bool operator ==(Object other) =>
      other is CalendarMonth &&
      other.basis == basis &&
      other.year == year &&
      other.month == month;

  @override
  int get hashCode => Object.hash(basis, year, month);

  @override
  String toString() => 'CalendarMonth(${basis.name}, $year, $month)';
}
