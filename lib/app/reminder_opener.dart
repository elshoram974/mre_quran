import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/features/app_feature.dart';
import '../core/notifications/reminder_payload.dart';
import '../features/adhkar/presentation/adhkar_steps_sheet.dart';
import '../features/mushaf/application/reading_position_provider.dart';
import '../features/prayer/application/prayer_alarms_provider.dart';
import '../features/quran_index/application/quran_metadata_provider.dart';
import 'router.dart';

/// Puts the Mushaf at the beginning of a surah, for a reminder that points at
/// one (such as Surat Al-Kahf on Friday).
final reminderSurahOpenerProvider = Provider<Future<void> Function(int surah)>(
  (ref) => (surah) async {
    final metadata = await ref.read(quranMetadataProvider.future);
    await ref
        .read(readingPositionProvider.notifier)
        .setPage(metadata.surah(surah).startPage);
  },
);

/// Dismisses one ring of a prayer alarm, from its notice's button.
final reminderAlarmSkipperProvider =
    Provider<Future<void> Function(String key, DateTime at)>(
      (ref) =>
          (key, at) => ref.read(prayerAlarmsProvider.notifier).skip(key, at),
    );

/// Opens what a tapped notification points at: the prayer times, a prayer
/// hadith's page over them, a surah in the Mushaf, the adhkar list it names
/// as steps over the Tools tab, or the adhkar section; or,
/// from its settings button, the reminders over the Settings tab, the prayer
/// times, or the adhan's settings. A payload that is not ours does nothing.
/// [openSurah] is what puts the Mushaf at a surah (see
/// [reminderSurahOpenerProvider]), and [skipAlarm] dismisses the ring whose
/// notice button was pressed before the alarms are shown.
///
/// A sheet or dialog left open goes first, so what the notification opens is
/// what the person sees, not a sheet over it, nor a second list on the first.
/// Completes once the router has been told what to show (not when it is
/// closed again), so the launch screen can wait for that screen.
Future<void> openReminder(
  GoRouter router,
  String payload, {
  Future<void> Function(int surah)? openSurah,
  Future<void> Function(String key, DateTime at)? skipAlarm,
  Features features = Features.all,
}) async {
  // A pushed notice comes from outside the app: it may name only these.
  if (ReminderPayload.pushRoute(payload) case final route?) {
    if (_pushRoutes.contains(route)) {
      closeOpenSheets(router);
      router.go(route);
    }
    return;
  }
  var target = payload;
  final skipped = ReminderPayload.skippedRing(payload);
  if (skipped != null) {
    await skipAlarm?.call(skipped.key, skipped.at);
    target = ReminderPayload.prayerAlarms;
  } else if (ReminderPayload.isUpcomingAlarm(target)) {
    target = ReminderPayload.prayerAlarms;
  } else if (ReminderPayload.adhanNoticeOf(target) case final notice?) {
    // The adhan's own notice opens its hadith, or the prayer times; the adhan
    // itself is started by `InAppAdhan`, which listens to the same taps.
    final said = notice.hadith;
    target = said != null && features.has(AppFeature.prayerHadith)
        ? ReminderPayload.prayerHadith(said)
        : ReminderPayload.prayerTimes;
  }
  final surah = ReminderPayload.surah(target);
  final collection = ReminderPayload.collectionId(target);
  final hadith = ReminderPayload.hadithId(target);
  if (surah == null &&
      collection == null &&
      hadith == null &&
      !_screens.contains(target)) {
    return;
  }
  closeOpenSheets(router);
  if (hadith != null) {
    // The hadith's own page, over the prayer times: back goes to them.
    if (!features.has(AppFeature.prayerHadith)) return;
    router.go(AppRoute.prayerTimes.path);
    unawaited(router.push<void>(AppRoute.prayerHadithPath(hadith)));
    return;
  }
  if (surah != null) {
    await openSurah?.call(surah);
    router.go(AppRoute.reader.path);
    return;
  }
  if (target == ReminderPayload.adhkarHome) {
    // The adhkar section, over the Tools tab.
    router.go(AppRoute.toolsAdhkar.path);
    return;
  }
  if (target == ReminderPayload.adhanSettings) {
    unawaited(router.push<void>(AppRoute.adhan.path));
    return;
  }
  if (target == ReminderPayload.occasions) {
    if (!features.has(AppFeature.reminders)) return;
    unawaited(router.push<void>(AppRoute.occasions.path));
    return;
  }
  if (target == ReminderPayload.prayerAlarms) {
    unawaited(router.push<void>(AppRoute.prayerAlarms.path));
    return;
  }
  // A prayer alert's settings live with the prayer times.
  if (target == ReminderPayload.prayerTimes ||
      target == ReminderPayload.prayerSettings) {
    router.go(AppRoute.prayerTimes.path);
    return;
  }
  if (target == ReminderPayload.remindersSettings) {
    router.go(AppRoute.settings.path);
    // Let the tab come up, then open the reminders over it.
    await WidgetsBinding.instance.endOfFrame;
    unawaited(router.push<void>(AppRoute.reminders.path));
    return;
  }
  final id = collection;
  // The steps are a sheet, not a page the router can turn away.
  if (id == null || !features.any(const [AppFeature.adhkar, AppFeature.duas])) {
    return;
  }
  router.go(AppRoute.tools.path);
  // Let the tab come up, then open the steps over it.
  await WidgetsBinding.instance.endOfFrame;
  final context = router.routerDelegate.navigatorKey.currentContext;
  if (context != null && context.mounted) {
    unawaited(AdhkarSteps.show(context, collectionId: id));
  }
}

/// Where a pushed notice may lead (docs/PUSH.md): the app's tabs.
final Set<String> _pushRoutes = {
  AppRoute.reader.path,
  AppRoute.listen.path,
  AppRoute.tools.path,
  AppRoute.prayerTimes.path,
  AppRoute.settings.path,
};

/// The payloads that name a screen.
const Set<String> _screens = {
  ReminderPayload.adhkarHome,
  ReminderPayload.adhanSettings,
  ReminderPayload.prayerTimes,
  ReminderPayload.occasions,
  ReminderPayload.prayerAlarms,
  ReminderPayload.prayerSettings,
  ReminderPayload.remindersSettings,
};

/// Closes every sheet and dialog over the app's pages, so a screen opened from
/// outside the app (a notification, a widget, a shortcut) is not left under
/// one. The pages themselves stay; the router changes them.
void closeOpenSheets(GoRouter router) {
  router.routerDelegate.navigatorKey.currentState?.popUntil(
    (route) => route.settings is Page<Object?>,
  );
}
