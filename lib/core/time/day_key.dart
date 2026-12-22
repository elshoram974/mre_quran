// Calendar days written `YYYY-MM-DD`, so a day is kept and compared by its
// date and never by 24-hour steps: a clock change makes a day 23 or 25 hours
// long, and a person may move the clock or cross time zones.

/// The calendar day of [time] on the clock it is read from.
String dayKey(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)}';
}

/// Whether [text] is a day written by [dayKey].
bool isDayKey(String text) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text);

/// The day before [day], by the calendar.
String dayBefore(String day) {
  final date = _date(day);
  return dayKey(DateTime(date.year, date.month, date.day - 1));
}

/// Whole calendar days from [from] to [to]: negative when [to] is earlier.
int daysBetween(String from, String to) {
  DateTime utc(String day) {
    final date = _date(day);
    return DateTime.utc(date.year, date.month, date.day);
  }

  return utc(to).difference(utc(from)).inDays;
}

DateTime _date(String day) => DateTime(
  int.parse(day.substring(0, 4)),
  int.parse(day.substring(5, 7)),
  int.parse(day.substring(8, 10)),
);
