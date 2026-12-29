import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/ticking_clock.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_directional_icon.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_inert.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../../core/notifications/reminder_scheduler_provider.dart';
import '../../adhan/presentation/adhan_battery_notice.dart';
import '../../permissions/application/permission_providers.dart';
import '../../permissions/domain/app_permission.dart';
import '../../permissions/presentation/permission_how_button.dart';
import '../../permissions/presentation/permission_warning.dart';
import '../../permissions/presentation/permission_watch.dart';
import '../../reminders/presentation/reminder_labels.dart';
import '../../settings/application/digits_provider.dart';
import '../../reminders/presentation/notifications_off_notice.dart';
import '../application/exact_alarms_provider.dart';
import '../application/prayer_alarms_provider.dart';
import '../application/prayer_provider.dart';
import '../data/prayer_alarm_platform.dart';
import '../domain/prayer_alarm.dart';
import '../domain/prayer_times.dart';
import 'alarm_off_sheet.dart';
import 'prayer_labels.dart';

/// The alarms the person set before or after a prayer: each with its switch,
/// opened by a tap to change it, and a button to add one.
class PrayerAlarmsPage extends ConsumerWidget {
  /// Creates the page.
  const PrayerAlarmsPage({super.key});

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    PrayerAlarm alarm,
    bool on, {
    AlarmRing? next,
  }) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(prayerAlarmsProvider.notifier);
    // Off with a ring ahead: that one only, or altogether, is asked.
    if (!on && next != null) {
      final displayDigits = ref.read(displayDigitsFormatterProvider);
      final off = await showAlarmOffSheet(
        context,
        next: _ringMoment(context, displayDigits, next.at),
      );
      if (off == null) return;
      if (off == AlarmOff.once) {
        await notifier.skip(next.key, next.at);
        return;
      }
    }
    final now = await notifier.setEnabled(alarm.id, on);
    if (!on || !context.mounted) return;
    final warned = await warnIfMissing(
      context,
      ref,
      PermissionFeature.prayerAlarms,
      turnedOn: true,
      note: now ? null : l10n.alarmPermissionDenied,
    );
    if (!warned && !now) {
      messenger.showSnackBar(AppSnackBar(l10n.alarmPermissionDenied));
    }
  }

  Future<void> _open(BuildContext context, WidgetRef ref, String? id) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final result = await context.push<AlarmSaveResult>(
      AppRoute.prayerAlarmEditPath(id),
    );
    if (result == null || !context.mounted) return;
    final denied = result == AlarmSaveResult.permissionDenied;
    final on =
        ref.read(prayerAlarmsProvider).value?.any((alarm) => alarm.enabled) ??
        false;
    if (!denied && !on) return;
    final warned = await warnIfMissing(
      context,
      ref,
      PermissionFeature.prayerAlarms,
      turnedOn: true,
      note: denied ? l10n.alarmPermissionDenied : null,
    );
    if (!warned && denied) {
      messenger.showSnackBar(AppSnackBar(l10n.alarmPermissionDenied));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final alarms = ref.watch(prayerAlarmsProvider).value;
    final hasPlace = ref.watch(
      prayerProvider.select((state) => state.value?.place != null),
    );
    final number = ref.watch(digitsFormatterProvider);
    final list = alarms ?? const <PrayerAlarm>[];
    final (next, dismissed) = _nextRings(ref, list);
    final displayDigits = ref.watch(displayDigitsFormatterProvider);
    final full = list.length >= PrayerAlarm.maxAlarms;
    final abilities = ref.watch(prayerAlarmAbilitiesProvider).value;
    final ringsAsAlarm = abilities?.ringsAsAlarm ?? false;
    final anyOn = list.any((alarm) => alarm.enabled);
    final page = AppPageScaffold(
      title: l10n.alarmsTitle,
      // Drawn at once: the page is in place while the alarms are read.
      loading: alarms == null,
      body: ContentContainer(
        child: AppInert(
          inert: alarms == null,
          child: ListView(
            padding: pagePadding(context),
            children: [
              AppNotice(l10n.alarmsIntro, icon: Icons.alarm),
              if (abilities != null && !ringsAsAlarm) ...[
                const SizedBox(height: AppTokens.spaceSmall),
                AppNotice(l10n.alarmsIosNote, icon: Icons.info_outline),
              ],
              if (!hasPlace) ...[
                const SizedBox(height: AppTokens.spaceSmall),
                AppNotice(
                  l10n.alarmNoPlace,
                  important: true,
                  action: const _ChooseOnMap(),
                ),
              ],
              if (ringsAsAlarm && anyOn) ..._permissionCards(context, ref),
              // Where the phone has no alarm clock for the app, the alarms
              // are notices: said when those are off.
              if (abilities != null && !ringsAsAlarm && anyOn) ...[
                const SizedBox(height: AppTokens.spaceSmall),
                const NotificationsOffNotice(),
              ],
              if (ringsAsAlarm &&
                  anyOn &&
                  ref.watch(alarmFillsScreenProvider).value == false) ...[
                const SizedBox(height: AppTokens.spaceSmall),
                AppNotice(
                  // On iOS, whether the person let the app set alarms.
                  defaultTargetPlatform == TargetPlatform.iOS
                      ? l10n.alarmClockOffIos
                      : l10n.alarmFillScreenOff,
                  important: true,
                  icon: Icons.fullscreen,
                  action: Wrap(
                    spacing: AppTokens.spaceSmall,
                    children: [
                      TextButton(
                        onPressed: () => ref
                            .read(prayerAlarmPlatformProvider)
                            .openFillScreenSettings(),
                        child: Text(l10n.alarmFillScreenAllow),
                      ),
                      const PermissionHowButton(AppPermission.fullScreen),
                    ],
                  ),
                ),
              ],
              // A real alarm clock rings at the alarm volume.
              if (ringsAsAlarm &&
                  anyOn &&
                  ref.watch(alarmVolumeZeroProvider).value == true) ...[
                const SizedBox(height: AppTokens.spaceSmall),
                AppNotice(
                  l10n.alarmVolumeOff,
                  important: true,
                  icon: Icons.volume_off_outlined,
                  action: Wrap(
                    spacing: AppTokens.spaceSmall,
                    runSpacing: AppTokens.spaceSmall,
                    children: [
                      FilledButton(
                        onPressed: () => ref
                            .read(permissionCheckerProvider)
                            .fix(AppPermission.alarmVolume),
                        child: Text(l10n.permSoundSettings),
                      ),
                      const PermissionHowButton(AppPermission.alarmVolume),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.spaceMedium),
              if (alarms != null && list.isEmpty)
                AppCard(
                  child: Column(
                    children: [
                      Icon(
                        Icons.alarm_add_outlined,
                        size: 40,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: AppTokens.spaceSmall),
                      Text(
                        l10n.alarmsEmpty,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.alarmsEmptyHint,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else if (list.isNotEmpty)
                AppGroupCard(
                  children: [
                    for (final alarm in list)
                      _AlarmRow(
                        alarm: alarm,
                        when: alarmWhen(l10n, alarm, number),
                        days: _daysLine(context, alarm),
                        next: _nextLine(
                          context,
                          displayDigits,
                          next[alarm.id]?.at,
                        ),
                        dismissed: switch (dismissed[alarm.id]) {
                          null => null,
                          final ring => l10n.alarmDismissed(
                            _ringMoment(context, displayDigits, ring.at),
                          ),
                        },
                        onTurnBackOn: () => ref
                            .read(prayerAlarmsProvider.notifier)
                            .turnBackOn(dismissed[alarm.id]!.key),
                        onTap: () => _open(context, ref, alarm.id),
                        onChanged: (on) => _toggle(
                          context,
                          ref,
                          alarm,
                          on,
                          next: next[alarm.id],
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: AppTokens.spaceSmall),
              if (full)
                AppNotice(
                  l10n.alarmLimit(number(PrayerAlarm.maxAlarms)),
                  icon: Icons.info_outline,
                )
              else
                FilledButton.icon(
                  onPressed: alarms == null
                      ? null
                      : () => _open(context, ref, null),
                  icon: const Icon(Icons.add_alarm),
                  label: Text(l10n.alarmAdd),
                ),
              // What no app can prevent, said where the alarms are.
              if (ringsAsAlarm &&
                  list.isNotEmpty &&
                  defaultTargetPlatform == TargetPlatform.android) ...[
                const SizedBox(height: AppTokens.spaceMedium),
                AppNotice(l10n.alarmsStopNote, icon: Icons.info_outline),
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: PermissionHowButton(AppPermission.battery),
                ),
              ],
              // The snooze, volume buttons and vibration only where the phone
              // rings them as an alarm clock: a notice has none of its own.
              if (abilities != null && list.isNotEmpty) ...[
                const SizedBox(height: AppTokens.spaceSection),
                _AlarmOptions(abilities: abilities),
              ],
            ],
          ),
        ),
      ),
    );
    return PermissionWatch(
      feature: PermissionFeature.prayerAlarms,
      // Unknown until both are read.
      active: alarms == null || abilities == null ? null : anyOn,
      child: page,
    );
  }

  /// One notice for each thing the phone has not allowed that a real alarm
  /// clock needs, each with the button that asks or opens its setting. Each
  /// goes by itself once allowed: the providers ask again as the app comes
  /// back. Never asked at launch: only these taps ask.
  static List<Widget> _permissionCards(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final notifications =
        ref.watch(alarmNotificationsAllowedProvider).value == false;
    final exact = ref.watch(exactAlarmsAllowedProvider).value == false;
    return [
      if (notifications)
        _PermissionCard(
          message: l10n.alarmNotificationsOff,
          icon: Icons.notifications_off_outlined,
          action: l10n.alarmNotificationsAllow,
          permission: AppPermission.notifications,
          onAllow: ref.read(alarmNotificationsAllowedProvider.notifier).allow,
        ),
      if (exact)
        _PermissionCard(
          message: l10n.alarmExactOff,
          icon: Icons.alarm_off_outlined,
          action: l10n.alarmExactAllow,
          permission: AppPermission.exactAlarms,
          onAllow: () async {
            await ref.read(reminderSchedulerProvider).requestExact();
            ref.invalidate(exactAlarmsAllowedProvider);
          },
        ),
      const AdhanBatteryNotice(forAlarms: true, autostartTip: true),
    ];
  }

  /// By alarm id, for each alarm in [list] that is on: when it rings next,
  /// and the soonest of its rings the person dismissed from its notice. None
  /// for one that is off, or when there is no place.
  static (Map<String, AlarmRing>, Map<String, AlarmRing>) _nextRings(
    WidgetRef ref,
    List<PrayerAlarm> list,
  ) {
    final skipped = ref.watch(skippedRingsProvider).value ?? const {};
    final prayer = ref.watch(prayerProvider).value;
    final place = prayer?.place;
    final next = <String, AlarmRing>{};
    final dismissed = <String, AlarmRing>{};
    if (place == null || !list.any((alarm) => alarm.enabled)) {
      return (next, dismissed);
    }
    final rings = PrayerAlarmPlan.compute(
      alarms: list,
      place: place,
      settings: prayer!.settings,
      now: ref.watch(clockProvider)(),
      days: 30,
    );
    for (final ring in rings) {
      if (skipped.containsKey(ring.key)) {
        dismissed.putIfAbsent(ring.alarm.id, () => ring);
      } else {
        next.putIfAbsent(ring.alarm.id, () => ring);
      }
    }
    return (next, dismissed);
  }

  static String _ringMoment(
    BuildContext context,
    String Function(String) displayDigits,
    DateTime at,
  ) {
    final locale = Localizations.localeOf(context).toString();
    return '${displayDigits(DateFormat.MMMEd(locale).format(at))} · '
        '${formatPrayerTime(context, at, displayDigits)}';
  }

  static String? _nextLine(
    BuildContext context,
    String Function(String) displayDigits,
    DateTime? at,
  ) => at == null
      ? null
      : context.l10n.alarmNextRing(_ringMoment(context, displayDigits, at));

  /// The days [alarm] rings on, in words.
  static String _daysLine(BuildContext context, PrayerAlarm alarm) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    return switch (alarm.anchor) {
      AlarmAnchor.jumuah => l10n.alarmJumuahOnly,
      AlarmAnchor.eid => l10n.alarmEidOnly,
      _ when alarm.everyDay => l10n.alarmEveryDay,
      _ => [
        for (final day in (alarm.weekdays.toList()..sort()))
          weekdayName(locale, day),
      ].join('، '),
    };
  }
}

/// A red notice that says what the phone has not allowed, with a button.
class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.message,
    required this.icon,
    required this.action,
    required this.permission,
    required this.onAllow,
  });

  final String message;
  final IconData icon;
  final String action;
  final AppPermission permission;
  final Future<void> Function() onAllow;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppTokens.spaceSmall),
      child: AppNotice(
        message,
        important: true,
        icon: icon,
        action: Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            FilledButton(onPressed: onAllow, child: Text(action)),
            PermissionHowButton(permission),
          ],
        ),
      ),
    );
  }
}

class _AlarmRow extends StatelessWidget {
  const _AlarmRow({
    required this.alarm,
    required this.when,
    required this.days,
    required this.next,
    required this.dismissed,
    required this.onTurnBackOn,
    required this.onTap,
    required this.onChanged,
  });

  final PrayerAlarm alarm;
  final String when;
  final String days;

  /// «Next rings …»; null when it is off or has no ring ahead.
  final String? next;

  /// Says which ring was dismissed from its notice; null when none was.
  final String? dismissed;
  final VoidCallback onTurnBackOn;
  final VoidCallback onTap;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final title = alarm.label.isEmpty ? when : alarm.label;
    final subtitle = [
      if (!alarm.enabled) l10n.alarmOff,
      if (alarm.label.isNotEmpty) when,
      days,
    ].join(' · ');
    final next = alarm.enabled ? this.next : null;
    final dismissed = alarm.enabled ? this.dismissed : null;
    // The row opens the form; only the switch turns it on and off.
    final row = ListTile(
      onTap: onTap,
      minVerticalPadding: 12,
      leading: Icon(
        Icons.alarm,
        color: alarm.enabled
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
      ),
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(next == null ? subtitle : '$subtitle\n$next'),
      textColor: alarm.enabled ? null : theme.colorScheme.onSurfaceVariant,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Named by its alarm, so a screen reader says which one it turns.
          Semantics(
            label: title,
            child: Switch.adaptive(value: alarm.enabled, onChanged: onChanged),
          ),
          const AppForwardChevron(),
        ],
      ),
    );
    if (dismissed == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppTokens.spaceMedium,
            end: AppTokens.spaceMedium,
            bottom: AppTokens.spaceSmall,
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTokens.spaceSmall,
            children: [
              Text(dismissed, style: theme.textTheme.bodySmall),
              TextButton(
                onPressed: onTurnBackOn,
                child: Text(l10n.alarmTurnBackOn),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The choices every alarm shares, as an alarm clock's settings: how long
/// the snooze is, what the volume buttons do while it rings, and vibration.
class _AlarmOptions extends ConsumerWidget {
  const _AlarmOptions({required this.abilities});

  /// What the phone lets the app choose: on iOS only the snooze's length.
  final PrayerAlarmAbilities abilities;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final number = ref.watch(digitsFormatterProvider);
    final options = ref.watch(prayerAlarmOptionsProvider).value;
    if (options == null) return const SizedBox.shrink();
    final notifier = ref.read(prayerAlarmOptionsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: l10n.alarmOptionsTitle,
          subtitle: l10n.alarmOptionsHint,
        ),
        AppSelectField<int>(
          label: l10n.alarmUpcomingLabel,
          value: options.upcomingMinutes,
          options: [
            for (final minutes in PrayerAlarmOptions.upcomingChoices)
              AppSelectOption(
                value: minutes,
                label: minutes == 0
                    ? l10n.alarmUpcomingOff
                    : alarmLength(l10n, minutes ~/ 60, minutes % 60, number),
                icon: minutes == 0
                    ? Icons.notifications_off_outlined
                    : Icons.notifications_active_outlined,
              ),
          ],
          onChanged: (minutes) =>
              notifier.save(options.copyWith(upcomingMinutes: minutes)),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(
            top: AppTokens.spaceSmall,
            start: AppTokens.spaceSmall,
          ),
          child: Text(
            l10n.alarmUpcomingHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        if (abilities.ringsAsAlarm) ...[
          const SizedBox(height: AppTokens.spaceMedium),
          AppSelectField<int>(
            label: l10n.alarmSnoozeLength,
            value: options.snoozeMinutes,
            options: [
              for (final minutes in PrayerAlarmOptions.snoozeChoices)
                AppSelectOption(
                  value: minutes,
                  label: l10n.minutesCount(minutes, number(minutes)),
                  icon: Icons.snooze,
                ),
            ],
            onChanged: (minutes) =>
                notifier.save(options.copyWith(snoozeMinutes: minutes)),
          ),
        ],
        if (abilities.volumeKeys) ...[
          const SizedBox(height: AppTokens.spaceMedium),
          AppSelectField<AlarmVolumeKeys>(
            label: l10n.alarmVolumeKeysLabel,
            value: options.volumeKeys,
            options: [
              AppSelectOption(
                value: AlarmVolumeKeys.snooze,
                label: l10n.alarmVolumeKeysSnooze,
                icon: Icons.snooze,
              ),
              AppSelectOption(
                value: AlarmVolumeKeys.stop,
                label: l10n.alarmVolumeKeysStop,
                icon: Icons.alarm_off,
              ),
              AppSelectOption(
                value: AlarmVolumeKeys.none,
                label: l10n.alarmVolumeKeysNone,
                icon: Icons.volume_up_outlined,
              ),
            ],
            onChanged: (keys) =>
                notifier.save(options.copyWith(volumeKeys: keys)),
          ),
        ],
        if (abilities.vibration) ...[
          const SizedBox(height: AppTokens.spaceMedium),
          AppGroupCard(
            children: [
              AppSwitchTile(
                value: options.vibrate,
                onChanged: (on) => notifier.save(options.copyWith(vibrate: on)),
                icon: Icons.vibration,
                title: l10n.alarmVibrate,
                subtitle: l10n.alarmVibrateHint,
              ),
            ],
          ),
        ],
        if (abilities.extras) ...[
          const SizedBox(height: AppTokens.spaceMedium),
          AppSelectField<int>(
            key: const ValueKey('alarmVolume'),
            label: l10n.alarmVolumeLabel,
            value: options.volume,
            options: [
              for (final percent in PrayerAlarmOptions.volumeChoices)
                AppSelectOption(
                  value: percent,
                  label: percent == 0
                      ? l10n.alarmVolumeAsPhone
                      : l10n.alarmVolumePercent(number(percent)),
                  icon: Icons.volume_up_outlined,
                ),
            ],
            onChanged: (volume) =>
                notifier.save(options.copyWith(volume: volume)),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          AppSelectField<int>(
            key: const ValueKey('alarmRise'),
            label: l10n.alarmRiseLabel,
            value: options.riseSeconds,
            options: [
              for (final seconds in PrayerAlarmOptions.riseChoices)
                AppSelectOption(
                  value: seconds,
                  label: seconds == 0
                      ? l10n.alarmRiseNone
                      : l10n.alarmRiseOver(number(seconds)),
                  icon: Icons.arrow_upward,
                ),
            ],
            onChanged: (seconds) =>
                notifier.save(options.copyWith(riseSeconds: seconds)),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          AppSelectField<int>(
            key: const ValueKey('alarmRingLength'),
            label: l10n.alarmRingLengthLabel,
            value: options.ringMinutes,
            options: [
              for (final minutes in PrayerAlarmOptions.ringChoices)
                AppSelectOption(
                  value: minutes,
                  label: l10n.minutesCount(minutes, number(minutes)),
                  icon: Icons.timer_outlined,
                ),
            ],
            onChanged: (minutes) =>
                notifier.save(options.copyWith(ringMinutes: minutes)),
          ),
        ],
        if (options != const PrayerAlarmOptions()) ...[
          const SizedBox(height: AppTokens.spaceSmall),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('alarmReset'),
              onPressed: () => notifier.save(const PrayerAlarmOptions()),
              icon: const Icon(Icons.restart_alt),
              label: Text(l10n.alarmReset),
            ),
          ),
        ],
      ],
    );
  }
}

/// The sound an alarm rings with: the takbir the app carries (the default),
/// the phone's default alarm sound, or one of the phone's alarm sounds, picked
/// from the phone's own list (Android only: iOS lets no app use them); with a
/// button to hear it.
class _ToneField extends ConsumerStatefulWidget {
  const _ToneField({
    required this.tone,
    required this.phoneTones,
    required this.extras,
    required this.onChanged,
  });

  final AlarmTone tone;

  /// Whether the phone's own sounds may be picked.
  final bool phoneTones;

  /// Whether there are the app's further tones and sound files.
  final bool extras;

  final ValueChanged<AlarmTone> onChanged;

  @override
  ConsumerState<_ToneField> createState() => _ToneFieldState();
}

class _ToneFieldState extends ConsumerState<_ToneField> {
  bool _playing = false;

  // Read once: the provider cannot be read after the widget is gone.
  late final _platform = ref.read(prayerAlarmPlatformProvider);

  // Nothing keeps playing once the app is left.
  late final _lifecycle = AppLifecycleListener(onHide: () => _stop());

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    if (_playing) _platform.stopPreview();
    super.dispose();
  }

  /// Takes the choice, and lets it be heard.
  Future<void> _choose(AlarmToneSource source) async {
    await _stop();
    final AlarmTone? picked;
    try {
      picked = switch (source) {
        AlarmToneSource.phone => await _platform.pickTone(widget.tone),
        AlarmToneSource.file => await _platform.pickToneFile(),
        _ => AlarmTone(source: source),
      };
    } on UnplayableTone {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(AppSnackBar(context.l10n.alarmToneBad));
      }
      return;
    }
    if (picked == null || !mounted) return;
    widget.onChanged(picked);
    if (widget.extras) await _play(picked);
  }

  Future<void> _stop() async {
    if (!_playing) return;
    setState(() => _playing = false);
    await _platform.stopPreview();
  }

  /// Which preview is the latest, so an earlier one ending changes nothing.
  int _preview = 0;

  Future<void> _play(AlarmTone tone) async {
    final mine = ++_preview;
    setState(() => _playing = true);
    final ended = await _platform.previewTone(tone);
    if (ended && mine == _preview && mounted) {
      setState(() => _playing = false);
    }
  }

  /// [tone] where it can ring here: a phone's sound, a file or a further tone
  /// restored from another phone rings the takbir where it cannot be used.
  AlarmTone _offered(AlarmTone tone) =>
      (tone.source == AlarmToneSource.phone && !widget.phoneTones) ||
          (tone.source.added && !widget.extras)
      ? AlarmTone.takbir
      : tone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tone = _offered(widget.tone);
    // iOS plays its default alarm sound only when the alarm rings.
    final canListen =
        widget.phoneTones || tone.source == AlarmToneSource.takbir;
    String? named(AlarmToneSource source, String unnamed) =>
        tone.source != source
        ? null
        : (tone.name.isEmpty ? unnamed : tone.name);
    final picked = named(AlarmToneSource.phone, l10n.alarmTonePhoneUnnamed);
    final file = named(AlarmToneSource.file, l10n.alarmToneFile);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: l10n.alarmToneLabel,
          subtitle: l10n.alarmToneHint,
        ),
        AppSelectField<AlarmToneSource>(
          label: l10n.alarmToneLabel,
          value: tone.source,
          options: [
            AppSelectOption(
              value: AlarmToneSource.takbir,
              label: l10n.alarmToneTakbir,
              icon: Icons.record_voice_over_outlined,
            ),
            if (widget.extras) ...[
              AppSelectOption(
                value: AlarmToneSource.beeps,
                label: l10n.alarmToneBeeps,
                icon: Icons.graphic_eq,
              ),
              AppSelectOption(
                value: AlarmToneSource.soft,
                label: l10n.alarmToneSoft,
                icon: Icons.water_drop_outlined,
              ),
            ],
            AppSelectOption(
              value: AlarmToneSource.phoneDefault,
              label: l10n.alarmTonePhoneDefault,
              icon: Icons.alarm,
            ),
            if (widget.phoneTones)
              AppSelectOption(
                value: AlarmToneSource.phone,
                label: picked ?? l10n.alarmTonePick,
                subtitle: picked == null ? null : l10n.alarmTonePick,
                icon: Icons.library_music_outlined,
              ),
            if (widget.extras)
              AppSelectOption(
                value: AlarmToneSource.file,
                label: file ?? l10n.alarmToneFromFile,
                subtitle: file == null ? null : l10n.alarmToneFromFile,
                icon: Icons.library_music_outlined,
              ),
          ],
          onChanged: _choose,
        ),
        if (canListen) ...[
          const SizedBox(height: AppTokens.spaceSmall),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _playing ? _stop() : _play(tone),
              icon: Icon(_playing ? Icons.stop : Icons.play_arrow),
              label: Text(
                _playing ? l10n.alarmToneStopListening : l10n.alarmToneListen,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The form to set an alarm or change one: its prayer, before or after it,
/// how long, the days, and its name, with when it will ring next.
class PrayerAlarmEditorPage extends ConsumerWidget {
  /// Creates the form for the alarm [alarmId], or a new one when null.
  const PrayerAlarmEditorPage({super.key, this.alarmId});

  /// The alarm to change; null sets a new one.
  final String? alarmId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final alarms = ref.watch(prayerAlarmsProvider).value;
    final existing = alarms?.where((alarm) => alarm.id == alarmId).firstOrNull;
    return AppPageScaffold(
      title: alarmId == null ? l10n.alarmNewTitle : l10n.alarmEditTitle,
      loading: alarms == null,
      body: ContentContainer(
        child: AppInert(
          inert: alarms == null,
          child: _AlarmForm(
            key: ValueKey((alarmId, alarmId != null && alarms != null)),
            initial: existing,
            canAdd: alarms == null || alarms.length < PrayerAlarm.maxAlarms,
          ),
        ),
      ),
    );
  }
}

class _AlarmForm extends ConsumerStatefulWidget {
  const _AlarmForm({super.key, required this.initial, required this.canAdd});

  final PrayerAlarm? initial;
  final bool canAdd;

  @override
  ConsumerState<_AlarmForm> createState() => _AlarmFormState();
}

class _AlarmFormState extends ConsumerState<_AlarmForm> {
  late PrayerAlarm _draft;
  late final TextEditingController _label;
  bool _saving = false;
  bool _tried = false;

  /// How many minutes a tap on the minutes' stepper moves.
  static const int _minuteStep = 5;

  @override
  void initState() {
    super.initState();
    _draft =
        widget.initial ??
        PrayerAlarm(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          anchor: AlarmAnchor.fajr,
        );
    _label = TextEditingController(text: _draft.label);
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  void _set(PrayerAlarm next) => setState(() => _draft = next);

  Future<void> _save() async {
    if (widget.initial == null && !widget.canAdd) {
      setState(() => _tried = true);
      return;
    }
    setState(() => _saving = true);
    final result = await ref
        .read(prayerAlarmsProvider.notifier)
        .save(_draft.copyWith(label: _label.text));
    if (!mounted) return;
    if (result == AlarmSaveResult.refused) {
      setState(() {
        _saving = false;
        _tried = true;
      });
      return;
    }
    context.pop(result);
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final sure = await AppConfirmSheet.show(
      context: context,
      title: l10n.alarmDelete,
      message: l10n.alarmDeleteConfirm,
      confirmLabel: l10n.alarmDeleteYes,
      cancelLabel: l10n.alarmKeep,
      icon: Icons.alarm_off_rounded,
      destructive: true,
    );
    if (!sure || !mounted) return;
    await ref.read(prayerAlarmsProvider.notifier).remove(_draft.id);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final number = ref.watch(digitsFormatterProvider);
    final displayDigits = ref.watch(displayDigitsFormatterProvider);
    final prayer = ref.watch(prayerProvider).value;
    final abilities = ref.watch(prayerAlarmAbilitiesProvider).value;
    final place = prayer?.place;
    final draft = _draft.copyWith(enabled: true);
    final next = place == null
        ? null
        : PrayerAlarmPlan.compute(
            alarms: [draft],
            place: place,
            settings: prayer!.settings,
            now: ref.watch(clockProvider)(),
            days: 30,
          ).firstOrNull;
    final dayBound =
        draft.anchor == AlarmAnchor.jumuah || draft.anchor == AlarmAnchor.eid;
    return ListView(
      padding: pagePadding(context),
      children: [
        AppSelectField<AlarmAnchor>(
          label: l10n.alarmPrayerField,
          value: draft.anchor,
          options: [
            for (final anchor in AlarmAnchor.values)
              AppSelectOption(
                value: anchor,
                label: alarmAnchorName(l10n, anchor),
                icon: _anchorIcon(anchor),
              ),
          ],
          onChanged: (anchor) => _set(_draft.copyWith(anchor: anchor)),
        ),
        const SizedBox(height: AppTokens.spaceMedium),
        AppSegmentedControl<bool>(
          segments: {
            true: l10n.alarmBeforeOption,
            false: l10n.alarmAfterOption,
          },
          value: draft.before,
          onChanged: (before) => _set(_draft.copyWith(before: before)),
        ),
        const SizedBox(height: AppTokens.spaceLarge),
        AppSectionHeader(
          title: l10n.alarmLengthLabel,
          subtitle: alarmWhen(l10n, draft, number),
        ),
        AppStepper(
          label: l10n.alarmHoursLine(number(draft.hours)),
          decreaseLabel: l10n.alarmLess,
          increaseLabel: l10n.alarmMore,
          onDecrease: draft.hours > 0
              ? () => _set(_draft.copyWith(hours: draft.hours - 1))
              : null,
          onIncrease: draft.hours < PrayerAlarm.maxHours
              ? () => _set(_draft.copyWith(hours: draft.hours + 1))
              : null,
        ),
        const SizedBox(height: AppTokens.spaceSmall),
        AppStepper(
          label: l10n.alarmMinutesLine(number(draft.minutes)),
          decreaseLabel: l10n.alarmLess,
          increaseLabel: l10n.alarmMore,
          onDecrease: draft.minutes > 0
              ? () => _set(
                  _draft.copyWith(
                    minutes: ((draft.minutes - 1) ~/ _minuteStep) * _minuteStep,
                  ),
                )
              : null,
          onIncrease: draft.minutes < 60 - _minuteStep
              ? () => _set(
                  _draft.copyWith(
                    minutes: (draft.minutes ~/ _minuteStep + 1) * _minuteStep,
                  ),
                )
              : null,
        ),
        const SizedBox(height: AppTokens.spaceLarge),
        if (dayBound)
          AppNotice(
            draft.anchor == AlarmAnchor.eid
                ? l10n.alarmEidOnly
                : l10n.alarmJumuahOnly,
            icon: Icons.event_outlined,
          )
        else ...[
          AppSectionHeader(
            title: l10n.alarmDaysLabel,
            subtitle: l10n.alarmDaysHint,
          ),
          Wrap(
            spacing: AppTokens.spaceSmall,
            runSpacing: 4,
            children: [
              for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                FilterChip(
                  label: Text(weekdayName(locale, day)),
                  selected: draft.weekdays.contains(day),
                  onSelected: (on) => _set(
                    _draft.copyWith(
                      weekdays: on
                          ? {..._draft.weekdays, day}
                          : ({..._draft.weekdays}..remove(day)),
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (abilities != null && abilities.ringsAsAlarm) ...[
          const SizedBox(height: AppTokens.spaceLarge),
          _ToneField(
            tone: draft.tone,
            phoneTones: abilities.phoneTones,
            extras: abilities.extras,
            onChanged: (tone) => _set(_draft.copyWith(tone: tone)),
          ),
          if (abilities.extras)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('alarmTryNow'),
                onPressed: () => _try(draft),
                icon: const Icon(Icons.play_circle_outline),
                label: Text(l10n.alarmTryNow),
              ),
            ),
        ],
        const SizedBox(height: AppTokens.spaceLarge),
        MRETextField(
          controller: _label,
          labelText: l10n.alarmLabelField,
          inputFormatters: [
            LengthLimitingTextInputFormatter(PrayerAlarm.maxLabel),
          ],
        ),
        const SizedBox(height: AppTokens.spaceLarge),
        if (next != null)
          AppNotice(
            l10n.alarmNextRing(
              '${displayDigits(DateFormat.MMMEd(locale).format(next.at))} · '
              '${formatPrayerTime(context, next.at, displayDigits)}',
            ),
            icon: Icons.event_available_outlined,
          )
        else if (place == null)
          AppNotice(
            l10n.alarmNoPlace,
            icon: Icons.location_off_outlined,
            important: true,
            action: const _ChooseOnMap(),
          ),
        if (_tried && widget.initial == null && !widget.canAdd) ...[
          const SizedBox(height: AppTokens.spaceSmall),
          AppNotice(
            l10n.alarmLimit(number(PrayerAlarm.maxAlarms)),
            error: true,
          ),
        ],
        const SizedBox(height: AppTokens.spaceMedium),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(l10n.alarmSave),
        ),
        if (widget.initial != null) ...[
          const SizedBox(height: AppTokens.spaceSmall),
          TextButton(
            onPressed: _saving ? null : _delete,
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            child: Text(l10n.alarmDelete),
          ),
        ],
      ],
    );
  }

  /// Rings now as this alarm would.
  Future<void> _try(PrayerAlarm draft) async {
    final result = await ref.read(prayerAlarmsProvider.notifier).tryNow(draft);
    if (!mounted || result == AlarmSaveResult.saved) return;
    ScaffoldMessenger.of(context).showSnackBar(
      AppSnackBar(
        result == AlarmSaveResult.permissionDenied
            ? context.l10n.alarmPermissionDenied
            : context.l10n.alarmTryFailed,
      ),
    );
  }

  static IconData _anchorIcon(AlarmAnchor anchor) => switch (anchor) {
    AlarmAnchor.fajr => prayerIcon(DailyPrayer.fajr),
    AlarmAnchor.sunrise => sunriseIcon,
    AlarmAnchor.dhuhr || AlarmAnchor.jumuah => prayerIcon(DailyPrayer.dhuhr),
    AlarmAnchor.asr => prayerIcon(DailyPrayer.asr),
    AlarmAnchor.maghrib => prayerIcon(DailyPrayer.maghrib),
    AlarmAnchor.isha => prayerIcon(DailyPrayer.isha),
    AlarmAnchor.eid => eidIcon,
  };
}

/// The way to give the app a place, from where one is asked for.
class _ChooseOnMap extends StatelessWidget {
  const _ChooseOnMap();

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => context.push(AppRoute.prayerLocationPicker.path),
    child: Text(context.l10n.prayerChooseMap),
  );
}
