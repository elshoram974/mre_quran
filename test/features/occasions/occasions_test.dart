import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/fasting/domain/sunnah_fasts.dart';
import 'package:mre_quran/features/occasions/domain/occasions.dart';
import 'package:mre_quran/features/prayer/domain/hijri_date.dart';

void main() {
  final today = DateTime(2026, 12, 25);

  test('each occasion comes once, soonest first, on its Hijri day', () {
    final dates = OccasionPlan.next(today: today);
    expect(dates.map((d) => d.occasion).toSet(), Occasion.values.toSet());
    expect(dates.length, Occasion.values.length);
    for (var i = 0; i < dates.length; i++) {
      final hijri = HijriDate.of(dates[i].day);
      expect(
        (hijri.month, hijri.day),
        (dates[i].occasion.month, dates[i].occasion.day),
      );
      if (i > 0) expect(dates[i].day.isBefore(dates[i - 1].day), isFalse);
    }
    expect(dates.first.occasion, Occasion.israMiraj);
  });

  test('the moved Hijri date moves them', () {
    DateTime isra(int shift) => OccasionPlan.next(
      today: today,
      hijriOf: (day) => HijriDate.of(day, shift: shift),
    ).firstWhere((d) => d.occasion == Occasion.israMiraj).day;
    expect(isra(1), isra(0).subtract(const Duration(days: 1)));
  });

  test('a passed reminder gives way to next year', () {
    final first = OccasionPlan.next(today: today).first;
    final after = OccasionPlan.reminderAt(first.day);
    final next = OccasionPlan.next(
      today: after,
      after: after,
    ).firstWhere((d) => d.occasion == first.occasion);
    expect(next.day.difference(first.day).inDays, greaterThan(300));
  });

  test('no day is reminded of both as an occasion and as a fast', () {
    for (final occasion in Occasion.values.where((o) => o.reminds)) {
      final fasts = FastingPlan.reasonsOn(
        // A Friday, so the weekly fasts do not count.
        DateTime(2027, 1, 1),
        HijriDate(year: 1448, month: occasion.month, day: occasion.day),
        {SunnahFast.arafah, SunnahFast.ashura},
      );
      expect(fasts, isEmpty, reason: occasion.name);
    }
  });

  test('the ids are its own', () {
    final ids = {for (final o in Occasion.values) OccasionPlan.idOf(o)};
    expect(ids.length, Occasion.values.length);
    expect(ids.every(OccasionPlan.owns), isTrue);
    expect(ids.every(FastingPlan.owns), isFalse);
  });
}
