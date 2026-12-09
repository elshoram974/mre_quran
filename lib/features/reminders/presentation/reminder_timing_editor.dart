import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../adhkar/domain/adhkar_reminder_plan.dart';
import '../../adhkar/domain/reminder_setting.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/prayer_times.dart';
import 'reminder_labels.dart';
import 'reminder_time_row.dart';

/// Chooses when one adhkar reminder comes: tied to a prayer (which one, and
/// how many minutes from it) or at a fixed time of day.
class AdhkarReminderTimingEditor extends StatelessWidget {
  /// Creates the editor of [setting], the reminder of collection
  /// [collectionId].
  const AdhkarReminderTimingEditor({
    super.key,
    required this.collectionId,
    required this.setting,
    required this.formatNumber,
    required this.formatClock,
    required this.onPrayer,
    required this.onFixedTime,
    required this.onPickTime,
  });

  /// The collection the reminder is of.
  final String collectionId;

  /// The reminder as it stands.
  final ReminderSetting setting;

  /// Writes a number in the person's digits.
  final String Function(int) formatNumber;

  /// Writes a time of day in the person's digits.
  final String Function(String) formatClock;

  /// Called when the person ties the reminder to [DailyPrayer] with an offset.
  final void Function(DailyPrayer prayer, int offset) onPrayer;

  /// Called when the person switches to a fixed time, with the time it had.
  final ValueChanged<int> onFixedTime;

  /// Called to open the time picker.
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prayer = setting.prayer;
    final fallback =
        AdhkarReminderDefaults.of(collectionId) ??
        (prayer: DailyPrayer.fajr, offset: 0);
    const padding = EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4);
    return Column(
      children: [
        Padding(
          padding: padding,
          child: AppSelectField<bool>(
            label: l10n.reminderModeLabel,
            value: prayer != null,
            options: [
              AppSelectOption(value: true, label: l10n.reminderModePrayer),
              AppSelectOption(value: false, label: l10n.reminderModeFixed),
            ],
            onChanged: (tied) => tied
                ? onPrayer(fallback.prayer, fallback.offset)
                : onFixedTime(setting.minutes),
          ),
        ),
        if (prayer != null) ...[
          Padding(
            padding: padding,
            child: AppSelectField<DailyPrayer>(
              label: l10n.reminderPrayerLabel,
              value: prayer,
              options: [
                for (final option in reminderPrayers)
                  AppSelectOption(
                    value: option,
                    label: prayerName(l10n, option),
                  ),
              ],
              onChanged: (value) => onPrayer(value, setting.offset),
            ),
          ),
          Padding(
            padding: padding,
            child: AppSelectField<int>(
              label: l10n.reminderOffsetLabel,
              value: setting.offset,
              options: [
                for (final offset in {
                  ...AdhkarReminderDefaults.offsets,
                  setting.offset,
                }.toList()..sort())
                  AppSelectOption(
                    value: offset,
                    label: reminderOffsetLabel(l10n, offset, formatNumber),
                  ),
              ],
              onChanged: (value) => onPrayer(prayer, value),
            ),
          ),
        ] else
          ReminderTimeRow(
            time: formatReminderTime(context, setting.minutes, formatClock),
            onTap: onPickTime,
          ),
      ],
    );
  }
}
