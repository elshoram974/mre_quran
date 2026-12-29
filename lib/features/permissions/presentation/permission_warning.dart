import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_platform.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_prompt.dart';
import '../../../core/widgets/app_star.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../adhan/application/adhan_providers.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/data/location_source.dart';
import '../../prayer/presentation/location_problem_notice.dart';
import '../application/permission_providers.dart';
import '../domain/app_permission.dart';
import 'permission_guide_sheet.dart';

enum _Choice { fix, guide }

/// When [feature] lacks something the phone must allow, says in a dialog why
/// it is needed and what will not work, with a button that puts it right and
/// one that shows how. [turnedOn] after the person turned it on: it says it
/// every time. Otherwise, for a page opened with it on, once a session, and
/// without the battery, which most phones restrict for every app. [note] is a
/// line in bold, such as that the switch stayed off. [said] is what was said
/// already in this round: once the person is back from putting one thing
/// right, the page's `PermissionWatch` asks for the next. Returns whether it
/// showed a warning.
Future<bool> warnIfMissing(
  BuildContext context,
  WidgetRef ref,
  PermissionFeature feature, {
  bool turnedOn = false,
  String? note,
  Set<AppPermission> said = const {},
}) async {
  final warnings = ref.read(permissionWarningsProvider);
  if (warnings.showing) return false;
  if (!turnedOn && warnings.features.contains(feature)) return false;
  warnings.showing = true;
  warnings.next = null;
  try {
    final checker = ref.read(permissionCheckerProvider);
    final missing = [...await checker.missing(feature)]
      ..removeWhere(said.contains);
    if (!turnedOn || warnings.battery) missing.remove(AppPermission.battery);
    if (missing.isEmpty || !context.mounted) return false;
    final permission = missing.first;
    final autostart =
        permission == AppPermission.battery &&
        await ref.read(adhanPlatformProvider).hasAutostartSettings();
    if (!context.mounted) return false;
    warnings.features.add(feature);
    if (permission == AppPermission.battery) warnings.battery = true;
    final l10n = context.l10n;
    final words = _words(l10n, permission, feature, context.isCupertino);
    final choice = await AppDialog.show<_Choice>(
      context: context,
      builder: (context) => AppPrompt(
        icon: words.icon,
        tone: AppTone.caution,
        title: words.title,
        message: words.message,
        points: [
          ...words.points,
          // A silent alarm is said even when something else comes first.
          if (permission != AppPermission.alarmVolume &&
              missing.contains(AppPermission.alarmVolume))
            l10n.permVolumeBody,
          if (autostart)
            feature == PermissionFeature.prayerAlarms
                ? l10n.alarmsAutostartNote
                : l10n.adhanAutostartNote,
        ],
        emphasis: note,
        primary: AppPromptAction(
          words.action,
          () => Navigator.of(context).pop(_Choice.fix),
        ),
        secondary: AppPromptAction(
          l10n.permHowTo,
          () => Navigator.of(context).pop(_Choice.guide),
          icon: Icons.help_outline_rounded,
        ),
        tertiary: AppPromptAction(
          l10n.hintLater,
          () => Navigator.of(context).pop(),
        ),
      ),
    );
    switch (choice) {
      case _Choice.fix:
        warnings.next = (feature: feature, said: {...said, permission});
        // Let go first: the person may be back before this completes.
        warnings.showing = false;
        await checker.fix(permission);
      case _Choice.guide:
        if (context.mounted) {
          await showPermissionGuide(context, permission: permission);
        }
      case null:
    }
    return true;
  } finally {
    warnings.showing = false;
  }
}

/// When the place could not be read for a reason the person can put right,
/// says so in a dialog: why it is needed, the button that puts it right
/// ([retry] where the phone will still ask) and how. Call it after a read
/// that failed. Returns whether it showed a warning.
Future<bool> warnLocation(
  BuildContext context,
  WidgetRef ref, {
  required Future<void> Function() retry,
}) async {
  final problem = ref.read(locationProblemProvider);
  if (problem == LocationProblem.none || problem == LocationProblem.noFix) {
    return false;
  }
  final warnings = ref.read(permissionWarningsProvider);
  if (warnings.showing) return false;
  warnings.showing = true;
  try {
    final l10n = context.l10n;
    final choice = await AppDialog.show<_Choice>(
      context: context,
      builder: (context) => AppPrompt(
        icon: Icons.location_off_outlined,
        tone: AppTone.caution,
        title: l10n.permLocationTitle,
        message: locationProblemMessage(l10n, problem),
        points: [l10n.permLocationPrivacy],
        primary: AppPromptAction(
          locationProblemAction(l10n, problem) ?? l10n.permLocationRetry,
          () => Navigator.of(context).pop(_Choice.fix),
        ),
        secondary: AppPromptAction(
          l10n.permHowTo,
          () => Navigator.of(context).pop(_Choice.guide),
          icon: Icons.help_outline_rounded,
        ),
        tertiary: AppPromptAction(
          l10n.hintLater,
          () => Navigator.of(context).pop(),
        ),
      ),
    );
    switch (choice) {
      case _Choice.fix:
        // Let go first, so a read that fails again can say so again.
        warnings.showing = false;
        if (problem == LocationProblem.denied) {
          await retry();
        } else {
          await ref.read(locationSourceProvider).openSettings(problem);
        }
      case _Choice.guide:
        if (context.mounted) {
          await showPermissionGuide(
            context,
            permission: AppPermission.location,
          );
        }
      case null:
    }
    return true;
  } finally {
    warnings.showing = false;
  }
}

typedef _Words = ({
  IconData icon,
  String title,
  String message,
  List<String> points,
  String action,
});

_Words _words(
  AppLocalizations l10n,
  AppPermission permission,
  PermissionFeature feature,
  bool cupertino,
) => switch (permission) {
  AppPermission.notifications => (
    icon: Icons.notifications_off_outlined,
    title: l10n.permNotificationsTitle,
    message: switch (feature) {
      PermissionFeature.prayerAlerts => l10n.permNotificationsPrayer,
      PermissionFeature.adhan => l10n.permNotificationsAdhan,
      PermissionFeature.iqama => l10n.permNotificationsIqama,
      PermissionFeature.prayerAlarms => l10n.permNotificationsAlarms,
      PermissionFeature.reminders => l10n.permNotificationsReminders,
      PermissionFeature.hadith => l10n.permNotificationsHadith,
    },
    points: [l10n.permPrivacyPoint, l10n.permChangePoint],
    action: l10n.permAllow,
  ),
  AppPermission.exactAlarms => (
    icon: Icons.alarm_off_outlined,
    title: l10n.permExactTitle,
    message: l10n.permExactBody,
    points: [
      if (feature == PermissionFeature.prayerAlarms) l10n.permExactAlarmsPoint,
    ],
    action: l10n.permOpenSettings,
  ),
  // On iOS, whether the person let the app set alarms at all.
  AppPermission.fullScreen => (
    icon: Icons.fullscreen,
    title: cupertino ? l10n.permAlarmKitTitle : l10n.permFullScreenTitle,
    message: cupertino ? l10n.alarmClockOffIos : l10n.alarmFillScreenOff,
    points: const [],
    action: l10n.permOpenSettings,
  ),
  AppPermission.alarmVolume => (
    icon: Icons.volume_off_outlined,
    title: l10n.permVolumeTitle,
    message: l10n.permVolumeBody,
    points: const [],
    action: l10n.permSoundSettings,
  ),
  AppPermission.battery => (
    icon: Icons.battery_alert_outlined,
    title: l10n.permBatteryTitle,
    message: l10n.permBatteryBody,
    points: const [],
    action: l10n.permOpenSettings,
  ),
  AppPermission.location => (
    icon: Icons.location_off_outlined,
    title: l10n.permLocationTitle,
    message: l10n.permLocationPrivacy,
    points: const [],
    action: l10n.permOpenSettings,
  ),
};
