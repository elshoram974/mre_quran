import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../settings/application/digits_provider.dart';
import '../application/reminders_provider.dart';

/// A row that says how many adhkar reminders are on and opens the reminders.
class RemindersTile extends ConsumerWidget {
  /// Creates the row.
  const RemindersTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final enabled = ref.watch(
      remindersProvider.select(
        (value) =>
            value.value?.values.where((setting) => setting.enabled).length ?? 0,
      ),
    );
    return AppTileCard(
      icon: enabled > 0
          ? Icons.notifications_active_outlined
          : Icons.notifications_none_outlined,
      title: l10n.adhkarReminders,
      subtitle: enabled > 0
          ? l10n.adhkarRemindersSome(digits(enabled))
          : l10n.adhkarRemindersNone,
      onTap: () => context.push(AppRoute.reminders.path),
    );
  }
}
