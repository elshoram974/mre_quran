import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/time/day_key.dart';

void main() {
  test('a day is written year-month-day with two digits', () {
    expect(dayKey(DateTime(2026, 3, 7, 23, 59)), '2026-03-07');
    expect(isDayKey('2026-03-07'), isTrue);
    expect(isDayKey('2026-3-7'), isFalse);
    expect(isDayKey('today'), isFalse);
  });

  test('the day before is by the calendar, across months, years and leap '
      'days', () {
    expect(dayBefore('2026-03-01'), '2026-02-28');
    expect(dayBefore('2024-03-01'), '2024-02-29');
    expect(dayBefore('2026-01-01'), '2025-12-31');
  });

  test('days between are whole calendar days, negative when it goes back', () {
    expect(daysBetween('2026-03-01', '2026-03-01'), 0);
    expect(daysBetween('2026-02-27', '2026-03-02'), 3);
    expect(daysBetween('2026-03-10', '2026-03-01'), -9);
    // A day with a clock change in it is still one day.
    expect(daysBetween('2026-03-28', '2026-03-29'), 1);
    expect(daysBetween('2026-10-24', '2026-10-25'), 1);
  });
}
