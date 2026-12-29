import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_label_value_row.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_time_picker.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/custom_reminder.dart';
import 'reminder_labels.dart';

/// How often a reminder comes again through the day, and between which times.
class ReminderRepeatEditor extends ConsumerWidget {
  /// Creates the editor for one that comes [every] so many minutes, [from]
  /// one time of day [until] another: [count] times a day.
  const ReminderRepeatEditor({
    super.key,
    required this.every,
    required this.from,
    required this.until,
    required this.count,
    required this.onChanged,
  });

  /// The minutes between one coming and the next.
  final int every;

  /// The first time of day, in minutes after midnight.
  final int from;

  /// The last.
  final int until;

  /// How many times a day that comes to.
  final int count;

  /// Called with what the person chose.
  final void Function(int every, int from, int until) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final displayDigits = ref.watch(displayDigitsFormatterProvider);

    Widget time(Key key, String label, int minutes, ValueChanged<int> set) =>
        AppCard(
          key: key,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          onTap: () async {
            final picked = await AppTimePicker.show(
              context: context,
              initialMinutes: minutes,
            );
            if (picked != null) set(picked);
          },
          child: Row(
            children: [
              const Icon(Icons.access_time_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: AppLabelValueRow(
                  label: Text(label),
                  value: Text(
                    formatReminderTime(context, minutes, displayDigits),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSelectField<int>(
          label: l10n.reminderEveryLabel,
          value: every,
          options: [
            for (final minutes in {...CustomReminder.intervals, every})
              AppSelectOption(
                value: minutes,
                label: reminderIntervalLabel(l10n, minutes),
              ),
          ],
          onChanged: (value) => onChanged(value, from, until),
        ),
        const SizedBox(height: 8),
        time(
          const ValueKey('reminderFrom'),
          l10n.reminderFrom,
          from,
          (value) => onChanged(every, value, until),
        ),
        const SizedBox(height: 8),
        time(
          const ValueKey('reminderUntil'),
          l10n.reminderUntil,
          until,
          (value) => onChanged(every, from, value),
        ),
        const SizedBox(height: 8),
        AppNotice(
          l10n.reminderRepeatsCount(digits(count)),
          icon: Icons.event_available_outlined,
        ),
      ],
    );
  }
}
