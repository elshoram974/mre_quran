import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/domain/hijri_date.dart';
import 'package:mre_quran/features/prayer/domain/hijri_month.dart';

/// The Hijri date of [day] as the app's pages read it, as a list to compare.
List<int> _hijri(DateTime day, int shift) {
  final date = HijriDate.of(day, shift: shift);
  return [date.year, date.month, date.day];
}

/// Every month shown, oldest first.
Iterable<HijriMonth> _months() => Iterable.generate(
  HijriMonth.last.monthsSince(HijriMonth.first) + 1,
  HijriMonth.first.plus,
);

void main() {
  test('the known months of 1447 and 1448 run over their Gregorian days', () {
    // Umm al-Qura: Ramadan 1447 began on 18 February 2026 and had 30 days,
    // and 1448 began on 16 June 2026.
    final ramadan = const HijriMonth(1447, 9).days();
    expect(ramadan.first, DateTime(2026, 2, 18, 12));
    expect(ramadan.last, DateTime(2026, 3, 19, 12));
    expect(const HijriMonth(1447, 9).length, 30);
    expect(const HijriMonth(1448, 1).days().first, DateTime(2026, 6, 16, 12));
  });

  test('every day reads back as its month and number, with any shift, and '
      'the months follow each other with no gap', () {
    for (var shift = -2; shift <= 2; shift++) {
      DateTime? previous;
      for (final month in _months()) {
        final days = month.days(shift: shift);
        expect(days.length, anyOf(29, 30), reason: '$month');
        expect(days.length, month.length);
        expect(_hijri(days.first, shift), [month.year, month.month, 1]);
        expect(_hijri(days.last, shift), [
          month.year,
          month.month,
          days.length,
        ]);
        if (previous != null) {
          expect(
            days.first,
            DateTime(previous.year, previous.month, previous.day + 1, 12),
            reason: '$month, shift $shift',
          );
        }
        previous = days.last;
      }
    }
  });

  test('every day of a year reads back, not only the ends', () {
    for (var month = 1; month <= 12; month++) {
      final days = HijriMonth(1448, month).days(shift: 1);
      for (final (index, day) in days.indexed) {
        expect(_hijri(day, 1), [1448, month, index + 1]);
      }
    }
  });

  test('a day forward begins the month a day sooner, a day back later', () {
    const month = HijriMonth(1448, 9);
    final plain = month.days().first;
    expect(
      month.days(shift: 1).first,
      DateTime(plain.year, plain.month, plain.day - 1, 12),
    );
    expect(
      month.days(shift: -2).first,
      DateTime(plain.year, plain.month, plain.day + 2, 12),
    );
    expect(month.days(shift: 1).length, month.days().length);
  });

  test('the month of a date follows the person\'s shift, at any hour', () {
    // The last day of Sha'ban 1447 by the calendar.
    final eve = DateTime(2026, 2, 17, 23, 59);
    expect(HijriMonth.of(eve), const HijriMonth(1447, 8));
    expect(HijriMonth.of(eve, shift: 1), const HijriMonth(1447, 9));
    expect(
      HijriMonth.of(DateTime(2026, 2, 18), shift: -1),
      const HijriMonth(1447, 8),
    );
  });

  test('a year rolls over both ways', () {
    const dhulHijja = HijriMonth(1447, 12);
    const muharram = HijriMonth(1448, 1);
    expect(dhulHijja.plus(1), muharram);
    expect(muharram.plus(-1), dhulHijja);
    expect(muharram.plus(12), const HijriMonth(1449, 1));
    expect(muharram.plus(-13), const HijriMonth(1446, 12));
    expect(muharram.monthsSince(dhulHijja), 1);
    expect(dhulHijja.monthsSince(muharram), -1);
  });

  test('it stops at the calendar\'s ends', () {
    expect(HijriMonth.first.plus(-1), HijriMonth.first);
    expect(HijriMonth.last.plus(1), HijriMonth.last);
  });
}
