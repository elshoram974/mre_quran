import '../../prayer/domain/hijri_date.dart';

/// The occasions of the Hijri year the app counts down to, each on its day.
enum Occasion {
  /// The first of Muharram.
  hijriNewYear(month: 1, day: 1),

  /// The 10th of Muharram.
  ashura(month: 1, day: 10, reminds: false),

  /// The 27th of Rajab: the date the night journey is commonly marked on,
  /// though no sound report fixes it.
  israMiraj(month: 7, day: 27),

  /// The first of Ramadan.
  ramadan(month: 9, day: 1),

  /// The last ten nights of Ramadan, which begin as the 20th ends.
  lastTenNights(month: 9, day: 21),

  /// Zakat al-Fitr, due before the Eid's prayer.
  zakatAlFitr(month: 9, day: 28),

  /// Eid al-Fitr.
  eidAlFitr(month: 10, day: 1, reminds: false),

  /// The first ten days of Dhu al-Hijjah.
  dhulHijjahTen(month: 12, day: 1),

  /// The Day of Arafah.
  arafah(month: 12, day: 9, reminds: false),

  /// Eid al-Adha.
  eidAlAdha(month: 12, day: 10, reminds: false);

  const Occasion({required this.month, required this.day, this.reminds = true});

  /// The Hijri month, 1 to 12.
  final int month;

  /// The day of that month.
  final int day;

  /// Whether it has a reminder of its own. The others are reminded of
  /// elsewhere, so that no day brings two notices: Ashura and Arafah by the
  /// fasting reminders, the Eids by the prayer alerts.
  final bool reminds;
}

/// An [occasion] on the calendar.
typedef OccasionDate = ({Occasion occasion, DateTime day});

/// Works out when the occasions come, and their reminders.
abstract final class OccasionPlan {
  /// The id of the first occasion's reminder; each has its own.
  static const int firstId = 7008000;

  /// The hour of the reminder, the evening before the day.
  static const int reminderHour = 21;

  /// How many days ahead [next] looks: a Hijri year and a little more.
  static const int lookAhead = 400;

  /// Whether [id] belongs to a plan of occasions.
  static bool owns(int id) =>
      id >= firstId && id < firstId + Occasion.values.length;

  /// The notification id of [occasion]'s reminder.
  static int idOf(Occasion occasion) => firstId + occasion.index;

  /// When the reminder for [day] comes: the evening before.
  static DateTime reminderAt(DateTime day) =>
      DateTime(day.year, day.month, day.day - 1, reminderHour);

  /// The next day of each occasion from [today] on, soonest first. With
  /// [after], only days whose reminder is still to come then.
  static List<OccasionDate> next({
    required DateTime today,
    DateTime? after,
    HijriDate Function(DateTime) hijriOf = HijriDate.of,
  }) {
    final found = <OccasionDate>[];
    final waiting = {...Occasion.values};
    for (var offset = 0; offset <= lookAhead && waiting.isNotEmpty; offset++) {
      final day = DateTime(today.year, today.month, today.day + offset);
      if (after != null && !reminderAt(day).isAfter(after)) continue;
      final hijri = hijriOf(day);
      for (final occasion in Occasion.values) {
        if (occasion.month == hijri.month &&
            occasion.day == hijri.day &&
            waiting.remove(occasion)) {
          found.add((occasion: occasion, day: day));
        }
      }
    }
    return found;
  }
}
