import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../adhkar/domain/reminder_setting.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/prayer_times.dart';
import '../domain/custom_reminder.dart';

/// A time of day as the device formats it.
String formatReminderTime(
  BuildContext context,
  int minutes,
  String Function(String) formatDigits,
) => formatDigits(
  MaterialLocalizations.of(context)
      .formatTimeOfDay(TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60)),
);

/// The name of weekday [weekday] (1 Monday to 7 Sunday) in [locale].
String weekdayName(String locale, int weekday) =>
    // 1 January 2024 was a Monday.
    DateFormat.EEEE(locale).format(DateTime(2024, 1, weekday));

/// When [reminder] repeats, in words: "every day", "every Monday, Thursday",
/// "on day 15 of every month".
String reminderWhen(
  AppLocalizations l10n,
  CustomReminder reminder,
  String locale,
  String Function(String) formatDigits,
) => switch (reminder.repeat) {
  ReminderRepeat.daily => l10n.reminderEveryDay,
  ReminderRepeat.weekly when reminder.weekdays.length == 7 =>
    l10n.reminderEveryDay,
  ReminderRepeat.weekly => l10n.reminderWeeklyOn(
    [
      for (final day in (reminder.weekdays.toList()..sort()))
        weekdayName(locale, day),
    ].join(locale.startsWith('ar') ? '، ' : ', '),
  ),
  ReminderRepeat.monthly => l10n.reminderMonthlyOn(
    formatDigits('${reminder.dayOfMonth}'),
  ),
};

/// How far apart the comings of one are: "30 minutes", "2 hours".
String reminderIntervalLabel(AppLocalizations l10n, int minutes) =>
    switch (minutes) {
      30 => l10n.reminderEvery30,
      60 => l10n.reminderEvery60,
      120 => l10n.reminderEvery120,
      _ => l10n.reminderEvery180,
    };

/// One line saying when [reminder] comes: its days, then its times.
String reminderSummaryLine(
  BuildContext context,
  CustomReminder reminder,
  String Function(String) formatDigits,
) {
  final locale = Localizations.localeOf(context).toString();
  final l10n = AppLocalizations.of(context);
  final prayer = reminder.prayer;
  String time(int minutes) =>
      formatReminderTime(context, minutes, formatDigits);
  return l10n.reminderSummary(
    reminderWhen(l10n, reminder, locale, formatDigits),
    prayer != null
        ? reminderPrayerTiming(
            l10n,
            prayer,
            reminder.offset,
            (value) => formatDigits('$value'),
          )
        : reminder.every > 0
        ? l10n.reminderEveryRange(
            reminderIntervalLabel(l10n, reminder.every),
            time(reminder.times.first),
            time(reminder.until),
          )
        : [for (final minutes in reminder.times) time(minutes)]
              .join(locale.startsWith('ar') ? '، ' : ', '),
  );
}

/// How long from a prayer, in words: "20 minutes". The sign is left out.
String reminderDelay(
  AppLocalizations l10n,
  int offset,
  String Function(int) formatNumber,
) => l10n.reminderDelayMinutes(offset.abs(), formatNumber(offset.abs()));

/// The choice of [offset] minutes from a prayer: "20 minutes after".
String reminderOffsetLabel(
  AppLocalizations l10n,
  int offset,
  String Function(int) formatNumber,
) {
  if (offset == 0) return l10n.reminderOffsetAt;
  final delay = reminderDelay(l10n, offset, formatNumber);
  return offset > 0
      ? l10n.reminderOffsetAfter(delay)
      : l10n.reminderOffsetBefore(delay);
}

/// When a reminder tied to [prayer] comes, in words: "20 minutes after Fajr",
/// "At Fajr" for no offset.
String reminderPrayerTiming(
  AppLocalizations l10n,
  DailyPrayer prayer,
  int offset,
  String Function(int) formatNumber,
) {
  final name = prayerName(l10n, prayer);
  return offset == 0
      ? l10n.reminderAtPrayer(name)
      : offset > 0
      ? l10n.reminderAfterPrayer(
          name,
          reminderDelay(l10n, offset, formatNumber),
        )
      : l10n.reminderBeforePrayer(
          name,
          reminderDelay(l10n, offset, formatNumber),
        );
}

/// When an adhkar reminder comes, in words: "20 minutes after Fajr" for one
/// tied to a prayer, the time of day for a fixed one. A reminder the person
/// never set says it is the default.
String adhkarReminderTiming(
  BuildContext context,
  ReminderSetting setting,
  String Function(int) formatNumber,
  String Function(String) formatClock,
) {
  final l10n = AppLocalizations.of(context);
  final prayer = setting.prayer;
  if (prayer == null) {
    return formatReminderTime(context, setting.minutes, formatClock);
  }
  final text = reminderPrayerTiming(l10n, prayer, setting.offset, formatNumber);
  return setting.usesDefault ? l10n.reminderTimingDefault(text) : text;
}

/// The prayers an adhkar reminder may follow, in the order of the day.
const List<DailyPrayer> reminderPrayers = DailyPrayer.values;
