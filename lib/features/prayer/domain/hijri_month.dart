import 'package:hijri/hijri_calendar.dart';
import 'package:meta/meta.dart';

import 'hijri_date.dart';

/// A month of the Hijri calendar (Umm al-Qura), month 1 being Muharram.
///
/// Its days are worked out so that each one reads back as this month with
/// [HijriDate.of] and the same shift, the date every other page shows.
@immutable
class HijriMonth {
  /// Creates the month [month] (1 to 12) of [year].
  const HijriMonth(this.year, this.month) : assert(month >= 1 && month <= 12);

  /// The month [date] falls in, its Hijri date moved by [shift] days, never
  /// outside [first] and [last].
  factory HijriMonth.of(DateTime date, {int shift = 0}) {
    // Noon, so no change of the clock moves the date.
    final hijri = HijriDate.of(
      DateTime(date.year, date.month, date.day, 12),
      shift: shift,
    );
    return first.plus(HijriMonth(hijri.year, hijri.month).monthsSince(first));
  }

  /// The earliest month shown. The calendar's tables start at 1356, but give
  /// Sha'ban 1364 only 28 days, so the months shown begin after it.
  static const HijriMonth first = HijriMonth(1365, 1);

  /// The latest month shown.
  static const HijriMonth last = HijriMonth(1499, 12);

  /// The year, such as 1448.
  final int year;

  /// The month, 1 to 12.
  final int month;

  int get _ordinal => year * 12 + month - 1;

  /// How many months after [other] this one is; negative when before it.
  int monthsSince(HijriMonth other) => _ordinal - other._ordinal;

  /// The month [months] later (earlier when negative), stopping at [first]
  /// and [last].
  HijriMonth plus(int months) {
    final ordinal = (_ordinal + months).clamp(first._ordinal, last._ordinal);
    return HijriMonth(ordinal ~/ 12, ordinal % 12 + 1);
  }

  /// The number of days in the month: 29 or 30.
  int get length => HijriCalendar().getDaysInMonth(year, month);

  /// The Gregorian days of the month, in order and at noon, for someone who
  /// moved the Hijri date by [shift] days: with the date a day forward, the
  /// month begins a day sooner.
  List<DateTime> days({int shift = 0}) {
    final start = HijriCalendar().hijriToGregorian(year, month, 1);
    return [
      for (var i = 0; i < length; i++)
        DateTime(start.year, start.month, start.day - shift + i, 12),
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is HijriMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => 'HijriMonth($year, $month)';
}
