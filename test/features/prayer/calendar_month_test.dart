import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/calendar_month.dart';
import 'package:mre_quran/features/prayer/domain/hijri_month.dart';

void main() {
  final date = DateTime(2026, 12, 22, 12);

  test('a date falls in a month of each calendar', () {
    final hijri = CalendarMonth.of(CalendarBasis.hijri, date);
    expect(hijri, const CalendarMonth(CalendarBasis.hijri, 1448, 7));
    expect(hijri.days(), const HijriMonth(1448, 7).days());
    expect(CalendarMonth.dayOf(CalendarBasis.hijri, date), 13);
    final gregorian = CalendarMonth.of(CalendarBasis.gregorian, date);
    expect(gregorian, const CalendarMonth(CalendarBasis.gregorian, 2026, 12));
    expect(gregorian.days(), hasLength(31));
    expect(gregorian.days().first, DateTime(2026, 12, 1, 12));
  });

  test('months step across years, in either calendar', () {
    expect(
      const CalendarMonth(CalendarBasis.gregorian, 2026, 12).plus(1),
      const CalendarMonth(CalendarBasis.gregorian, 2027, 1),
    );
    expect(
      const CalendarMonth(CalendarBasis.hijri, 1448, 1).plus(-1),
      const CalendarMonth(CalendarBasis.hijri, 1447, 12),
    );
  });

  test('both calendars stop where the Hijri tables do', () {
    for (final shift in [-2, 0, 2]) {
      final first = CalendarMonth.firstDay(shift: shift);
      final last = CalendarMonth.lastDay(shift: shift);
      final opening = CalendarMonth.of(
        CalendarBasis.gregorian,
        DateTime(1900),
        shift: shift,
      );
      expect(opening.days(shift: shift).first, first);
      expect(opening.plus(-1, shift: shift), opening);
      final closing = CalendarMonth.of(
        CalendarBasis.gregorian,
        DateTime(2200),
        shift: shift,
      );
      expect(closing.days(shift: shift).last, last);
      expect(closing.plus(1, shift: shift), closing);
      expect(CalendarMonth.clamp(DateTime(1900), shift: shift), first);
      expect(CalendarMonth.clamp(DateTime(2200), shift: shift), last);
    }
  });
}
