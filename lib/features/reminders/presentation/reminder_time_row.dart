import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';

/// The row of a group of reminders that says when they come, the time in
/// the accent colour, and opens the time picker when tapped.
class ReminderTimeRow extends StatelessWidget {
  /// Creates the row showing [time], already formatted.
  const ReminderTimeRow({super.key, required this.time, required this.onTap});

  /// The time of day, as the page writes it.
  final String time;

  /// Opens the picker.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      title: Text(context.l10n.adhkarReminderTime),
      trailing: Text(
        time,
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
      onTap: onTap,
    );
  }
}
