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
import '../../reminders/presentation/reminder_labels.dart';
import '../../settings/application/digits_provider.dart';
import '../application/prayer_alarms_provider.dart';
import '../application/prayer_provider.dart';
import '../domain/prayer_alarm.dart';
import '../domain/prayer_times.dart';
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
    bool on,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final now = await ref
        .read(prayerAlarmsProvider.notifier)
        .setEnabled(alarm.id, on);
    if (on && !now) {
      messenger.showSnackBar(AppSnackBar(l10n.alarmPermissionDenied));
    }
  }

  Future<void> _open(BuildContext context, String? id) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final result = await context.push<AlarmSaveResult>(
      AppRoute.prayerAlarmEditPath(id),
    );
    if (result == AlarmSaveResult.permissionDenied) {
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
    final full = list.length >= PrayerAlarm.maxAlarms;
    return AppPageScaffold(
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
              if (!PrayerAlarmsNotifier.ringsAsAlarm) ...[
                const SizedBox(height: AppTokens.spaceSmall),
                AppNotice(l10n.alarmsIosNote, icon: Icons.info_outline),
              ],
              if (!hasPlace) ...[
                const SizedBox(height: AppTokens.spaceSmall),
                AppNotice(l10n.alarmNoPlace, important: true),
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
                        onTap: () => _open(context, alarm.id),
                        onChanged: (on) => _toggle(context, ref, alarm, on),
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
                  onPressed: alarms == null ? null : () => _open(context, null),
                  icon: const Icon(Icons.add_alarm),
                  label: Text(l10n.alarmAdd),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The days [alarm] rings on, in words.
  static String _daysLine(BuildContext context, PrayerAlarm alarm) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    return switch (alarm.anchor) {
      AlarmAnchor.jumuah => l10n.alarmJumuahOnly,
      AlarmAnchor.eid => l10n.alarmEidOnly,
      _ when alarm.weekdays.isEmpty || alarm.weekdays.length == 7 =>
        l10n.alarmEveryDay,
      _ => [
        for (final day in (alarm.weekdays.toList()..sort()))
          weekdayName(locale, day),
      ].join('، '),
    };
  }
}

class _AlarmRow extends StatelessWidget {
  const _AlarmRow({
    required this.alarm,
    required this.when,
    required this.days,
    required this.onTap,
    required this.onChanged,
  });

  final PrayerAlarm alarm;
  final String when;
  final String days;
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
    // The row opens the form; only the switch turns it on and off.
    return ListTile(
      onTap: onTap,
      minVerticalPadding: 12,
      leading: Icon(
        Icons.alarm,
        color: alarm.enabled
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
      ),
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle),
      textColor: alarm.enabled ? null : theme.colorScheme.onSurfaceVariant,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Switch.adaptive(value: alarm.enabled, onChanged: onChanged),
          const AppForwardChevron(),
        ],
      ),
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
          AppNotice(l10n.alarmNoPlace, icon: Icons.location_off_outlined),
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
