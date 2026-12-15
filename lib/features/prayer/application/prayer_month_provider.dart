import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/hijri_month.dart';
import '../domain/prayer_times.dart';
import 'prayer_provider.dart';

/// One day of the prayer calendar: its Gregorian date, its day of the Hijri
/// month, and its times, null while there is no place to work them out for.
typedef PrayerMonthDay = ({DateTime date, int hijriDay, PrayerDay? times});

/// The days of a Hijri month, with the times at the person's place worked out
/// as today's are: the same method, tuning and Hijri shift. A month is worked
/// out only when it is looked at, and again only when one of those changes.
final prayerMonthProvider = Provider.autoDispose
    .family<List<PrayerMonthDay>, HijriMonth>((ref, month) {
      final (place, method, tuning) = ref.watch(
        prayerProvider.select((value) {
          final state = value.value;
          return (state?.place, state?.method, state?.tuning);
        }),
      );
      final shift = ref.watch(hijriShiftProvider);
      return [
        for (final (index, date) in month.days(shift: shift).indexed)
          (
            date: date,
            hijriDay: index + 1,
            times: place == null || method == null || tuning == null
                ? null
                : PrayerDay.compute(place, method, date, tuning: tuning),
          ),
      ];
    });
