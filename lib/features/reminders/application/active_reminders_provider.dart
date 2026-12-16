import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../adhkar/application/reminders_provider.dart';
import '../../adhkar/application/weekly_reminders_provider.dart';
import '../../fasting/application/fasting_reminders_provider.dart';
import '../../prayer/application/prayer_provider.dart';
import 'custom_reminders_provider.dart';

/// How many reminders are on, of every kind the reminders page lists: the
/// person's own, the adhkar's, the weekly ones, the sunnah fasts and the one
/// after each prayer.
final activeReminderCountProvider = Provider.autoDispose<int>((ref) {
  final daily = ref.watch(remindersProvider).value?.values ?? const [];
  final weekly = ref.watch(weeklyRemindersProvider).value?.values ?? const [];
  final mine = ref.watch(customRemindersProvider).value ?? const [];
  return daily.where((setting) => setting.enabled).length +
      weekly.where((setting) => setting.enabled).length +
      mine.where((reminder) => reminder.enabled).length +
      (ref.watch(fastingRemindersProvider).value?.fasts.length ?? 0) +
      ((ref.watch(prayerProvider).value?.settings.adhkarReminder ?? false)
          ? 1
          : 0);
});
