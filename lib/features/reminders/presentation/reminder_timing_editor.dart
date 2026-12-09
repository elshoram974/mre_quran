import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../adhkar/domain/adhkar_reminder_plan.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/prayer_times.dart';
import 'reminder_labels.dart';

/// Chooses when a reminder comes: tied to a prayer (which one, and how many
/// minutes from it) or at a fixed time. Shared by the adhkar reminders and the
/// reminders the person makes.
class ReminderTimingEditor extends StatelessWidget {
  /// Creates the editor of a reminder that follows [prayer] by [offset]
  /// minutes, or has a fixed time when [prayer] is null.
  const ReminderTimingEditor({
    super.key,
    required this.prayer,
    required this.offset,
    required this.fallback,
    required this.formatNumber,
    required this.onPrayer,
    required this.onFixed,
    this.fixed,
  });

  /// The prayer the reminder follows, or null for a fixed time.
  final DailyPrayer? prayer;

  /// Minutes from [prayer]'s time (negative: before it).
  final int offset;

  /// What choosing "tied to a prayer" starts with.
  final ReminderAnchor fallback;

  /// Writes a number in the person's digits.
  final String Function(int) formatNumber;

  /// Called when the person ties the reminder to a prayer with an offset.
  final void Function(DailyPrayer prayer, int offset) onPrayer;

  /// Called when the person switches to a fixed time.
  final VoidCallback onFixed;

  /// What sets the fixed time, shown while the reminder is not tied to a
  /// prayer.
  final Widget? fixed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prayer = this.prayer;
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
            onChanged: (tied) =>
                tied ? onPrayer(fallback.prayer, fallback.offset) : onFixed(),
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
              onChanged: (value) => onPrayer(value, offset),
            ),
          ),
          Padding(
            padding: padding,
            child: AppSelectField<int>(
              label: l10n.reminderOffsetLabel,
              value: offset,
              options: [
                for (final option in {
                  ...AdhkarReminderDefaults.offsets,
                  offset,
                }.toList()..sort())
                  AppSelectOption(
                    value: option,
                    label: reminderOffsetLabel(l10n, option, formatNumber),
                  ),
              ],
              onChanged: (value) => onPrayer(prayer, value),
            ),
          ),
        ] else
          ?fixed,
      ],
    );
  }
}
